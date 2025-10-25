# RightsTrading

A decentralized marketplace for buying and selling zoning permits for vertical building expansion on the Stacks blockchain.

## Overview

RightsTrading is a smart contract that enables property owners to tokenize and trade zoning permits as NFTs. These permits grant rights for vertical building expansion or feature additions, creating a liquid market for development rights that were previously difficult to transfer.

## Features

- **NFT-based Permits**: Each zoning permit is represented as a unique non-fungible token
- **Permit Issuance**: Authorized issuer can mint new permits with specific parameters
- **Marketplace Functionality**: Built-in listing and purchasing system
- **Platform Fees**: Configurable platform fee structure (default 2.5%)
- **Permit Tracking**: Complete ownership and transfer history
- **Expiry Management**: Time-bound permits with block-based expiration
- **Transfer Controls**: Direct transfers between parties outside of marketplace sales

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Token Standard**: Non-Fungible Token (NFT)
- **Network Support**: Mainnet, Testnet, Devnet

### Contract Details

- **Contract Name**: RightsTrading
- **Version**: 1.0.0
- **NFT**: `zoning-permit`
- **Default Platform Fee**: 2.5% (250 basis points)
- **Maximum Platform Fee**: 10% (1000 basis points)

### Permit Properties

Each permit contains the following metadata:

