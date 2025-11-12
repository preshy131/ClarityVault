# ClarityVault 

An automated yield aggregator for the Stacks blockchain that optimizes returns across multiple DeFi protocols.

## Overview

ClarityVault is a smart contract-based yield optimization protocol built on Stacks. It automatically allocates user deposits across multiple DeFi strategies to maximize returns while minimizing risk through diversification.

## Features

- **Automated Yield Optimization**: Automatically allocate funds across multiple strategies
- **Share-based System**: Users receive vault shares representing their proportional ownership
- **Multi-Strategy Support**: Add and manage multiple yield strategies with custom allocations
- **Fee Management**: Configurable management and performance fees
- **Emergency Controls**: Pause functionality and emergency withdrawal for security
- **Transparent**: All operations are on-chain and verifiable

## How It Works

1. **Deposit**: Users deposit STX tokens and receive vault shares
2. **Allocation**: Funds are automatically distributed across active strategies based on allocation percentages
3. **Yield Generation**: Each strategy generates yield through different DeFi protocols
4. **Withdraw**: Users can withdraw their proportional share of the vault at any time

### Share Calculation

- **First Deposit**: 1:1 ratio (1 STX = 1 share)
- **Subsequent Deposits**: `shares = (amount × total_shares) / TVL`
- **Withdrawal**: `amount = (shares × TVL) / total_shares`

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing utilities)

### Setup

```bash
# Clone the repository
git clone https://github.com/preshy131/ClarityVault.git
cd clarity-vault

# Initialize Clarinet (if not already initialized)
clarinet integrate

# Check contract
clarinet check

# Run tests
clarinet test
```

## Project Structure

```
clarity-vault/
├── contracts/
│   └── clarity-vault.clar
├── tests/
│   └── clarity-vault_test.ts
├── settings/
│   └── Devnet.toml
├── Clarinet.toml
└── README.md
```

## Usage

### Deploying the Contract

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

### Interacting with the Contract

#### Deposit STX

```clarity
(contract-call? .clarity-vault deposit u1000000) ;; Deposit 1 STX
```

#### Withdraw

```clarity
(contract-call? .clarity-vault withdraw u500000) ;; Withdraw shares worth ~0.5 STX
```

#### Add a Strategy (Owner Only)

```clarity
(contract-call? .clarity-vault add-strategy "DeFi Protocol A" u3000) ;; 30% allocation
```

#### Check Your Balance

```clarity
(contract-call? .clarity-vault get-user-balance tx-sender)
```

## Contract Functions

### Public Functions

- `deposit(amount)` - Deposit STX and receive shares
- `withdraw(shares)` - Burn shares and receive STX
- `add-strategy(name, allocation)` - Add new yield strategy (owner only)
- `update-strategy-allocation(strategy-id, allocation)` - Update strategy allocation (owner only)
- `toggle-vault-status()` - Pause/unpause vault (owner only)
- `update-management-fee(fee)` - Update management fee (owner only)
- `update-performance-fee(fee)` - Update performance fee (owner only)
- `emergency-withdraw(amount, recipient)` - Emergency withdrawal when paused (owner only)

### Read-Only Functions

- `get-user-balance(user)` - Get user's deposited amount
- `get-user-shares(user)` - Get user's share balance
- `get-total-value-locked()` - Get total TVL
- `get-vault-status()` - Check if vault is paused
- `get-strategy(strategy-id)` - Get strategy details
- `calculate-shares(amount)` - Calculate shares for deposit amount
- `calculate-withdrawal-amount(shares)` - Calculate STX for share amount

## Security Features

- **Owner-only functions**: Critical operations restricted to contract owner
- **Pause mechanism**: Ability to pause deposits during emergencies
- **Input validation**: All inputs are validated before execution
- **Fee limits**: Management fee capped at 10%, performance fee at 30%

## Fee Structure

- **Management Fee**: Default 2% (200 basis points)
- **Performance Fee**: Default 10% (1000 basis points)

Fees are configurable by the contract owner within defined limits.

```

Then interact with the contract:

```clarity
(contract-call? .clarity-vault deposit u1000000)
(contract-call? .clarity-vault get-total-value-locked)
```

## Roadmap

- [ ] Integration with major Stacks DeFi protocols
- [ ] Advanced rebalancing algorithms
- [ ] Yield boost mechanisms
- [ ] Governance token for fee sharing
- [ ] Multi-asset support (sBTC, other tokens)
- [ ] Automated compounding
- [ ] Risk scoring for strategies