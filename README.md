# Alcohol Licensing System

A blockchain-based alcohol licensing system for beverage control boards to manage liquor licenses, monitor compliance, and track violations with transparent, immutable records.

## Overview

This system provides a comprehensive digital solution for state alcohol beverage control boards to manage the full lifecycle of liquor licenses, from application through renewal, including compliance monitoring and violation tracking. Built on the Stacks blockchain using Clarity smart contracts.

## Real-Life Application

State alcohol beverage control boards are responsible for regulating the sale and distribution of alcoholic beverages. This system digitizes and automates:

- Liquor license application and approval processes
- Ongoing compliance monitoring
- Violation tracking and enforcement actions
- License renewal management
- Public transparency for licensed establishments

## Features

### Liquor Licensor Contract

The `liquor-licensor` contract provides comprehensive licensing and compliance management:

- **License Management**: Process applications, issue licenses, and manage renewals
- **Compliance Monitoring**: Track inspections, violations, and corrective actions
- **Violation Tracking**: Record infractions with severity classification
- **Enforcement Actions**: Manage suspensions, revocations, and fines
- **License Types**: Support multiple license categories (retail, wholesale, manufacturer, etc.)
- **Public Access**: Transparent licensing information for consumers and law enforcement

## Smart Contracts

### liquor-licensor.clar

Core contract for alcohol licensing with the following capabilities:

- Submit and process license applications
- Issue licenses with specific types and restrictions
- Record compliance inspections
- Track violations and infractions
- Manage enforcement actions and penalties
- Process license renewals
- Query license status and history

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v14 or higher)

### Installation

```bash
# Clone the repository
git clone https://github.com/[username]/alcohol-licensing.git

# Navigate to project directory
cd alcohol-licensing

# Install dependencies
npm install

# Run tests
clarinet test

# Check contract syntax
clarinet check
```

## Usage

### Applying for a License

Businesses can submit license applications:

```clarity
(contract-call? .liquor-licensor apply-for-license
  "retail-beer-wine" ;; license-type
  "ABC Liquor Store" ;; business-name
  "123 Main St" ;; address
  u365 ;; duration in days
)
```

### Recording a Violation

Inspectors can record compliance violations:

```clarity
(contract-call? .liquor-licensor record-violation
  u1 ;; license-id
  "underage-sale" ;; violation-type
  "high" ;; severity
  "Sold alcohol to minor without ID verification"
)
```

### Checking License Status

Public query for license verification:

```clarity
(contract-call? .liquor-licensor get-license-status u1) ;; license-id
```

## Architecture

The system uses a decentralized architecture where:

1. **Applicants**: Businesses submit license applications and pay fees
2. **Regulators**: State beverage control board reviews and approves applications
3. **Inspectors**: Authorized personnel conduct compliance checks and record violations
4. **Smart Contract**: Manages license lifecycle, stores violations, enforces rules
5. **Public Interface**: Anyone can verify license status and compliance history

## License Types

The system supports various license categories:

- **Retail**: On-premises consumption (bars, restaurants)
- **Off-Premises**: Package stores
- **Wholesale**: Distribution
- **Manufacturing**: Breweries, wineries, distilleries
- **Special Event**: Temporary permits

## Security

- Multi-signature approval for license issuance
- Role-based access control for inspectors and administrators
- Immutable violation records for legal compliance
- Transparent enforcement actions
- Automated license expiration

## Testing

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/liquor-licensor_test.ts
```

## Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Commit your changes (`git commit -am 'Add new feature'`)
4. Push to the branch (`git push origin feature/improvement`)
5. Create a Pull Request

## License

MIT License - see LICENSE file for details

## Support

For issues and questions:
- Open an issue on GitHub
- Contact: [support email]

## Acknowledgments

Built for state alcohol beverage control boards committed to responsible alcohol regulation through transparent, automated licensing and compliance systems.
