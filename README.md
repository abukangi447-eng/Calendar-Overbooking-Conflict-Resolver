# Calendar Overbooking Conflict Resolver

A decentralized smart contract system built on Stacks blockchain that solves calendar double-bookings through probabilistic RSVP management and automated conflict resolution.

## Overview

The Calendar Overbooking Conflict Resolver provides a blockchain-based solution for managing overlapping calendar commitments. Instead of relying on traditional calendar systems that treat all meetings as binary (attending/not attending), this system introduces probabilistic attendance tracking and automated excuse generation for conflicts.

## Problem Statement

Modern professionals face constant scheduling conflicts where:
- Multiple meetings overlap in the same time slot
- Committing to one meeting means declining others
- Last-minute cancellations create inefficiencies
- No transparent system exists to manage probabilistic attendance

## Solution Architecture

This project consists of two interconnected smart contracts:

### 1. Maybe-Attend-Speculator Contract
Manages probabilistic RSVP options with optimistic confidence levels. Users can:
- Register multiple overlapping meetings with probability scores
- Update attendance likelihood based on priority shifts
- Query their commitment schedule with confidence intervals
- Receive automated recommendations for conflict resolution

### 2. Meeting-Escape-Hatch Contract
Generates and validates polite excuses with cryptographic plausibility. Features include:
- Pre-approved excuse templates with credibility scores
- Cryptographic verification of excuse authenticity
- Historical tracking of excuse usage patterns
- Penalty system for overuse of escape hatches

## Key Features

- **Probabilistic Commitment Tracking**: Assign likelihood percentages to meeting attendance
- **Conflict Detection**: Automatically identifies scheduling overlaps
- **Dynamic Priority Management**: Adjust meeting importance in real-time
- **Excuse Generation System**: Pre-validated excuses with blockchain verification
- **Credibility Scoring**: Track reliability across all commitments
- **Transparent History**: Immutable record of all scheduling decisions

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Contract Count**: 2 independent contracts
- **No Cross-Contract Calls**: Each contract operates independently
- **No External Dependencies**: Self-contained logic

## Data Structures

### Meeting Record
```
{
  meeting-id: uint,
  organizer: principal,
  participant: principal,
  start-time: uint,
  end-time: uint,
  probability: uint (0-100),
  priority: uint (1-10),
  status: string
}
```

### Excuse Record
```
{
  excuse-id: uint,
  user: principal,
  meeting-id: uint,
  excuse-type: string,
  credibility-score: uint,
  timestamp: uint,
  verified: bool
}
```

## Smart Contract Functions

### Maybe-Attend-Speculator
- `register-meeting`: Add new meeting with probability
- `update-probability`: Modify attendance likelihood
- `get-conflicts`: Retrieve overlapping commitments
- `calculate-credibility`: Compute user reliability score
- `optimize-schedule`: Get recommendations for conflict resolution

### Meeting-Escape-Hatch
- `generate-excuse`: Create validated excuse for meeting
- `verify-excuse`: Check excuse authenticity
- `get-excuse-history`: Retrieve past excuse usage
- `calculate-penalty`: Determine credibility impact
- `register-excuse-template`: Add new excuse categories

## Installation

### Prerequisites
- Clarinet CLI installed
- Node.js (v16 or higher)
- Stacks wallet for testing

### Setup
```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Calendar-Overbooking-Conflict-Resolver

# Install dependencies
npm install

# Run contract syntax check
clarinet check

# Run tests
clarinet test
```

## Usage

### Registering a Meeting
```clarity
(contract-call? .maybe-attend-speculator register-meeting 
  u1 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  u1647532800 
  u1647536400 
  u75 
  u8)
```

### Generating an Escape Hatch
```clarity
(contract-call? .meeting-escape-hatch generate-excuse 
  u1 
  "emergency" 
  u1647532800)
```

## Development

### Project Structure
```
Calendar-Overbooking-Conflict-Resolver/
├── contracts/
│   ├── maybe-attend-speculator.clar
│   └── meeting-escape-hatch.clar
├── tests/
│   ├── maybe-attend-speculator_test.ts
│   └── meeting-escape-hatch_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing
```bash
# Run all tests
clarinet test

# Run specific contract tests
clarinet test --filter maybe-attend-speculator
clarinet test --filter meeting-escape-hatch

# Check contract syntax
clarinet check
```

## Security Considerations

- All meeting data is immutable once committed to the blockchain
- Excuse generation includes cryptographic verification
- Credibility scores are publicly auditable
- No private data is stored on-chain

## Limitations

- Maximum of 100 concurrent meetings per user
- Excuse templates are predefined (extendable through governance)
- Time slots use Unix timestamps with minute precision
- Probability values are integers (0-100) without decimal precision

## Future Enhancements

- Integration with traditional calendar systems (Google Calendar, Outlook)
- Machine learning for probability predictions
- Social penalty mechanisms for chronic over-committers
- Multi-party conflict resolution protocols
- Mobile application interface

## Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## License

MIT License - feel free to use this project for any purpose.

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Contact the maintainers
- Join our community discussions

## Acknowledgments

Built with Clarity and Clarinet on the Stacks blockchain platform. Special thanks to the Stacks community for supporting decentralized applications.

---

**Disclaimer**: This is an experimental project for educational purposes. Use in production environments at your own risk.
