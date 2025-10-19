# Offset Governance

A decentralized governance smart contract for carbon credit standards and project approval processes on the Stacks blockchain.

## Overview

Offset Governance enables transparent, democratic management of carbon credit standards and carbon offset projects through a governance member voting system. The contract facilitates the proposal, voting, and approval of carbon credit standards, as well as the submission and approval of carbon offset projects that comply with established standards.

## Features

- **Decentralized Governance**: Authorized governance members can vote on standards and projects
- **Carbon Credit Standards Management**: Propose, vote on, and approve carbon credit standards
- **Project Approval Process**: Submit carbon offset projects for community review and approval
- **Time-based Voting**: Configurable voting periods for project proposals
- **Vote Tracking**: Transparent recording of all votes with duplicate vote prevention
- **Flexible Configuration**: Adjustable minimum approval votes and voting periods
- **Access Control**: Owner-controlled governance member management

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Name**: offset-governance
- **Version**: 1.0.0

### Key Parameters

- **Default Voting Period**: 1440 blocks (approximately 10 days)
- **Default Minimum Approval Votes**: 3 votes
- **Standard Name Length**: Max 50 ASCII characters
- **Standard Description Length**: Max 500 ASCII characters
- **Project Name Length**: Max 100 ASCII characters
- **Project Location Length**: Max 100 ASCII characters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or later)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd offset-governance
```

2. Navigate to the contract directory:
```bash
cd offset-governance_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Initializing the Contract

After deployment, the contract owner must initialize the contract to add themselves as the first governance member:

```clarity
(contract-call? .offset-governance initialize)
```

### Adding Governance Members

Only the contract owner can add new governance members:

```clarity
(contract-call? .offset-governance add-governance-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Proposing a Carbon Credit Standard

Governance members can propose new carbon credit standards:

```clarity
(contract-call? .offset-governance propose-standard
  "Verified Carbon Standard"
  "A leading greenhouse gas crediting program that certifies emission reduction projects")
