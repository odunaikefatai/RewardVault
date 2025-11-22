# RewardVault

A decentralized profit-sharing platform built on the Stacks blockchain that enables transparent investor payout approvals through tokenized reward claims and automated distribution mechanics.

## Overview

RewardVault is a smart contract system designed to facilitate democratic profit distribution among stakeholders. The platform allows investors to register with stakes, propose reward distributions, vote on proposals using stake-weighted voting, and claim approved rewards proportionally to their stake.

## Features

- **Investor Registration System**: Stakeholders can register and manage their stakes in the vault
- **Democratic Proposal System**: Investors can create distribution proposals for vault funds
- **Stake-Weighted Voting**: Voting power is proportional to investor stakes, ensuring fair representation
- **Automated Reward Distribution**: Approved proposals enable proportional reward claims based on stake ownership
- **Configurable Approval Threshold**: Contract owner can adjust the minimum approval percentage required
- **Time-Bound Proposals**: Distribution proposals have expiration periods to ensure timely decision-making
- **Transparent Tracking**: All investments, votes, and claims are recorded on-chain
- **Security Controls**: Built-in checks prevent double-claiming, unauthorized access, and invalid operations

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Key Parameters
- **Default Approval Threshold**: 60% (configurable by contract owner)
- **Voting Mechanism**: Stake-weighted (1 stake = 1 vote)
- **Distribution Model**: Proportional to stake ownership

### Error Codes
- `u100`: Owner-only operation
- `u101`: Not authorized
- `u102`: Insufficient balance
- `u103`: Already claimed
- `u104`: Invalid amount
- `u105`: Proposal not found
- `u106`: Proposal not approved
- `u107`: Proposal expired
- `u108`: Already voted
- `u109`: Invalid investor

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd RewardVault
```

2. Navigate to the contract directory:
```bash
cd RewardVault_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract integrity:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Register as an Investor

Register with an initial stake to participate in the vault:

```clarity
(contract-call? .RewardVault register-investor u1000)
```

### 2. Deposit Funds to Vault (Owner Only)

The contract owner can deposit STX into the vault:

```clarity
(contract-call? .RewardVault deposit-to-vault u100000)
```

### 3. Create a Distribution Proposal

Propose a reward distribution (amount in micro-STX, duration in blocks):

```clarity
(contract-call? .RewardVault create-distribution-proposal u50000 u144)
;; Creates proposal for 50,000 micro-STX with 144 block (~24 hour) voting period
```

### 4. Vote on a Proposal

Vote on an active proposal (true = yes, false = no):

```clarity
(contract-call? .RewardVault vote-on-proposal u1 true)
```

### 5. Finalize a Proposal

After the voting period expires, finalize to approve if threshold is met:

```clarity
(contract-call? .RewardVault finalize-proposal u1)
```

### 6. Claim Rewards

Claim proportional rewards from an approved proposal:

```clarity
(contract-call? .RewardVault claim-rewards u1)
```

### 7. Update Your Stake

Modify your stake amount (affects future voting power and rewards):

```clarity
(contract-call? .RewardVault update-stake u2000)
```

## Contract Functions Documentation

### Public Functions

#### `register-investor (stake uint)`
Registers a new investor with an initial stake amount.
- **Parameters**: `stake` - Initial stake amount (must be > 0)
- **Returns**: `(ok true)` on success
- **Errors**: `err-invalid-amount`, `err-not-authorized`

#### `update-stake (new-stake uint)`
Updates an existing investor's stake.
- **Parameters**: `new-stake` - New stake amount (must be > 0)
- **Returns**: `(ok true)` on success
- **Errors**: `err-invalid-amount`, `err-invalid-investor`

#### `deposit-to-vault (amount uint)`
Deposits STX into the vault (owner only).
- **Parameters**: `amount` - Amount to deposit in micro-STX
- **Returns**: `(ok true)` on success
- **Errors**: `err-owner-only`, `err-invalid-amount`
- **Authorization**: Contract owner only

#### `create-distribution-proposal (total-amount uint) (duration uint)`
Creates a new distribution proposal for voting.
- **Parameters**:
  - `total-amount` - Total STX to distribute
  - `duration` - Voting period in blocks
- **Returns**: `(ok proposal-id)` on success
- **Errors**: `err-not-authorized`, `err-invalid-amount`, `err-insufficient-balance`
- **Authorization**: Registered investors only

#### `vote-on-proposal (proposal-id uint) (vote bool)`
Casts a stake-weighted vote on an active proposal.
- **Parameters**:
  - `proposal-id` - ID of the proposal
  - `vote` - true for yes, false for no
- **Returns**: `(ok true)` on success
- **Errors**: `err-proposal-not-found`, `err-proposal-expired`, `err-already-voted`, `err-not-authorized`

#### `finalize-proposal (proposal-id uint)`
Finalizes a proposal after voting period, approving if threshold met.
- **Parameters**: `proposal-id` - ID of the proposal
- **Returns**: `(ok true)` if approved, `(ok false)` if rejected
- **Errors**: `err-proposal-not-found`, `err-not-authorized`

