# Privacy Airdrop

Smart contract suite for airdrop with a focus on user privacy, verifiability, and low-friction UX.

## Overview

Privacy Airdrop is a privacy-preserving token distribution system that enables verifiable airdrops without exposing recipient information. Using cryptographic claims and signature verification, the system ensures that only eligible users can claim tokens while maintaining complete privacy.

## Key Features

- **Privacy-Preserving**: Recipient addresses remain private until claim
- **Verifiable Claims**: Cryptographic proof ensures only eligible users can claim
- **Low-Friction UX**: Simple claim process for end users
- **Batch Distribution**: Efficient processing of multiple claims
- **Anti-Sybil**: Signature-based verification prevents double-claiming
- **Merkle Tree Support**: Efficient eligibility verification for large airdrop campaigns

## Smart Contracts

### airdrop-verifier

The core verifier contract that validates claims and signatures for airdrop distribution, including:
- Signature verification for claim authenticity
- Merkle proof validation for eligibility
- Claim status tracking
- Token distribution management
- Campaign lifecycle control

## Architecture

Privacy Airdrop uses a verifier-based architecture where the `airdrop-verifier` contract:
- Validates cryptographic claims before distribution
- Verifies signatures to ensure authenticity
- Tracks claimed amounts per user
- Manages multiple airdrop campaigns
- Prevents double-claiming attacks

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
git clone <repository-url>
cd privacy-airdrop
npm install
```

### Running Tests

```bash
clarinet test
```

### Checking Contracts

```bash
clarinet check
```

## Development

The project follows a standard Clarinet project structure:
- `contracts/` - Smart contract source files
- `tests/` - Contract test files
- `settings/` - Network configuration files

## Airdrop Features

### Campaign Management
- Create new airdrop campaigns
- Set claim periods and expiry
- Configure eligibility criteria
- Pause/resume campaigns
- Emergency withdrawal

### Claim Process
1. User generates claim with merkle proof
2. Submit claim with signature
3. Contract verifies eligibility
4. Tokens distributed upon successful verification
5. Claim marked as completed

### Privacy Features
- Off-chain merkle tree generation
- On-chain proof verification
- No public recipient list
- Unlinkable claims
- Forward privacy

## Use Cases

- Token launches with fair distribution
- Reward programs for community members
- Privacy-preserving loyalty programs
- Retroactive funding distributions
- Confidential shareholder distributions

## Security Considerations

- Signature replay prevention
- Merkle proof validation
- Claim uniqueness enforcement
- Time-bound campaigns
- Emergency pause controls

## Technical Details

### Cryptographic Primitives
- ECDSA signature verification
- Merkle tree proofs
- Hash-based commitments
- Nonce-based replay protection

### Gas Optimization
- Batch claim processing
- Efficient proof verification
- Minimal storage overhead
- Optimized claim tracking

## License

MIT

## Contributing

Contributions are welcome! Please open an issue or submit a pull request.
