## Overview

Immutable blockchain-based provenance tracking system for supply chains, ensuring transparency from origin to consumer.

## Changes

### Smart Contract Implementation

**provenance-registry.clar** - Supply chain tracking contract implementing:

- **Product Registration**: Register products with origin, description, and category details
- **Provenance Events**: Record supply chain events with location and timestamp
- **Custody Transfers**: Transfer product custody between authorized handlers
- **Status Updates**: Update product status throughout journey
- **Certification Management**: Add and revoke product certifications
- **Checkpoint Tracking**: Record geographic checkpoints with notes
- **Handler Authorization**: Authorize and revoke handlers for products
- **Event Tracking**: Complete audit trail of all product movements

### Data Structures

- Product registry with comprehensive details
- Handler authorization tracking
- Provenance event database
- Event counter per product
- Custody transfer records
- Certification management
- Geographic checkpoint history

### Read-Only Functions

- Product information queries
- Event history lookup
- Event count per product
- Handler authorization verification
- Custody transfer records
- Certification details
- Platform statistics

### Security Features

- Handler authorization required for actions
- Creator-only handler management
- Current handler verification for custody transfers
- Certification issuer verification
- Immutable event records
- Complete audit trail

## Technical Details

- **Lines of Code**: 366 lines of Clarity
- **Contract Type**: Supply chain provenance registry
- **Error Handling**: Comprehensive error codes
- **State Management**: Event counter and handler tracking

## Testing

Contract passes `clarinet check` with 16 warnings (standard unchecked data warnings).

## Use Cases

1. Food traceability and safety
2. Luxury goods authentication
3. Pharmaceutical supply chain
4. Electronics component tracking
5. Ethical sourcing verification
