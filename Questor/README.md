# Questor Smart Contract

A decentralized bounty reward platform built on the Stacks blockchain that connects freelancers with project owners through trustless reward distribution.

## 🌟 Overview

Questor enables clients to post bounty quests for freelancers with guaranteed reward payouts managed by smart contract logic. The platform takes a configurable cut (default 3.5%) from each bounty to sustain operations while ensuring transparent and automated reward distribution.

## 🏗️ Architecture

### Core Components

- **Bounty Quests**: Individual tasks with designated freelancers and reward amounts
- **Automated Payouts**: Smart contract-managed reward distribution
- **Platform Fees**: Configurable percentage-based revenue model
- **Admin Controls**: Quest master functions for platform management

### Data Structure

```clarity
bounty-quests: {
  quest-id: uint,
  client: principal,
  freelancer: principal,
  reward-amount: uint,
  quest-description: string-ascii(280),
  posted-at: uint,
  collected: bool
}
```

## 💰 Economics

- **Default Platform Cut**: 3.5% (350 basis points)
- **Maximum Platform Cut**: 10% (1000 basis points)
- **Freelancer Payout**: Reward amount minus platform cut
- **Treasury Management**: Contract holds funds until collection

## 🔧 Functions

### Public Functions

#### `post-bounty-quest`
Creates a new bounty quest with specified freelancer and reward.

**Parameters:**
- `freelancer` (principal): Designated freelancer address
- `reward-amount` (uint): Total reward in microSTX
- `quest-description` (string-ascii 280): Task description

**Requirements:**
- Quest board must be active
- Reward amount > 0
- Client must have sufficient STX balance
- Client cannot be the same as freelancer

**Returns:** Quest ID on success

#### `collect-bounty-reward`
Allows designated freelancer to collect their reward payout.

**Parameters:**
- `quest-id` (uint): ID of the quest to collect

**Requirements:**
- Caller must be the designated freelancer
- Quest must not already be collected

**Returns:** Payout amount on success

#### `batch-collect-bounty-rewards`
Collects rewards for multiple quests in a single transaction.

**Parameters:**
- `quest-ids` (list 50 uint): List of quest IDs to collect (max 50)

**Returns:** Total collected amount on success

### Read-Only Functions

#### Query Functions
- `get-bounty-quest-info(quest-id)`: Get complete quest details
- `get-freelancer-quest-count(freelancer)`: Number of quests for freelancer
- `get-freelancer-total-earnings(freelancer)`: Total earnings for freelancer
- `get-client-total-posted(client)`: Total amount posted by client

#### Platform Statistics
- `get-platform-cut-percentage()`: Current platform fee percentage
- `get-total-bounties-posted()`: Total number of quests posted
- `get-total-platform-cuts()`: Accumulated platform fees
- `is-quest-board-active()`: Platform operational status
- `get-treasury-balance()`: Contract's STX balance

### Admin Functions (Quest Master Only)

#### `modify-platform-cut-percentage`
Updates the platform fee percentage (max 10%).

#### `disable-quest-board` / `enable-quest-board`
Controls platform operational status.

#### `harvest-platform-cuts`
Withdraws accumulated platform fees to quest master.

#### `emergency-treasury-drain`
Emergency function to withdraw all contract funds.

## 🚀 Usage Examples

### Posting a Bounty Quest

```clarity
;; Post a 1000 STX bounty for web development
(contract-call? .bountyquest post-bounty-quest 
  'SP1FREELANCER123 
  u1000000000  ;; 1000 STX in microSTX
  "Build responsive landing page with React")
```

### Collecting Reward

```clarity
;; Freelancer collects reward for quest #1
(contract-call? .bountyquest collect-bounty-reward u1)
```

### Batch Collection

```clarity
;; Collect rewards for multiple quests
(contract-call? .bountyquest batch-collect-bounty-rewards 
  (list u1 u2 u3 u4 u5))
```

### Querying Quest Information

```clarity
;; Get details for quest #1
(contract-call? .bountyquest get-bounty-quest-info u1)

;; Check freelancer's total earnings
(contract-call? .bountyquest get-freelancer-total-earnings 'SP1FREELANCER123)
```

## 🔒 Security Features

### Access Controls
- **Quest Master**: Exclusive admin privileges for platform management
- **Freelancer Verification**: Only designated freelancers can collect rewards
- **Collection Protection**: Prevents double-spending of rewards

### Financial Safeguards
- **Balance Verification**: Ensures clients have sufficient funds before posting
- **Atomic Transfers**: All STX transfers are atomic and reversible on failure
- **Treasury Isolation**: Contract funds are isolated from external access

### Error Handling
- Comprehensive error codes for all failure scenarios
- Input validation on all public functions
- Safe arithmetic operations with overflow protection

## 📊 Events & Monitoring

The contract emits detailed events for all major operations:

```clarity
;; Bounty posted event
{
  event: "bounty-quest-posted",
  quest-id: uint,
  client: principal,
  freelancer: principal,
  reward-amount: uint,
  freelancer-payout: uint,
  platform-cut: uint,
  quest-description: string
}

;; Reward collected event
{
  event: "bounty-reward-collected",
  quest-id: uint,
  freelancer: principal,
  payout: uint
}
```

## ⚠️ Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u400 | `err-quest-master-only` | Caller is not the quest master |
| u401 | `err-invalid-reward-amount` | Reward amount is zero or invalid |
| u402 | `err-insufficient-treasury` | Client has insufficient STX balance |
| u403 | `err-bounty-not-found` | Quest ID does not exist |
| u404 | `err-already-collected` | Reward has already been collected |
| u405 | `err-permission-denied` | Caller lacks permission for action |
| u406 | Platform inactive | Quest board is disabled |
| u407 | Self-assignment | Client cannot assign quest to themselves |
| u408 | Invalid cut percentage | Platform cut exceeds 10% maximum |
| u409 | No cuts to harvest | No platform fees available |
| u410 | Empty treasury | No funds available for withdrawal |

## 🛠️ Deployment

### Prerequisites
- Stacks CLI installed
- Testnet/Mainnet STX for deployment
- Clarity development environment

### Deployment Steps

1. **Compile Contract**
```bash
clarity-cli check bountyquest.clar
```

2. **Deploy to Network**
```bash
stx deploy_contract bountyquest bountyquest.clar --testnet
```

3. **Verify Deployment**
```bash
stx call_read_only_function <contract-address> bountyquest is-quest-board-active
```

## 📈 Analytics & Metrics

Track platform performance with built-in metrics:

- **Total Bounties Posted**: Overall platform activity
- **Total Platform Cuts**: Revenue generation
- **Freelancer Statistics**: Individual performance tracking
- **Client Activity**: Posting patterns and volumes

## 🔄 Upgrade Path

The contract includes administrative functions for:
- Platform fee adjustments
- Operational status control
- Emergency fund recovery
- Revenue collection