#### `claim-rewards (proposal-id uint)`
Claims proportional rewards from an approved proposal.
- **Parameters**: `proposal-id` - ID of the approved proposal
- **Returns**: `(ok reward-amount)` on success
- **Errors**: `err-proposal-not-found`, `err-proposal-not-approved`, `err-already-claimed`, `err-insufficient-balance`, `err-invalid-investor`

#### `set-approval-threshold (new-threshold uint)`
Updates the minimum approval threshold (owner only).
- **Parameters**: `new-threshold` - New threshold percentage (0-100)
- **Returns**: `(ok true)` on success
- **Errors**: `err-owner-only`, `err-invalid-amount`
- **Authorization**: Contract owner only

### Read-Only Functions

#### `get-vault-balance`
Returns the current vault balance.
- **Returns**: `(ok uint)` - Current balance in micro-STX

#### `get-investor (investor principal)`
Retrieves investor details.
- **Parameters**: `investor` - Principal address
- **Returns**: `(ok (optional {stake: uint, total-claimed: uint, is-active: bool}))`

#### `get-total-stakes`
Returns the sum of all investor stakes.
- **Returns**: `(ok uint)` - Total stakes

#### `get-proposal (proposal-id uint)`
Retrieves proposal details.
- **Parameters**: `proposal-id` - ID of the proposal
- **Returns**: `(ok (optional {...}))` - Proposal data or none

#### `get-vote (proposal-id uint) (voter principal)`
Checks how a specific investor voted.
- **Parameters**:
  - `proposal-id` - ID of the proposal
  - `voter` - Principal address
- **Returns**: `(ok (optional bool))` - Vote or none if not voted

#### `get-claim-status (investor principal) (proposal-id uint)`
Checks if rewards have been claimed.
- **Parameters**:
  - `investor` - Principal address
  - `proposal-id` - ID of the proposal
- **Returns**: `(ok (optional {amount: uint, claimed: bool}))`

#### `calculate-reward (investor principal) (proposal-id uint)`
Calculates potential reward for an investor on a proposal.
- **Parameters**:
  - `investor` - Principal address
  - `proposal-id` - ID of the proposal
- **Returns**: `(ok uint)` - Calculated reward amount

#### `get-approval-threshold`
Returns the current approval threshold percentage.
- **Returns**: `(ok uint)` - Threshold percentage

#### `get-contract-owner`
Returns the contract owner's principal.
- **Returns**: `(ok principal)` - Owner address

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL:
```clarity
(contract-call? .RewardVault register-investor u1000)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Ensure you have sufficient STX for deployment fees

4. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

5. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Considerations

### Access Control
- **Owner Privileges**: Only the contract owner can deposit funds and adjust approval thresholds
- **Investor Authorization**: Only registered investors can create proposals and vote
- **Claim Protection**: Double-claiming is prevented through claim status tracking

### Validation Checks
- All amounts are validated to be greater than zero
- Proposals cannot exceed available vault balance
- Voting is restricted to active proposal periods
- Approval requires meeting the configured threshold percentage

### Known Limitations
- Stakes cannot be withdrawn once registered (consider implementing unstaking mechanism)
- Proposal voting cannot be changed once cast
- Expired proposals cannot be extended
- No automatic proposal execution (requires manual finalization)

### Best Practices
1. **Thoroughly test** all functions on devnet and testnet before mainnet deployment
2. **Audit the contract** with professional security auditors before mainnet use
3. **Start with small amounts** when first deploying to production
4. **Monitor proposal activity** regularly to ensure fair governance
5. **Keep track of proposal IDs** for proper claims management
6. **Use time-locks** for critical owner functions in production environments
7. **Implement emergency pause** mechanisms for production deployments

### Potential Attack Vectors
- **Sybil Attacks**: Multiple accounts with small stakes to manipulate votes (mitigated by stake-weighted voting)
- **Proposal Spam**: Malicious actors creating numerous proposals (consider implementing proposal fees)
- **Timing Attacks**: Last-minute votes to sway results (ensure adequate voting periods)

## Development

### Project Structure
```
RewardVault_contract/
├── contracts/
│   └── RewardVault.clar       # Main contract file
├── settings/
│   ├── Devnet.toml            # Local development settings
│   ├── Testnet.toml           # Testnet configuration
│   └── Mainnet.toml           # Mainnet configuration
├── Clarinet.toml              # Project configuration
├── package.json               # Node dependencies
└── tsconfig.json              # TypeScript configuration
```

### Running Tests

Create test files in the `tests/` directory:

```bash
clarinet test
```

### Checking Contract

Verify contract syntax and type checking:

```bash
clarinet check
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

Specify your license here (e.g., MIT, Apache 2.0, GPL-3.0)

## Support

For questions, issues, or feature requests:
- Open an issue in the repository
- Contact the development team
- Join the community discussion channels

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
