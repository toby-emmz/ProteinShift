# ProteinShift

Alternative protein protocol for minting synthetic tokens tied to insect farming growth, cellular agriculture, and alternative protein market expansion.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

ProteinShift is a decentralized protocol built on the Stacks blockchain that enables producers in the alternative protein industry to mint synthetic tokens (PSHIFT) based on their contributions and sector growth metrics. The protocol supports three main sectors:

1. **Insect Farming** - Token incentives for insect-based protein production
2. **Cellular Agriculture** - Support for lab-grown meat and cultured protein producers
3. **Plant-Based Proteins** - Incentives for plant-based alternative protein production

The protocol uses a dynamic minting mechanism that rewards producers based on sector growth indices, creating alignment between token distribution and real-world alternative protein market expansion.

## Features

- **Fungible Token (PSHIFT)**: SIP-010 compatible token with 6 decimal places
- **Producer Registration**: Producers can register under specific alternative protein sectors
- **Growth-Based Minting**: Token minting rates are dynamically adjusted based on sector growth indices
- **Oracle Integration**: Authorized oracles can update sector growth indices
- **Admin Controls**: Contract owner can pause minting, manage oracles, and deactivate producers
- **Sector Statistics**: Track total producers, tokens minted, and growth indices per sector
- **Token Burning**: Users can burn tokens to reduce supply
- **Transfer with Memo**: Standard transfers with optional memo support

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity (Version 3) |
| Token Name | ProteinShift Token |
| Token Symbol | PSHIFT |
| Decimals | 6 |
| Base Mint Rate | 10,000 (basis points) |
| Growth Bonus Multiplier | 100 (1% per growth index point) |
| Minimum Growth Index | 10 (default) |

### Sector Identifiers

