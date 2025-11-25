# UpgradeMarket

A decentralized protocol built on Stacks blockchain that enables users to fund bounties for smart contract upgrade proposals. The protocol creates a marketplace where contract owners and community members can incentivize improvements to existing smart contracts by offering rewards for quality upgrade proposals.

## Overview

UpgradeMarket connects those who need smart contract upgrades with developers who can deliver them. Users create bounties specifying the contract to be upgraded and the desired enhancements, fund these bounties with STX tokens, and developers submit detailed proposals. When a proposal is accepted, the developer can claim the entire bounty reward.

## Features

- **Bounty Creation**: Create upgrade bounties for any smart contract with initial funding
- **Collaborative Funding**: Multiple users can contribute to existing bounties to increase rewards
- **Proposal Submission**: Developers submit detailed upgrade proposals with implementation plans
- **Proposal Review**: Bounty creators can accept or reject proposals
- **Reward Distribution**: Accepted proposal authors claim accumulated bounty funds
- **Bounty Management**: Close bounties that are no longer needed
- **Contribution Tracking**: Track individual and total user contributions across all bounties
- **Status Management**: Clear status indicators for bounties (open/closed/completed) and proposals (pending/accepted/rejected)

## Technical Specifications

**Blockchain**: Stacks
**Language**: Clarity
**Clarity Version**: 3
**Token Standard**: STX (native Stacks tokens)

### Smart Contract Architecture

The contract manages three primary data structures:

1. **Bounties**: Stores bounty information including creator, target contract, description, funding, status, and accepted proposal
2. **Proposals**: Stores upgrade proposals with bounty reference, proposer, descriptions, implementation details, and status
3. **Contributions**: Tracks individual user contributions per bounty and aggregate user contributions

### Error Codes

- `u100` - ERR_UNAUTHORIZED: Caller lacks permission for the operation
- `u101` - ERR_BOUNTY_NOT_FOUND: Specified bounty does not exist
- `u102` - ERR_PROPOSAL_NOT_FOUND: Specified proposal does not exist
- `u103` - ERR_INVALID_AMOUNT: Amount must be greater than zero
- `u104` - ERR_BOUNTY_CLOSED: Bounty is not open for contributions or proposals
- `u105` - ERR_PROPOSAL_ALREADY_EXISTS: Proposal already exists (reserved for future use)
- `u106` - ERR_INSUFFICIENT_FUNDS: Insufficient funds for operation (reserved for future use)
- `u107` - ERR_ALREADY_CLAIMED: Reward has already been claimed (reserved for future use)
- `u108` - ERR_INVALID_STATUS: Invalid status for the requested operation

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contracts

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd UpgradeMarket
```

2. Navigate to the contract directory:
```bash
cd UpgradeMarket_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Bounty

Create a new bounty with initial funding of 1000 microSTX:

```clarity
(contract-call? .UpgradeMarket create-bounty
  "my-defi-contract"
  "Add support for multiple token types and improve gas efficiency"
  u1000000)
```

Returns: `(ok u0)` where `u0` is the bounty ID

### Contributing to a Bounty

Add 500 microSTX to bounty #0:

```clarity
(contract-call? .UpgradeMarket contribute-to-bounty u0 u500000)
```

Returns: `(ok true)` on success

### Submitting a Proposal

Submit an upgrade proposal for bounty #0:

```clarity
(contract-call? .UpgradeMarket submit-proposal
  u0
  "Multi-token support with optimized storage"
  "Implement token registry using maps, refactor transfer logic to support multiple token types, reduce contract calls by 30% through batching operations...")
```

Returns: `(ok u0)` where `u0` is the proposal ID

### Accepting a Proposal

Bounty creator accepts proposal #0:

```clarity
(contract-call? .UpgradeMarket accept-proposal u0)
```

Returns: `(ok true)` on success

### Claiming Reward

Proposal author claims reward for accepted proposal #0:

```clarity
(contract-call? .UpgradeMarket claim-reward u0)
```

Returns: `(ok true)` and transfers all bounty funds to the proposer

### Closing a Bounty

Bounty creator closes an unfulfilled bounty #0:

```clarity
(contract-call? .UpgradeMarket close-bounty u0)
```

Returns: `(ok true)` on success

## Contract Functions Documentation

### Public Functions

#### create-bounty
```clarity
(define-public (create-bounty (contract-name (string-ascii 128))
                              (description (string-utf8 500))
                              (initial-funding uint)))
```
Creates a new upgrade bounty with initial funding. Transfers STX from caller to contract.

