;; Health Worker License Registry
;; A transparent blockchain-based system for managing healthcare professional credentials

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-license-expired (err u105))
(define-constant err-invalid-date (err u106))
(define-constant err-not-authority (err u107))
(define-constant err-application-not-found (err u108))
(define-constant err-license-not-active (err u109))
(define-constant err-cannot-renew (err u110))

;; Data Variables
(define-data-var total-licenses uint u0)
(define-data-var total-applications uint u0)
(define-data-var total-suspensions uint u0)

;; License status types
(define-constant status-pending "pending")
(define-constant status-active "active")
(define-constant status-expired "expired")
(define-constant status-suspended "suspended")
(define-constant status-revoked "revoked")

;; Data Maps

;; Licensing authorities - only they can approve applications
(define-map licensing-authorities principal bool)

;; License applications waiting for approval
(define-map license-applications
  principal
  {
    full-name: (string-ascii 100),
    profession: (string-ascii 50),
    specialization: (string-ascii 100),
    qualification: (string-ascii 100),
    license-number: (string-ascii 50),
    application-date: uint,
    status: (string-ascii 20)
  }
)

;; Approved licenses
(define-map licenses
  principal
  {
    full-name: (string-ascii 100),
    profession: (string-ascii 50),
    specialization: (string-ascii 100),
    qualification: (string-ascii 100),
    license-number: (string-ascii 50),
    issue-date: uint,
    expiration-date: uint,
    status: (string-ascii 20),
    approved-by: principal,
    renewal-count: uint,
    last-updated: uint
  }
)

;; Suspension records for audit trail
(define-map suspension-records
  { worker: principal, suspension-id: uint }
  {
    suspended-at: uint,
    suspended-by: principal,
    reason: (string-ascii 200),
    reinstated: bool,
    reinstated-at: (optional uint)
  }
)

;; Track suspension count per worker
(define-map worker-suspension-count principal uint)

;; Private Functions

(define-private (is-licensing-authority (caller principal))
  (default-to false (map-get? licensing-authorities caller))
)

(define-private (calculate-expiration (issue-date uint) (years uint))
  (+ issue-date (* years u525600)) ;; Approximate blocks per year (assuming 10 min blocks)
)

(define-private (is-expired (expiration-date uint) (current-height uint))
  (> current-height expiration-date)
)

(define-private (is-valid-license (license-data (optional {full-name: (string-ascii 100), profession: (string-ascii 50), specialization: (string-ascii 100), qualification: (string-ascii 100), license-number: (string-ascii 50), issue-date: uint, expiration-date: uint, status: (string-ascii 20), approved-by: principal, renewal-count: uint, last-updated: uint})) (current-height uint))
  (match license-data
    license-info
      (and
        (is-eq (get status license-info) status-active)
        (not (is-expired (get expiration-date license-info) current-height))
      )
    false
  )
)

;; Public Functions - Administrative

(define-public (add-licensing-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set licensing-authorities authority true))
  )
)

(define-public (remove-licensing-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete licensing-authorities authority))
  )
)

;; Public Functions - License Application

(define-public (apply-for-license
  (full-name (string-ascii 100))
  (profession (string-ascii 50))
  (specialization (string-ascii 100))
  (qualification (string-ascii 100))
  (license-number (string-ascii 50))
)
  (let
    (
      (existing-license (map-get? licenses tx-sender))
      (existing-application (map-get? license-applications tx-sender))
    )
    (asserts! (is-none existing-license) err-already-exists)
    (asserts! (is-none existing-application) err-already-exists)
    (map-set license-applications tx-sender
      {
        full-name: full-name,
        profession: profession,
        specialization: specialization,
        qualification: qualification,
        license-number: license-number,
        application-date: stacks-block-height,
        status: status-pending
      }
    )
    (var-set total-applications (+ (var-get total-applications) u1))
    (ok true)
  )
)

(define-public (approve-application (worker principal) (validity-years uint))
  (let
    (
      (application (unwrap! (map-get? license-applications worker) err-application-not-found))
      (expiration (calculate-expiration stacks-block-height validity-years))
    )
    (asserts! (is-licensing-authority tx-sender) err-not-authority)
    (asserts! (is-eq (get status application) status-pending) err-invalid-status)
    (asserts! (> validity-years u0) err-invalid-date)
    (map-set licenses worker
      {
        full-name: (get full-name application),
        profession: (get profession application),
        specialization: (get specialization application),
        qualification: (get qualification application),
        license-number: (get license-number application),
        issue-date: stacks-block-height,
        expiration-date: expiration,
        status: status-active,
        approved-by: tx-sender,
        renewal-count: u0,
        last-updated: stacks-block-height
      }
    )
    (map-delete license-applications worker)
    (var-set total-licenses (+ (var-get total-licenses) u1))
    (ok true)
  )
)