```

### Voting on a Standard

Governance members vote on proposed standards:

```clarity
;; Vote in favor (true) or against (false)
(contract-call? .offset-governance vote-on-standard u1 true)
```

### Approving a Standard

After sufficient votes, the owner can approve a standard:

```clarity
(contract-call? .offset-governance approve-standard u1)
```

### Submitting a Carbon Offset Project

Anyone can submit a project under an approved standard:

```clarity
(contract-call? .offset-governance submit-project
  "Amazon Rainforest Conservation"
  "Brazil, Amazon Basin"
  u1  ;; standard-id
  u100000  ;; total-credits
)
```

### Voting on a Project

Governance members vote on submitted projects during the voting period:

```clarity
(contract-call? .offset-governance vote-on-project u1 true)
```

### Finalizing Project Voting

After the voting period ends, any governance member can finalize the vote:

```clarity
(contract-call? .offset-governance finalize-project-voting u1)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-standard (standard-id uint)`
Retrieves details of a carbon credit standard.

**Returns**: Optional standard data including name, description, creator, approval status, and creation block.

#### `get-project (project-id uint)`
Retrieves details of a carbon offset project.

**Returns**: Optional project data including name, location, standard ID, proposer, total credits, status, vote counts, voting deadline, and creation block.

#### `is-governance-member (member principal)`
Checks if an address is an active governance member.

**Returns**: Boolean indicating membership status.

#### `get-project-vote (project-id uint) (voter principal)`
Retrieves a specific vote on a project.

**Returns**: Optional vote data including vote direction and timestamp.

#### `get-standard-vote (standard-id uint) (voter principal)`
Retrieves a specific vote on a standard.

**Returns**: Optional vote data including vote direction and timestamp.

#### `get-standard-nonce`
Gets the current standard ID counter.

**Returns**: Current standard nonce value.

#### `get-project-nonce`
Gets the current project ID counter.

**Returns**: Current project nonce value.

#### `get-min-approval-votes`
Gets the minimum votes required for project approval.

**Returns**: Minimum approval votes threshold.

#### `get-voting-period`
Gets the voting period duration in blocks.

**Returns**: Voting period length.

### Public Functions

#### `initialize`
Initializes the contract by adding the owner as the first governance member.

**Authorization**: Contract owner only

**Returns**: Success boolean

#### `add-governance-member (member principal)`
Adds a new governance member with voting rights.

**Authorization**: Contract owner only

**Parameters**:
- `member`: Principal address to add

**Returns**: Success boolean

#### `remove-governance-member (member principal)`
Removes a governance member's voting rights.

**Authorization**: Contract owner only

**Parameters**:
- `member`: Principal address to remove

**Returns**: Success boolean

#### `set-min-approval-votes (new-min uint)`
Updates the minimum votes required for project approval.

**Authorization**: Contract owner only

**Parameters**:
- `new-min`: New minimum vote threshold

**Returns**: Success boolean

#### `set-voting-period (new-period uint)`
Updates the voting period duration.

**Authorization**: Contract owner only

**Parameters**:
- `new-period`: New voting period in blocks

**Returns**: Success boolean

#### `propose-standard (name (string-ascii 50)) (description (string-ascii 500))`
Proposes a new carbon credit standard for approval.

**Authorization**: Governance members only

**Parameters**:
- `name`: Standard name (max 50 characters)
- `description`: Standard description (max 500 characters)

**Returns**: New standard ID

#### `vote-on-standard (standard-id uint) (vote-for bool)`
Casts a vote on a proposed standard.

**Authorization**: Governance members only

**Parameters**:
- `standard-id`: ID of the standard to vote on
- `vote-for`: true for approval, false for rejection

**Returns**: Success boolean

**Constraints**:
- Each member can only vote once per standard

#### `approve-standard (standard-id uint)`
Approves a carbon credit standard after voting.

**Authorization**: Contract owner only

**Parameters**:
- `standard-id`: ID of the standard to approve

**Returns**: Success boolean

#### `submit-project (name location standard-id total-credits)`
Submits a carbon offset project for approval.

**Authorization**: Any principal

**Parameters**:
- `name`: Project name (max 100 characters)
- `location`: Project location (max 100 characters)
- `standard-id`: ID of the approved standard to use
- `total-credits`: Total carbon credits for the project

**Returns**: New project ID

**Constraints**:
- Standard must be approved

#### `vote-on-project (project-id uint) (vote-for bool)`
Casts a vote on a project proposal.

**Authorization**: Governance members only

**Parameters**:
- `project-id`: ID of the project to vote on
- `vote-for`: true for approval, false for rejection

**Returns**: Success boolean

**Constraints**:
- Each member can only vote once per project
- Project must be in "pending" status
- Voting must occur before the deadline

#### `finalize-project-voting (project-id uint)`
Finalizes voting and determines project approval status.

**Authorization**: Governance members only

**Parameters**:
- `project-id`: ID of the project to finalize

**Returns**: Boolean indicating if project was approved

**Approval Criteria**:
- Must have at least minimum required votes in favor
- Votes for must exceed votes against
- Voting period must be complete

## Deployment Guide

### Using Clarinet

1. **Configure deployment settings**:

Edit the appropriate settings file in `offset-governance_contract/settings/`:
- `Devnet.toml` for local development
- `Testnet.toml` for testnet deployment
- `Mainnet.toml` for mainnet deployment

2. **Deploy to Devnet** (local testing):
```bash
clarinet integrate
```

3. **Deploy to Testnet**:
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

4. **Deploy to Mainnet**:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

### Post-Deployment Steps

1. **Initialize the contract**:
Call the `initialize` function to add the contract owner as the first governance member.

2. **Add governance members**:
Add trusted members who will participate in voting.

3. **Configure parameters** (optional):
Adjust minimum approval votes and voting period as needed.

4. **Propose initial standards**:
Create the first carbon credit standards for the ecosystem.

## Security Notes

### Access Control

- **Owner Functions**: Only the contract owner can manage governance members, approve standards, and modify governance parameters
- **Member Functions**: Only active governance members can propose standards and vote
- **Public Functions**: Anyone can submit projects (but they must reference approved standards)

### Vote Integrity

- **Single Vote Per Item**: Each governance member can only vote once per standard or project
- **Immutable Votes**: Votes cannot be changed after submission
- **Time-Locked Voting**: Project votes must occur within the designated voting period

### Best Practices

1. **Governance Member Selection**: Carefully vet governance members as they control standard and project approvals
2. **Voting Parameters**: Set appropriate minimum vote thresholds based on the number of active governance members
3. **Standard Approval**: Owner should verify community consensus before approving standards
4. **Project Verification**: Governance members should verify project claims before voting
5. **Regular Audits**: Monitor governance member activity and remove inactive or malicious members

### Known Limitations

- **No Vote Delegation**: Members must vote directly and cannot delegate voting power
- **No Vote Withdrawal**: Votes are final and cannot be retracted
- **Manual Finalization**: Project voting must be manually finalized after the voting period
- **No Partial Approvals**: Projects are either fully approved or rejected
- **Standard Immutability**: Approved standards cannot be modified or revoked

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner authorization |
| u101 | err-not-found | Requested standard or project not found |
| u102 | err-already-exists | Item already exists |
| u103 | err-unauthorized | Caller is not a governance member |
| u104 | err-already-voted | Member has already voted on this item |
| u105 | err-voting-closed | Voting period has ended |
| u106 | err-voting-active | Voting period is still active |
| u107 | err-invalid-status | Project is not in the correct status |
| u108 | err-insufficient-votes | Insufficient votes for approval |

## Project Structure

```
offset-governance/
├── README.md
└── offset-governance_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── contracts/
    │   └── offset-governance.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── .vscode/
        ├── settings.json
        └── tasks.json
```

## Contributing

Contributions are welcome! Please ensure that:

1. All code changes include appropriate tests
2. Contract modifications maintain backward compatibility where possible
3. Documentation is updated to reflect changes
4. Security considerations are addressed

## License

Please refer to the LICENSE file for licensing information.

## Support

For issues, questions, or contributions, please open an issue in the project repository.
