# GridStack

A decentralized platform for managing energy grid infrastructure, battery storage allocation, renewable energy credits, and peer-to-peer energy trading on the Stacks blockchain.

## Overview

GridStack enables the modernization of energy grids through blockchain technology, providing transparent and efficient mechanisms for:
- Renewable energy credit management
- Battery storage infrastructure registration and allocation
- Grid infrastructure investment tracking
- Peer-to-peer energy trading marketplace

## Features

### Energy Credit Management
- Mint energy credits for renewable energy producers
- Transfer energy credits between participants
- Track total energy credits in the system
- Balance tracking for all users

### Battery Storage Infrastructure
- Register battery storage units with capacity and location data
- Allocate energy to battery storage facilities
- Withdraw stored energy on demand
- Real-time capacity tracking and status management
- Support for battery status updates (online, offline, maintenance)

### Grid Infrastructure Investment
- Direct investment in grid modernization projects
- Support for multiple infrastructure types (solar, wind, transmission, storage)
- Investment tracking with location and timestamp data
- Transparent record of total grid investments

### Peer-to-Peer Energy Trading
- Create sell orders for energy credits
- Fill trade orders with automatic settlement
- Cancel unfilled orders with energy return
- Market-driven pricing mechanism

## Technical Specifications

### Blockchain
- **Network**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0

### Contract Architecture

#### Data Variables
- `total-energy-credits`: Total energy credits in circulation (kWh)
- `total-battery-capacity`: Aggregate battery storage capacity (kWh)
- `total-grid-investments`: Total capital invested in grid infrastructure (micro-STX)
- `energy-price-per-kwh`: Reference energy price (micro-STX per kWh, default: 100)

#### Data Maps
- `energy-balances`: User energy credit balances (principal → uint)
- `battery-storage`: Battery unit registry (id → battery details)
- `grid-investments`: Infrastructure investment records (id → investment details)
- `energy-allocations`: Energy storage allocation tracking
- `trade-orders`: Energy marketplace orders (id → order details)