(define-public (reject-application (worker principal) (reason (string-ascii 200)))
  (let
    (
      (application (unwrap! (map-get? license-applications worker) err-application-not-found))
    )
    (asserts! (is-licensing-authority tx-sender) err-not-authority)
    (asserts! (is-eq (get status application) status-pending) err-invalid-status)
    (map-delete license-applications worker)
    (ok true)
  )
)

;; Public Functions - License Management

(define-public (renew-license (validity-years uint))
  (let
    (
      (license (unwrap! (map-get? licenses tx-sender) err-not-found))
      (new-expiration (calculate-expiration stacks-block-height validity-years))
    )
    (asserts! (> validity-years u0) err-invalid-date)
    (asserts! 
      (or 
        (is-eq (get status license) status-active)
        (is-eq (get status license) status-expired)
      )
      err-cannot-renew
    )
    (map-set licenses tx-sender
      (merge license {
        expiration-date: new-expiration,
        status: status-active,
        renewal-count: (+ (get renewal-count license) u1),
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (suspend-license (worker principal) (reason (string-ascii 200)))
  (let
    (
      (license (unwrap! (map-get? licenses worker) err-not-found))
      (suspension-count (default-to u0 (map-get? worker-suspension-count worker)))
      (new-suspension-id (+ suspension-count u1))
    )
    (asserts! (is-licensing-authority tx-sender) err-not-authority)
    (asserts! (is-eq (get status license) status-active) err-license-not-active)
    (map-set licenses worker
      (merge license {
        status: status-suspended,
        last-updated: stacks-block-height
      })
    )
    (map-set suspension-records
      { worker: worker, suspension-id: new-suspension-id }
      {
        suspended-at: stacks-block-height,
        suspended-by: tx-sender,
        reason: reason,
        reinstated: false,
        reinstated-at: none
      }
    )
    (map-set worker-suspension-count worker new-suspension-id)
    (var-set total-suspensions (+ (var-get total-suspensions) u1))
    (ok true)
  )
)

(define-public (revoke-license (worker principal) (reason (string-ascii 200)))
  (let
    (
      (license (unwrap! (map-get? licenses worker) err-not-found))
    )
    (asserts! (is-licensing-authority tx-sender) err-not-authority)
    (asserts! 
      (or
        (is-eq (get status license) status-active)
        (is-eq (get status license) status-suspended)
      )
      err-invalid-status
    )
    (map-set licenses worker
      (merge license {
        status: status-revoked,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

(define-public (reinstate-license (worker principal))
  (let
    (
      (license (unwrap! (map-get? licenses worker) err-not-found))
      (suspension-count (default-to u0 (map-get? worker-suspension-count worker)))
    )
    (asserts! (is-licensing-authority tx-sender) err-not-authority)
    (asserts! (is-eq (get status license) status-suspended) err-invalid-status)
    (asserts! (> suspension-count u0) err-not-found)
    (map-set licenses worker
      (merge license {
        status: status-active,
        last-updated: stacks-block-height
      })
    )
    (map-set suspension-records
      { worker: worker, suspension-id: suspension-count }
      (merge (unwrap! (map-get? suspension-records { worker: worker, suspension-id: suspension-count }) err-not-found)
        {
          reinstated: true,
          reinstated-at: (some stacks-block-height)
        }
      )
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-license (worker principal))
  (ok (map-get? licenses worker))
)

(define-read-only (get-application (worker principal))
  (ok (map-get? license-applications worker))
)

(define-read-only (get-license-status (worker principal))
  (match (map-get? licenses worker)
    license-data (ok (get status license-data))
    err-not-found
  )
)

(define-read-only (is-license-valid (worker principal))
  (let
    (
      (license (map-get? licenses worker))
    )
    (ok (is-valid-license license stacks-block-height))
  )
)

(define-read-only (is-authority (address principal))
  (ok (is-licensing-authority address))
)

(define-read-only (get-suspension-record (worker principal) (suspension-id uint))
  (ok (map-get? suspension-records { worker: worker, suspension-id: suspension-id }))
)

(define-read-only (get-total-suspensions-for-worker (worker principal))
  (ok (default-to u0 (map-get? worker-suspension-count worker)))
)

(define-read-only (get-total-licenses)
  (ok (var-get total-licenses))
)

(define-read-only (get-total-applications)
  (ok (var-get total-applications))
)

(define-read-only (get-total-suspensions)
  (ok (var-get total-suspensions))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Initialize contract owner as first licensing authority
(map-set licensing-authorities contract-owner true)

;; title: health-worker-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

