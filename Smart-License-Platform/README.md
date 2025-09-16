# Decentralized Digital License Management Platform

A robust blockchain-based platform built on Stacks for issuing, managing, and transferring time-sensitive digital licenses with comprehensive access controls, ownership verification, and administrative governance for enterprise license management.

## Overview

This smart contract provides a complete solution for managing digital licenses on the blockchain, offering features such as time-based expiration, transferability controls, user portfolio management, and administrative oversight. It's designed for enterprise use cases where digital assets need to be licensed, tracked, and managed in a decentralized manner.

## Features

- **License Creation**: Issue new digital licenses with customizable validity periods
- **Ownership Management**: Track and manage license ownership across users
- **Transfer System**: Enable or disable license transfers with proper validation
- **Expiration Control**: Automatic expiration handling and manual extension capabilities
- **Portfolio Management**: User-specific license portfolios with limits
- **Administrative Controls**: Contract ownership management and maintenance modes
- **Comprehensive Validation**: Input validation and error handling throughout

## Contract Architecture

### Core Data Structures

#### License Information Store
```clarity
{
  current-owner: principal,
  creation-stacks-block-height: uint,
  validity-end-block: uint,
  transferable-status: bool,
  active-status: bool,
  license-metadata-uri: string-ascii
}
```

#### User License Portfolios
Each user can hold up to 20 licenses, tracked in individual portfolio maps.

### Key Constants

- **Maximum Licenses Per User**: 20
- **Minimum License Duration**: 1 block
- **Error Codes**: Comprehensive error handling with specific codes (100-110)

## Functions

### Read-Only Functions

#### `get-license-information(license-id: uint)`
Retrieves complete license information for a given license ID.

#### `get-user-license-portfolio(user-address: principal)`
Returns a list of all license IDs owned by a specific user.

#### `check-license-validity-status(license-id: uint)`
Checks if a license is currently active and not expired.

#### `get-platform-license-count()`
Returns the total number of licenses issued on the platform.

#### `verify-contract-ownership()`
Verifies if the transaction sender is the contract owner.

#### `get-maintenance-status()`
Returns the current maintenance status of the platform.

### Public Functions

#### `create-new-digital-license(license-holder, validity-period-blocks, allow-transfer, metadata-uri)`
Creates a new digital license with specified parameters.

**Parameters:**
- `license-holder`: Principal address of the license recipient
- `validity-period-blocks`: Duration of license validity in blocks
- `allow-transfer`: Boolean indicating if the license can be transferred
- `metadata-uri`: URI containing license metadata (max 256 characters)

**Returns:** License ID on success

#### `transfer-license-ownership(license-id, new-owner)`
Transfers license ownership from current owner to a new owner.

**Requirements:**
- Caller must be current license owner
- License must be transferable
- License must be active and not expired
- Cannot transfer to self

#### `extend-license-expiration(license-id, additional-blocks)`
Extends the expiration date of a license by adding additional blocks.

**Authorization:** Contract owner or current license owner

#### `deactivate-license(license-id)`
Permanently deactivates a license.

**Authorization:** Contract owner only

#### `update-contract-ownership(new-contract-owner)`
Transfers contract ownership to a new principal.

**Authorization:** Current contract owner only

#### `set-maintenance-mode(enable-maintenance)`
Enables or disables platform maintenance mode.

**Authorization:** Contract owner only

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| 101 | ERR-LICENSE-NOT-FOUND | License ID does not exist |
| 102 | ERR-LICENSE-EXPIRED | License has expired |
| 103 | ERR-TRANSFER-NOT-PERMITTED | License is not transferable |
| 104 | ERR-PLATFORM-UNDER-MAINTENANCE | Platform is in maintenance mode |
| 105 | ERR-SELF-TRANSFER-ATTEMPT | Cannot transfer license to self |
| 106 | ERR-INVALID-DURATION-SPECIFIED | Invalid duration parameters |
| 107 | ERR-LICENSE-LIMIT-EXCEEDED | User has reached maximum license limit |
| 108 | ERR-DUPLICATE-LICENSE-DETECTED | License already exists in portfolio |
| 109 | ERR-INVALID-PRINCIPAL-ADDRESS | Invalid principal address provided |
| 110 | ERR-EMPTY-METADATA-PROVIDED | Metadata string is empty |

## Usage Examples

### Creating a New License
```clarity
(contract-call? .license-platform create-new-digital-license 
  'SP1234567890ABCDEF 
  u1000 
  true 
  "https://metadata.example.com/license1")
```

### Transferring a License
```clarity
(contract-call? .license-platform transfer-license-ownership 
  u1 
  'SP0987654321FEDCBA)
```

### Checking License Validity
```clarity
(contract-call? .license-platform check-license-validity-status u1)
```

### Extending License Duration
```clarity
(contract-call? .license-platform extend-license-expiration 
  u1 
  u500)
```

## Security Features

- **Access Control**: Role-based permissions for contract operations
- **Input Validation**: Comprehensive validation of all input parameters
- **Maintenance Mode**: Emergency stop functionality for platform maintenance
- **Ownership Verification**: Secure ownership tracking and verification
- **Transfer Restrictions**: Granular control over license transferability

## Deployment Considerations

### Prerequisites
- Stacks blockchain environment
- Clarity smart contract deployment tools
- Sufficient STX tokens for deployment and operations

### Configuration
- Set appropriate contract owner during deployment
- Configure maintenance mode as needed
- Ensure metadata URI endpoints are accessible and reliable

### Best Practices
- Regularly monitor license expiration dates
- Implement proper metadata storage solutions
- Set up monitoring for contract events and state changes
- Establish governance procedures for contract ownership transfers

## Integration Guidelines

### Frontend Integration
- Use Stacks.js for blockchain interactions
- Implement proper error handling for all error codes
- Cache license data appropriately to reduce blockchain calls
- Provide user-friendly interfaces for license management

### Backend Integration
- Monitor blockchain events for license state changes
- Implement off-chain metadata storage and retrieval
- Set up automated notifications for license expiration
- Maintain audit logs for compliance requirements