
## Overview

This smart contract provides a transparent and immutable registry for healthcare worker licenses. Medical professionals can register their credentials, licensing authorities can verify and approve them, and anyone can query the status of a healthcare worker's license. The system tracks license expiration, suspension, and renewal while maintaining a complete audit trail.

## Core Features

### License Management
- Register new healthcare worker credentials with detailed information
- Support for multiple profession types (doctors, nurses, specialists, etc.)
- Track license numbers, issue dates, and expiration dates
- Store specialization and qualification details

### Verification System
- Licensing authorities can approve or reject applications
- Suspend or revoke licenses when necessary
- Reinstate previously suspended licenses
- Query license status and validity

### Renewal Process
- Healthcare workers can renew expiring licenses
- Automatic tracking of renewal history
- Maintain continuous credential verification

### Transparency
- Public query functions for license verification
- Access complete license history
- View suspension records and reasons
- Retrieve statistics on registered healthcare workers

## Technical Specifications

### Data Structures
- **Licenses**: Primary registry mapping principals to license data
- **License Applications**: Pending applications awaiting approval
- **Suspension Records**: Historical record of suspensions
- **Authority Registry**: Approved licensing authorities

### Access Control
- Contract owner manages licensing authorities
- Only authorities can approve applications
- Healthcare workers control their own renewals
- Public read access for verification

## Use Cases

1. **Hospital Verification**: Hospitals can instantly verify credentials of applying healthcare workers
2. **Patient Safety**: Patients can confirm their doctor's valid license status
3. **Regulatory Compliance**: Health departments maintain transparent oversight
4. **Cross-Border Verification**: International verification of medical credentials
5. **Insurance Validation**: Insurance companies verify practitioner licenses

## Security Features

- Immutable license records
- Authority-based approval system
- Time-based expiration tracking
- Suspension and revocation capabilities
- Complete audit trail

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation
```bash
npm install
```

### Testing
```bash
clarinet check
clarinet test
```

## Contract Functions

### Administrative Functions
- `add-licensing-authority`: Add new licensing authority
- `remove-licensing-authority`: Remove licensing authority

### License Application
- `apply-for-license`: Submit new license application
- `approve-application`: Authority approves application
- `reject-application`: Authority rejects application

### License Management
- `renew-license`: Renew existing license
- `suspend-license`: Suspend active license
- `revoke-license`: Permanently revoke license
- `reinstate-license`: Restore suspended license

### Query Functions
- `get-license`: Retrieve license details
- `get-license-status`: Check current status
- `is-license-valid`: Verify license validity
- `get-suspension-records`: View suspension history
- `get-total-licenses`: Get registry statistics

## License States

- **pending**: Application submitted, awaiting approval
- **active**: Valid and current license
- **expired**: License past expiration date
- **suspended**: Temporarily suspended license
- **revoked**: Permanently revoked license

## Future Enhancements

- Integration with medical schools for automatic credential verification
- Multi-signature approval for high-level certifications
- Geographic jurisdiction tracking
- Continuing education credit tracking
- Automatic expiration notifications

## Contributing

Contributions are welcome. Please ensure all contracts pass `clarinet check` before submitting.

## License

MIT License