#### Error Codes
- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Unauthorized access
- `u103`: Insufficient balance
- `u104`: Invalid amount
- `u105`: Resource already exists
- `u106`: Insufficient battery capacity
- `u107`: Battery offline
- `u108`: Invalid status

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- Node.js and npm (for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GridStack
```

2. Navigate to the contract directory:
```bash
cd GridStack_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Mint Energy Credits

Renewable energy producers can mint credits representing generated energy:

```clarity
(contract-call? .GridStack mint-energy-credits u1000)
;; Mints 1000 kWh of energy credits
```

### Register a Battery Storage Unit

Battery owners can register their storage facilities:

```clarity
(contract-call? .GridStack register-battery u5000 "New York, NY")
;; Registers a 5000 kWh battery in New York
;; Returns: (ok battery-id)
```

### Allocate Energy to Battery

Store energy credits in a registered battery:

```clarity
(contract-call? .GridStack allocate-energy-to-battery u1 u500)
;; Allocates 500 kWh to battery #1
```

### Invest in Grid Infrastructure

Invest in grid modernization projects:

```clarity
(contract-call? .GridStack invest-in-grid u1000000 "solar" "California")
;; Invests 1 STX in solar infrastructure in California
;; Returns: (ok investment-id)
```

### Create an Energy Trade Order

Sell energy credits on the marketplace:

```clarity
(contract-call? .GridStack create-trade-order u100 u150)
;; Creates order to sell 100 kWh at 150 micro-STX per kWh
;; Returns: (ok trade-id)
```

### Fill a Trade Order

Purchase energy from the marketplace:

```clarity
(contract-call? .GridStack fill-trade-order u1)
;; Fills trade order #1, transferring STX to seller and energy to buyer
```

## Contract Functions Documentation

### Public Functions

#### Energy Credit Operations

**`mint-energy-credits`**
```clarity
(mint-energy-credits (amount uint))
```
Mints new energy credits for the caller. Intended for renewable energy producers.
- Parameters: `amount` - Energy credits to mint (kWh)
- Returns: `(ok amount)` on success
- Errors: `err-invalid-amount` if amount is zero

**`transfer-energy`**
```clarity
(transfer-energy (recipient principal) (amount uint))
```
Transfers energy credits to another account.
- Parameters:
  - `recipient` - Recipient's principal address
  - `amount` - Energy credits to transfer (kWh)
- Returns: `(ok amount)` on success
- Errors: `err-invalid-amount`, `err-insufficient-balance`

#### Battery Storage Operations

**`register-battery`**
```clarity
(register-battery (capacity uint) (location (string-ascii 100)))
```
Registers a new battery storage unit.
- Parameters:
  - `capacity` - Total battery capacity (kWh)
  - `location` - Geographic location (max 100 characters)
- Returns: `(ok battery-id)` on success
- Errors: `err-invalid-amount` if capacity is zero

**`allocate-energy-to-battery`**
```clarity
(allocate-energy-to-battery (battery-id uint) (amount uint))
```
Allocates energy credits to a battery for storage.
- Parameters:
  - `battery-id` - Target battery identifier
  - `amount` - Energy to allocate (kWh)
- Returns: `(ok amount)` on success
- Errors: `err-not-found`, `err-insufficient-balance`, `err-insufficient-capacity`, `err-battery-offline`

**`withdraw-energy-from-battery`**
```clarity
(withdraw-energy-from-battery (battery-id uint) (amount uint))
```
Withdraws previously allocated energy from a battery.
- Parameters:
  - `battery-id` - Source battery identifier
  - `amount` - Energy to withdraw (kWh)
- Returns: `(ok amount)` on success
- Errors: `err-not-found`, `err-insufficient-balance`, `err-invalid-amount`

**`update-battery-status`**
```clarity
(update-battery-status (battery-id uint) (new-status (string-ascii 20)))
```
Updates battery operational status (owner only).
- Parameters:
  - `battery-id` - Battery identifier
  - `new-status` - New status ("online", "offline", "maintenance")
- Returns: `(ok true)` on success
- Errors: `err-not-found`, `err-unauthorized`

#### Investment Operations

**`invest-in-grid`**
```clarity
(invest-in-grid (amount uint) (infrastructure-type (string-ascii 50)) (location (string-ascii 100)))
```
Makes an investment in grid infrastructure.
- Parameters:
  - `amount` - Investment amount (micro-STX)
  - `infrastructure-type` - Type of infrastructure ("solar", "wind", "transmission", "storage")
  - `location` - Geographic location
- Returns: `(ok investment-id)` on success
- Errors: `err-invalid-amount`, STX transfer errors

#### Trading Operations

**`create-trade-order`**
```clarity
(create-trade-order (energy-amount uint) (price-per-kwh uint))
```
Creates a new energy sell order.
- Parameters:
  - `energy-amount` - Energy to sell (kWh)
  - `price-per-kwh` - Asking price (micro-STX per kWh)
- Returns: `(ok trade-id)` on success
- Errors: `err-invalid-amount`, `err-insufficient-balance`

**`fill-trade-order`**
```clarity
(fill-trade-order (trade-id uint))
```
Fills an existing trade order.
- Parameters: `trade-id` - Order identifier
- Returns: `(ok total-cost)` on success
- Errors: `err-not-found`, `err-invalid-status`, STX transfer errors

**`cancel-trade-order`**
```clarity
(cancel-trade-order (trade-id uint))
```
Cancels an open trade order (seller only).
- Parameters: `trade-id` - Order identifier
- Returns: `(ok true)` on success
- Errors: `err-not-found`, `err-unauthorized`, `err-invalid-status`

#### Administrative Operations

**`set-energy-price`**
```clarity
(set-energy-price (new-price uint))
```
Sets the reference energy price (contract owner only).
- Parameters: `new-price` - New price (micro-STX per kWh)
- Returns: `(ok new-price)` on success
- Errors: `err-owner-only`, `err-invalid-amount`

### Read-Only Functions

**`get-energy-balance`**
```clarity
(get-energy-balance (account principal))
```
Returns the energy credit balance for an account.

**`get-battery-info`**
```clarity
(get-battery-info (battery-id uint))
```
Returns complete information about a battery storage unit.

**`get-energy-allocation`**
```clarity
(get-energy-allocation (user principal) (battery-id uint))
```
Returns energy allocation details for a user-battery pair.

**`get-investment-info`**
```clarity
(get-investment-info (investment-id uint))
```
Returns details about a specific grid investment.

**`get-trade-order`**
```clarity
(get-trade-order (trade-id uint))
```
Returns information about a trade order.

**`get-total-energy-credits`**
```clarity
(get-total-energy-credits)
```
Returns the total energy credits in circulation.

**`get-total-battery-capacity`**
```clarity
(get-total-battery-capacity)
```
Returns the total registered battery capacity.

**`get-total-grid-investments`**
```clarity
(get-total-grid-investments)
```
Returns the total amount invested in grid infrastructure.

**`get-energy-price`**
```clarity
(get-energy-price)
```
Returns the current reference energy price.

**`get-contract-owner`**
```clarity
(get-contract-owner)
```
Returns the contract owner's principal address.

## Deployment Guide

### Local Development Network

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract GridStack
```

3. Interact with the contract in the console.

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[project]
name = "GridStack"
```

2. Deploy to testnet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Perform security audits
3. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

4. Review the deployment plan carefully
5. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

## Security Notes

### Access Control
- Contract owner has exclusive rights to set energy prices
- Battery owners can update their battery status
- Trade order cancellation restricted to the seller
- Investment funds are transferred to the contract owner

### Best Practices
- Always validate energy balances before operations
- Verify battery status is "online" before allocation
- Check sufficient capacity before energy allocation
- Ensure trade orders are "open" before filling
- Validate all amounts are greater than zero

### Known Considerations
- Energy credits can be minted without supply cap - implement governance for production environments
- Battery status updates are unrestricted in terms of valid states - consider implementing state validation
- Investment funds are sent to contract owner - consider implementing multisig or DAO treasury
- No time-lock or expiration on trade orders - consider implementing order expiration
- No slippage protection on trade fills - buyers should verify prices before filling

### Audit Recommendations
Before production deployment, conduct security audits focusing on:
- Access control mechanisms
- Integer overflow/underflow protection (Clarity provides built-in protection)
- State transition validation
- Economic attack vectors
- Front-running vulnerabilities in the trading system

## Use Cases

### Renewable Energy Producers
- Register generated renewable energy as credits
- Allocate excess energy to battery storage
- Sell energy credits on the marketplace
- Track production and trading history

### Battery Storage Operators
- Register storage facilities
- Earn fees from energy storage services
- Manage battery operational status
- Track capacity utilization

### Grid Infrastructure Investors
- Invest in modernization projects
- Support renewable energy infrastructure
- Receive transparent tracking of investments
- Participate in grid transformation

### Energy Consumers
- Purchase renewable energy credits
- Access battery storage for energy arbitrage
- Trade energy in a decentralized marketplace
- Support grid sustainability

## Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting pull requests
- Code follows Clarity best practices
- Documentation is updated for new features
- Security implications are considered and documented

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Version History

### v1.0.0
- Initial release
- Energy credit minting and transfer
- Battery storage registration and allocation
- Grid infrastructure investment tracking
- Peer-to-peer energy trading marketplace
- Complete read-only interface for data access