**Parameters:**
- `contract-name`: Name of the contract to be upgraded (max 128 ASCII characters)
- `description`: Description of desired upgrades (max 500 UTF-8 characters)
- `initial-funding`: Initial bounty amount in microSTX (must be > 0)

**Returns:** `(ok bounty-id)` or error code

**Authorization:** Any user

---

#### contribute-to-bounty
```clarity
(define-public (contribute-to-bounty (bounty-id uint) (amount uint)))
```
Add funds to an existing open bounty. Increases total bounty reward.

**Parameters:**
- `bounty-id`: ID of the bounty to fund
- `amount`: Contribution amount in microSTX (must be > 0)

**Returns:** `(ok true)` or error code

**Authorization:** Any user (bounty must be open)

---

#### submit-proposal
```clarity
(define-public (submit-proposal (bounty-id uint)
                                (description (string-utf8 500))
                                (implementation-details (string-utf8 1000))))
```
Submit an upgrade proposal for an open bounty.

**Parameters:**
- `bounty-id`: ID of the target bounty
- `description`: Proposal summary (max 500 UTF-8 characters)
- `implementation-details`: Detailed implementation plan (max 1000 UTF-8 characters)

**Returns:** `(ok proposal-id)` or error code

**Authorization:** Any user (bounty must be open)

---

#### accept-proposal
```clarity
(define-public (accept-proposal (proposal-id uint)))
```
Accept a pending proposal and complete the bounty. Changes bounty status to "completed" and proposal status to "accepted".

**Parameters:**
- `proposal-id`: ID of the proposal to accept

**Returns:** `(ok true)` or error code

**Authorization:** Bounty creator only

---

#### claim-reward
```clarity
(define-public (claim-reward (proposal-id uint)))
```
Claim the bounty reward for an accepted proposal. Transfers all bounty funds to the proposer.

**Parameters:**
- `proposal-id`: ID of the accepted proposal

**Returns:** `(ok true)` or error code

**Authorization:** Proposal author only (proposal must be accepted)

---

#### close-bounty
```clarity
(define-public (close-bounty (bounty-id uint)))
```
Close an open bounty without accepting any proposal. Prevents new contributions and proposals.

**Parameters:**
- `bounty-id`: ID of the bounty to close

**Returns:** `(ok true)` or error code

**Authorization:** Bounty creator only (bounty must be open)

---

#### reject-proposal
```clarity
(define-public (reject-proposal (proposal-id uint)))
```
Reject a pending proposal. Changes proposal status to "rejected".

**Parameters:**
- `proposal-id`: ID of the proposal to reject

**Returns:** `(ok true)` or error code

**Authorization:** Bounty creator only (proposal must be pending)

---

### Read-Only Functions

#### get-bounty
```clarity
(define-read-only (get-bounty (bounty-id uint)))
```
Retrieve complete bounty information.

**Returns:** Bounty data including creator, contract-name, description, total-funds, status, accepted-proposal, and created-at

---

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieve complete proposal information.

**Returns:** Proposal data including bounty-id, proposer, description, implementation-details, status, and submitted-at

---

#### get-contribution
```clarity
(define-read-only (get-contribution (bounty-id uint) (contributor principal)))
```
Get a user's contribution amount for a specific bounty.

**Returns:** Contribution record with amount field

---

#### get-user-total-contributions
```clarity
(define-read-only (get-user-total-contributions (user principal)))
```
Get a user's total contributions across all bounties.

**Returns:** Total contribution record with total field

---

#### get-bounty-count
```clarity
(define-read-only (get-bounty-count))
```
Get the total number of bounties created.

**Returns:** `(ok count)` where count is the total bounties

---

#### get-proposal-count
```clarity
(define-read-only (get-proposal-count))
```
Get the total number of proposals submitted.

**Returns:** `(ok count)` where count is the total proposals

---

## Deployment Guide

### Local Deployment (Devnet)

1. Start a local Clarinet console:
```bash
cd UpgradeMarket_contract
clarinet console
```