| Sector | ID |
|--------|-----|
| Insect Farming | u1 |
| Cellular Agriculture | u2 |
| Plant-Based | u3 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-OWNER-ONLY | Action restricted to contract owner |
| u101 | ERR-NOT-AUTHORIZED | Caller not authorized for this action |
| u102 | ERR-INVALID-AMOUNT | Invalid token amount (must be > 0) |
| u103 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u104 | ERR-SECTOR-NOT-FOUND | Invalid sector identifier |
| u105 | ERR-ALREADY-REGISTERED | Producer already registered |
| u106 | ERR-NOT-REGISTERED | Producer not registered |
| u107 | ERR-GROWTH-INDEX-TOO-LOW | Sector growth index below minimum |
| u108 | ERR-MINTING-PAUSED | Minting is currently paused |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0 or higher)
- [Stacks CLI](https://docs.stacks.co/stacks-101/stacks-cli) (optional, for deployment)
- Node.js (v16 or higher, for testing)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ProteinShift.git
cd ProteinShift
```

2. Navigate to the contract directory:
```bash
cd ProteinShift_contract
```

3. Install dependencies and verify the setup:
```bash
clarinet check
```

4. Run the test suite:
```bash
clarinet test
```

5. Start a local development console:
```bash
clarinet console
```

## Usage Examples

### Register as a Producer

Register under the Insect Farming sector (ID: u1):

```clarity
(contract-call? .ProteinShift register-producer u1)
```

Register under Cellular Agriculture (ID: u2):

```clarity
(contract-call? .ProteinShift register-producer u2)
```

### Mint Tokens

Mint tokens based on your contribution (requires prior registration and sufficient growth index):

```clarity
(contract-call? .ProteinShift mint-tokens u1000000)
```

### Calculate Potential Mint Amount

Preview the tokens you would receive for a given contribution:

```clarity
(contract-call? .ProteinShift calculate-mint-amount u1000000 u1)
```

### Transfer Tokens

Transfer PSHIFT tokens to another address:

```clarity
(contract-call? .ProteinShift transfer u500000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 none)
```

Transfer with memo:

```clarity
(contract-call? .ProteinShift transfer u500000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 (some 0x48656C6C6F))
```

### Burn Tokens

Burn tokens to reduce supply:

```clarity
(contract-call? .ProteinShift burn u100000)
```

### Query Functions

Check token balance:

```clarity
(contract-call? .ProteinShift get-balance tx-sender)
```

Get producer information:

```clarity
(contract-call? .ProteinShift get-producer-info 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Get sector statistics:

```clarity
(contract-call? .ProteinShift get-sector-stats u1)
```

## Contract Functions

### Public Functions

#### Producer Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-producer` | `(sector uint)` | Register as a producer in a specific sector (1-3) |
| `mint-tokens` | `(amount uint)` | Mint PSHIFT tokens based on contribution and growth index |
| `transfer` | `(amount uint) (sender principal) (recipient principal) (memo (optional (buff 34)))` | Transfer tokens between accounts |
| `burn` | `(amount uint)` | Burn tokens from caller's balance |

#### Admin Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `update-growth-index` | `(sector uint) (new-index uint)` | Update sector growth index (owner/oracle only) |
| `add-oracle` | `(oracle principal)` | Add an authorized oracle address (owner only) |
| `remove-oracle` | `(oracle principal)` | Remove an authorized oracle (owner only) |
| `set-minting-paused` | `(paused bool)` | Pause or unpause token minting (owner only) |
| `set-min-growth-index` | `(new-min uint)` | Set minimum growth index for minting (owner only) |
| `deactivate-producer` | `(producer principal)` | Deactivate a producer account (owner only) |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-balance` | `(account principal)` | `uint` | Get token balance for an account |
| `get-total-supply` | none | `uint` | Get total token supply |
| `get-total-minted` | none | `uint` | Get total tokens minted |
| `get-producer-info` | `(producer principal)` | `optional` | Get producer registration details |
| `get-sector-growth-index` | `(sector uint)` | `uint` | Get current growth index for a sector |
| `get-sector-stats` | `(sector uint)` | `optional` | Get statistics for a sector |
| `is-oracle-authorized` | `(oracle principal)` | `bool` | Check if address is authorized oracle |
| `is-minting-paused` | none | `bool` | Check if minting is paused |
| `get-min-growth-index` | none | `uint` | Get minimum growth index requirement |
| `calculate-mint-amount` | `(amount uint) (sector uint)` | `uint` | Calculate tokens for given contribution |
| `get-name` | none | `string` | Returns "ProteinShift Token" |
| `get-symbol` | none | `string` | Returns "PSHIFT" |
| `get-decimals` | none | `uint` | Returns u6 |
| `get-token-uri` | none | `optional string` | Returns token metadata URI |

## Deployment Guide

### Devnet Deployment

1. Start the Devnet environment:
```bash
clarinet devnet start
```

2. Deploy the contract using Clarinet:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Ensure you have testnet STX tokens for deployment fees

3. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Generate the deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully before proceeding

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. **Add Authorized Oracles**: Configure trusted oracle addresses to update growth indices
```clarity
(contract-call? .ProteinShift add-oracle 'SP_ORACLE_ADDRESS)
```

2. **Set Initial Growth Indices**: Initialize sector growth indices
```clarity
(contract-call? .ProteinShift update-growth-index u1 u50)
(contract-call? .ProteinShift update-growth-index u2 u40)
(contract-call? .ProteinShift update-growth-index u3 u60)
```

3. **Verify Configuration**: Check minting status and minimum growth index
```clarity
(contract-call? .ProteinShift is-minting-paused)
(contract-call? .ProteinShift get-min-growth-index)
```

## Security Notes

### Access Control

- **Contract Owner**: The deploying address becomes the permanent contract owner with administrative privileges
- **Oracle Authorization**: Only the contract owner can add or remove oracle addresses
- **Producer Deactivation**: The contract owner can deactivate producers who violate protocol rules

### Minting Mechanism

- Minting requires the sector growth index to meet the minimum threshold (default: 10)
- The growth bonus formula: `bonus = (amount * growth_index * 100) / 10000`
- Minting can be paused globally by the contract owner in case of emergencies

### Best Practices

1. **Oracle Security**: Use multi-signature wallets or decentralized oracle networks for growth index updates
2. **Minimum Growth Index**: Set appropriate minimum thresholds to prevent excessive minting during low-growth periods
3. **Monitor Sector Stats**: Regularly review sector statistics for anomalies
4. **Gradual Rollout**: Consider starting with minting paused and enabling after thorough testing

### Known Limitations

- Producer registration is permanent; producers cannot change sectors after registration
- The contract owner address cannot be changed after deployment
- No built-in governance mechanism for parameter changes

### Audit Recommendations

Before mainnet deployment:
- Conduct a thorough smart contract audit
- Test all edge cases in devnet and testnet environments
- Verify oracle integration and data accuracy
- Implement monitoring for unusual minting patterns

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For more information, visit [https://proteinshift.io](https://proteinshift.io) or join our community channels.