- **Owner**: Principal address of the current owner
- **Property ID**: Unique identifier for the property (up to 64 ASCII characters)
- **Permit Type**: Classification of the permit (up to 32 ASCII characters)
- **Max Height Increase**: Maximum additional height allowed (in units)
- **Expiry Block**: Block height at which the permit expires
- **Issued At**: Block height when the permit was issued

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or later
- [Node.js](https://nodejs.org/) v16 or later (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd RightsTrading
```

2. Navigate to the contract directory:
```bash
cd RightsTrading_contract
```

3. Install dependencies (if using npm):
```bash
npm install
```

4. Run Clarinet console to interact with the contract:
```bash
clarinet console
```

## Usage Examples

### Issue a New Permit

Only the contract owner can issue new permits:

```clarity
(contract-call? .RightsTrading issue-permit
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
    "PROPERTY-123-MAIN-ST"                        ;; property-id
    "VERTICAL-EXPANSION"                          ;; permit-type
    u50                                           ;; max-height-increase (50 units)
    u52560                                        ;; valid-for-blocks (~1 year)
)
```

### List a Permit for Sale

Permit owners can list their permits on the marketplace:

```clarity
(contract-call? .RightsTrading list-permit
    u1          ;; permit-id
    u1000000    ;; price in microSTX (1 STX)
)
```

### Update Listing Price

Change the price of an already listed permit:

```clarity
(contract-call? .RightsTrading update-listing-price
    u1          ;; permit-id
    u1500000    ;; new-price in microSTX (1.5 STX)
)
```

### Buy a Listed Permit

Purchase a permit from the marketplace:

```clarity
(contract-call? .RightsTrading buy-permit u1)
```

### Delist a Permit

Remove a permit from the marketplace:

```clarity
(contract-call? .RightsTrading delist-permit u1)
```

### Transfer a Permit

Transfer a permit directly to another address (off-marketplace):

```clarity
(contract-call? .RightsTrading transfer-permit
    u1                                            ;; permit-id
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; recipient
)
```

### Query Permit Information

Get details about a specific permit:

```clarity
(contract-call? .RightsTrading get-permit u1)
```

### Check Listing Status

View listing details for a permit:

```clarity
(contract-call? .RightsTrading get-listing u1)
```

### Check Permit Expiration

Verify if a permit has expired:

```clarity
(contract-call? .RightsTrading is-permit-expired u1)
```

### Get Owner's Permit Count

Check how many permits an address owns:

```clarity
(contract-call? .RightsTrading get-owner-permit-count
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

## Contract Functions Documentation

### Public Functions

#### issue-permit
Issues a new zoning permit to a recipient (contract owner only).

**Parameters:**
- `recipient` (principal): Address to receive the permit
- `property-id` (string-ascii 64): Unique property identifier
- `permit-type` (string-ascii 32): Type/classification of permit
- `max-height-increase` (uint): Maximum height increase allowed
- `valid-for-blocks` (uint): Number of blocks until expiration

**Returns:** `(response uint uint)` - Permit ID on success

**Errors:**
- `u100`: Not contract owner
- `u106`: Permit already exists

---

#### list-permit
Lists a permit for sale on the marketplace.

**Parameters:**
- `permit-id` (uint): ID of the permit to list
- `price` (uint): Sale price in microSTX

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: Permit not found
- `u102`: Already listed
- `u105`: Not permit owner
- `u107`: Invalid price (must be > 0)

---

#### update-listing-price
Updates the price of a listed permit.

**Parameters:**
- `permit-id` (uint): ID of the listed permit
- `new-price` (uint): New price in microSTX

**Returns:** `(response bool uint)`

**Errors:**
- `u103`: Not listed
- `u105`: Not permit owner
- `u107`: Invalid price

---

#### delist-permit
Removes a permit from the marketplace.

**Parameters:**
- `permit-id` (uint): ID of the permit to delist

**Returns:** `(response bool uint)`

**Errors:**
- `u103`: Not listed
- `u105`: Not permit owner

---

#### buy-permit
Purchases a listed permit from the marketplace.

**Parameters:**
- `permit-id` (uint): ID of the permit to purchase

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: Permit not found
- `u103`: Not listed
- `u109`: Cannot buy own permit

---

#### transfer-permit
Transfers a permit to another address (direct transfer, not a sale).

**Parameters:**
- `permit-id` (uint): ID of the permit to transfer
- `recipient` (principal): Address to receive the permit

**Returns:** `(response bool uint)`

**Errors:**
- `u101`: Permit not found
- `u105`: Not permit owner
- `u109`: Cannot transfer to self

---

#### set-platform-fee
Updates the platform fee percentage (contract owner only).

**Parameters:**
- `new-fee` (uint): New fee in basis points (e.g., 250 = 2.5%)

**Returns:** `(response bool uint)`

**Errors:**
- `u100`: Not contract owner
- `u107`: Invalid fee (maximum 10%)

---

### Read-Only Functions

#### get-permit
Returns permit details for a given permit ID.

**Parameters:**
- `permit-id` (uint)

**Returns:** `(optional { owner, property-id, permit-type, max-height-increase, expiry-block, issued-at })`

---

#### get-listing
Returns listing details for a given permit ID.

**Parameters:**
- `permit-id` (uint)

**Returns:** `(optional { seller, price, listed-at })`

---

#### get-permit-owner
Returns the current owner of a permit.

**Parameters:**
- `permit-id` (uint)

**Returns:** `(optional principal)`

---

#### get-total-permits
Returns the total number of permits issued.

**Returns:** `(response uint uint)`

---

#### get-owner-permit-count
Returns the number of permits owned by an address.

**Parameters:**
- `owner` (principal)

**Returns:** `(response uint uint)`

---

#### get-platform-fee
Returns the current platform fee in basis points.

**Returns:** `(response uint uint)`

---

#### is-permit-expired
Checks if a permit has expired based on current block height.

**Parameters:**
- `permit-id` (uint)

**Returns:** `(response bool uint)`

---

#### is-listed
Checks if a permit is currently listed for sale.

**Parameters:**
- `permit-id` (uint)

**Returns:** `(response bool uint)`

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Permit not found |
| u102 | err-already-listed | Permit is already listed |
| u103 | err-not-listed | Permit is not listed |
| u104 | err-insufficient-funds | Insufficient funds for transaction |
| u105 | err-not-permit-owner | Caller is not the permit owner |
| u106 | err-already-exists | Permit already exists |
| u107 | err-invalid-price | Invalid price specified |
| u108 | err-transfer-failed | NFT transfer failed |
| u109 | err-self-transfer | Cannot transfer to self |

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract (automatically deployed in console mode)

3. Interact with the contract using the usage examples above

### Testnet Deployment

1. Configure your testnet settings in `RightsTrading_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --devnet testnet
```

3. Note the deployed contract address for frontend integration

### Mainnet Deployment

1. Review and update `RightsTrading_contract/settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify the contract deployment on a Stacks blockchain explorer

## Security Notes

### Platform Fee Protection
- Maximum platform fee is capped at 10% (1000 basis points)
- Only the contract owner can modify the platform fee
- Fee changes do not affect existing listings retroactively

### Ownership Verification
- All ownership transfers are validated through NFT ownership checks
- Permits cannot be transferred to the same address (self-transfer protection)
- Buyers cannot purchase their own listings

### Expiry Management
- Permits have block-based expiration dates
- The contract does not automatically invalidate expired permits
- Applications integrating this contract should check expiration status before accepting permits

### Marketplace Safety
- Listings must have a price greater than zero
- Payment is split automatically between seller and platform
- NFT transfer and payment occur atomically (all-or-nothing)
- Listings are automatically removed after successful purchase

### Best Practices

1. **Always verify permit ownership** before accepting it for property modifications
2. **Check expiry status** using `is-permit-expired` before relying on a permit
3. **Validate permit details** match the intended property and use case
4. **Monitor platform fees** as they affect the final price paid by buyers
5. **Use testnet first** for all integration testing before mainnet deployment

### Known Limitations

- The contract does not enforce or validate real-world property ownership
- Permit validity is based solely on block height, not real-world dates
- No mechanism for permit revocation after issuance (except expiration)
- Platform fee changes require contract owner action; consider governance mechanisms for production use
- No built-in dispute resolution or escrow functionality

## License

This project is provided as-is for educational and commercial purposes. Please ensure compliance with local zoning and property regulations when implementing this system in production.

## Contributing

Contributions are welcome. Please ensure all changes include appropriate tests and documentation updates.

## Support

For issues, questions, or contributions, please open an issue in the repository.