2. The contract is automatically deployed in the console environment. Interact with it using:
```clarity
(contract-call? .UpgradeMarket create-bounty "test-contract" "Test upgrade" u1000000)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

3. Verify deployment on [Stacks Explorer Testnet](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the generated plan carefully in `deployments/default.mainnet-plan.yaml`

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

5. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

**Important**: Ensure you have sufficient STX for deployment fees and thoroughly test on devnet/testnet before mainnet deployment.

## Workflow

### For Bounty Creators

1. **Create Bounty**: Call `create-bounty` with contract name, description, and initial funding
2. **Review Proposals**: Monitor submitted proposals using `get-proposal`
3. **Accept or Reject**: Use `accept-proposal` for quality submissions or `reject-proposal` for unsuitable ones
4. **Close if Needed**: Call `close-bounty` if you want to stop accepting proposals

### For Contributors

1. **Find Bounties**: Query open bounties using `get-bounty` with various IDs
2. **Add Funding**: Call `contribute-to-bounty` to increase bounty rewards
3. **Track Contributions**: Use `get-contribution` to view your contributions

### For Developers

1. **Browse Bounties**: Find open bounties that match your expertise
2. **Submit Proposal**: Call `submit-proposal` with detailed upgrade plan
3. **Wait for Review**: Bounty creator reviews your proposal
4. **Claim Reward**: If accepted, call `claim-reward` to receive all bounty funds

## Security Notes

### Access Control

- **Bounty Creator Privileges**: Only bounty creators can accept/reject proposals and close their bounties
- **Proposer Rights**: Only the proposal author can claim rewards for their accepted proposal
- **Fund Safety**: All funds are held by the contract until a proposal is accepted and claimed

### Important Considerations

1. **Immutable Acceptance**: Once a proposal is accepted, it cannot be reversed. The bounty status changes to "completed" permanently.

2. **No Refund Mechanism**: The current contract version does not include a refund mechanism for contributors. Funds remain in the contract until a proposal is accepted or consider the implications before contributing.

3. **Single Winner**: Each bounty can only have one accepted proposal. All funds go to the accepted proposer.

4. **Creator Responsibility**: Bounty creators have full authority to accept proposals. Contributors should trust the bounty creator's judgment.

5. **Proposal Quality**: The contract does not enforce proposal quality checks. Review proposals thoroughly before acceptance.

6. **Block Height Timestamps**: The contract uses `stacks-block-height` for timestamps rather than actual time.

### Recommended Security Practices

- **Due Diligence**: Review bounty creators' reputation before contributing large amounts
- **Clear Requirements**: Provide detailed, specific upgrade requirements in bounty descriptions
- **Proposal Review**: Carefully evaluate implementation details before accepting proposals
- **Test First**: Test all contract interactions on devnet/testnet before mainnet use
- **Audit**: Consider professional security audits before deploying to mainnet with significant funds

### Known Limitations

1. No dispute resolution mechanism
2. No partial reward distribution
3. No time limits on bounties or proposals
4. Contributors cannot withdraw funds once contributed
5. No mechanism to update or amend proposals after submission

## Development

### Project Structure

```
UpgradeMarket/
├── UpgradeMarket_contract/
│   ├── contracts/
│   │   └── UpgradeMarket.clar
│   ├── settings/
│   │   ├── Devnet.toml
│   │   ├── Testnet.toml
│   │   └── Mainnet.toml
│   ├── Clarinet.toml
│   └── package.json
└── README.md
```

### Testing

Run contract checks:
```bash
clarinet check
```

Run unit tests:
```bash
clarinet test
```

Start interactive console:
```bash
clarinet console
```

### Configuration Files

- `Clarinet.toml`: Main project configuration
- `settings/Devnet.toml`: Local development network settings
- `settings/Testnet.toml`: Testnet deployment configuration
- `settings/Mainnet.toml`: Mainnet deployment configuration

## Data Structures

### Bounty Schema
```clarity
{
    creator: principal,
    contract-name: (string-ascii 128),
    description: (string-utf8 500),
    total-funds: uint,
    status: (string-ascii 20),
    accepted-proposal: (optional uint),
    created-at: uint
}
```

### Proposal Schema
```clarity
{
    bounty-id: uint,
    proposer: principal,
    description: (string-utf8 500),
    implementation-details: (string-utf8 1000),
    status: (string-ascii 20),
    submitted-at: uint
}
```

### Contribution Schema
```clarity
{
    amount: uint
}
```

## Use Cases

### Protocol Upgrade Marketplace

DAOs and protocol teams can use UpgradeMarket to crowdsource upgrades for their smart contracts, allowing the community to fund and propose improvements.

### Bug Bounty Alternative

Instead of traditional bug bounties, offer rewards for comprehensive upgrade proposals that fix known issues and enhance functionality.

### Community-Driven Development

Enable community members to pool resources and incentivize specific features or improvements they want to see in deployed contracts.

### Developer Discovery

Contract projects can discover talented Clarity developers by reviewing the quality of submitted proposals.

## Contributing

Contributions are welcome! Please ensure all changes pass `clarinet check` and include appropriate tests.

## License

This project's license is not specified. Please contact the repository owner for licensing information.

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Disclaimer

This smart contract is provided as-is. Users should conduct their own security audits and use at their own risk. The contract handles real STX tokens - ensure you understand the code before deploying or interacting with it on mainnet.