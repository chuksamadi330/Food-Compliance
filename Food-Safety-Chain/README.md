# Food Safety Certification and Supply Chain Traceability Platform

## Overview

A blockchain-based smart contract system built on the Stacks blockchain for managing food safety certifications, inspector credentials, supply chain tracking with environmental monitoring, and maintaining immutable audit trails for complete product lifecycle transparency from production to distribution.

## Features

### Core Functionality

- Product registration with complete manufacturing metadata
- Multi-standard food safety certification management
- Inspector authorization and credential management
- Supply chain event tracking with environmental monitoring
- Immutable audit trail for all certification actions
- Batch verification operations
- Product ownership transfer
- Emergency operations and contract suspension

### Supported Certifications

1. Organic (certification-organic: u1)
2. Halal (certification-halal: u2)
3. Kosher (certification-kosher: u3)
4. Non-GMO (certification-non-gmo: u4)
5. Fair Trade (certification-fair-trade: u5)
6. Gluten-Free (certification-gluten-free: u6)
7. Vegan (certification-vegan: u7)

## Data Structures

### Food Products Map

Stores registered food product information:
- Product identifier (string-ascii 64)
- Manufacturing principal
- Product name, category, and origin location
- Manufacturing date and batch identifier
- Active status and registration block height

### Issued Certifications Map

Tracks all issued certifications:
- Product identifier and certification type
- Certifying inspector
- Issuance and expiration block heights
- Certification document hash
- Validity status and notes

### Authorized Inspectors Map

Manages inspector authorizations:
- Inspector principal and certification type
- Authorizing principal and authorization block height
- Authorization status and inspector name

### Supply Chain Events Map

Records supply chain tracking events:
- Product identifier and event sequence number
- Event category, location, and block height
- Handling principal and event description
- Optional temperature reading and humidity percentage

### Certification Audit Trail Map

Maintains complete audit history:
- Product identifier and audit entry number
- Certification type and audit action
- Action block height, performer, and justification

## Public Functions

### Product Management

#### register-food-product
Registers a new food product with manufacturing details.

Parameters:
- product-identifier (string-ascii 64)
- product-name (string-utf8 256)
- product-category (string-ascii 32)
- origin-location (string-utf8 128)
- manufacturing-date (uint)
- batch-identifier (string-ascii 32)

Returns: (ok product-identifier) or error

#### modify-product-active-status
Updates the active status flag of a product.

Parameters:
- product-identifier (string-ascii 64)
- new-active-status (bool)

Returns: (ok true) or error

#### transfer-product-ownership
Transfers product ownership to a different principal.

Parameters:
- product-identifier (string-ascii 64)
- new-manufacturing-principal (principal)

Returns: (ok true) or error

### Inspector Management

#### grant-inspector-authorization
Grants inspector authorization for a specific certification type. Admin only.

Parameters:
- inspector-principal (principal)
- certification-type (uint)
- inspector-name (string-utf8 128)

Returns: (ok true) or error

#### revoke-inspector-authorization
Revokes inspector authorization for a certification type. Admin only.

Parameters:
- inspector-principal (principal)
- certification-type (uint)

Returns: (ok true) or error

### Certification Management

#### issue-product-certification
Issues a new food safety certification to a product.

Parameters:
- product-identifier (string-ascii 64)
- certification-type (uint)
- expiration-block-height (uint)
- certification-document-hash (buff 32)
- certification-notes (string-utf8 512)

Returns: (ok true) or error

#### renew-product-certification
Renews an existing certification with updated expiration.

Parameters:
- product-identifier (string-ascii 64)
- certification-type (uint)
- new-expiration-block-height (uint)
- new-certification-document-hash (buff 32)
- certification-notes (string-utf8 512)

Returns: (ok true) or error

#### revoke-product-certification
Revokes a product certification due to violations.

Parameters:
- product-identifier (string-ascii 64)
- certification-type (uint)
- revocation-justification (string-utf8 256)

Returns: (ok true) or error

#### emergency-revoke-certification
Emergency revocation by contract administrator.

Parameters:
- product-identifier (string-ascii 64)
- certification-type (uint)
- revocation-justification (string-utf8 256)

Returns: (ok true) or error

### Supply Chain Tracking

#### record-supply-chain-event
Records a supply chain event with environmental monitoring.

Parameters:
- product-identifier (string-ascii 64)
- event-category (string-ascii 32)
- event-location (string-utf8 128)
- event-description (string-utf8 256)
- temperature-reading (optional int)
- humidity-percentage (optional uint)

Returns: (ok event-sequence-number) or error

### Batch Operations

#### batch-verify-organic-certifications
Verifies organic certifications for multiple products.

Parameters:
- product-identifiers (list 10 (string-ascii 64))

Returns: (ok list) with verification results

#### batch-verify-halal-certifications
Verifies halal certifications for multiple products.

Parameters:
- product-identifiers (list 10 (string-ascii 64))

Returns: (ok list) with verification results

#### batch-verify-kosher-certifications
Verifies kosher certifications for multiple products.

Parameters:
- product-identifiers (list 10 (string-ascii 64))

Returns: (ok list) with verification results

### Verification Functions

#### verify-all-product-certifications
Verifies all certification types for a product.

Parameters:
- product-identifier (string-ascii 64)

Returns: (ok object) with all certification statuses

#### verify-organic-and-non-gmo-certifications
Verifies both organic and non-GMO certifications.

Parameters:
- product-identifier (string-ascii 64)

Returns: (ok object) with verification results

#### verify-religious-dietary-certifications
Verifies halal and kosher certifications.

Parameters:
- product-identifier (string-ascii 64)

Returns: (ok object) with verification results

#### verify-certification-document-hash
Verifies a certification document hash matches stored hash.

Parameters:
- product-identifier (string-ascii 64)
- certification-type (uint)
- provided-hash (buff 32)

Returns: (ok bool) or error

### Contract Administration

#### emergency-suspend-operations
Suspends all contract operations. Admin only.

Returns: (ok true) or error

#### resume-normal-operations
Resumes normal contract operations. Admin only.

Returns: (ok true) or error

#### initialize-contract-with-admin
Initializes contract with default administrator authorization. Admin only.

Returns: (ok true) or error

## Read-Only Functions

### get-product-details
Retrieves complete product information by identifier.

Parameters:
- product-identifier (string-ascii 64)

Returns: (optional product-record)

### get-active-certification
Retrieves active certification if valid and not expired.

Parameters:
- product-identifier (string-ascii 64)
- certification-type (uint)

Returns: (optional certification-record)

### check-inspector-authorization
Verifies inspector authorization status.

Parameters:
- inspector-principal (principal)
- certification-type (uint)

Returns: bool

### get-all-product-certifications
Retrieves all valid certifications for a product.

Parameters:
- product-identifier (string-ascii 64)

Returns: object with all certification types

### get-supply-chain-event-details
Retrieves specific supply chain event details.

Parameters:
- product-identifier (string-ascii 64)
- event-sequence-number (uint)

Returns: (optional event-record)

### get-audit-trail-entry
Retrieves specific audit trail entry.

Parameters:
- product-identifier (string-ascii 64)
- audit-entry-number (uint)

Returns: (optional audit-record)

### validate-certification-type
Validates certification type identifier.

Parameters:
- certification-type (uint)

Returns: bool

### check-product-exists
Checks if product exists in registry.

Parameters:
- product-identifier (string-ascii 64)

Returns: bool

### check-certification-expiration
Checks if certification has expired.

Parameters:
- product-identifier (string-ascii 64)
- certification-type (uint)

Returns: bool

### get-contract-statistics
Returns current contract operational statistics.

Returns: object with contract state information

### validate-product-data-integrity
Validates product data integrity and returns status.

Parameters:
- product-identifier (string-ascii 64)

Returns: (ok object) with validation results

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (u1001): Caller lacks required permissions
- ERR-PRODUCT-NOT-FOUND (u1002): Product identifier not found
- ERR-CERTIFICATE-NOT-FOUND (u1003): Certificate not found
- ERR-INVALID-CERTIFICATE-TYPE (u1004): Invalid certification type
- ERR-PRODUCT-ALREADY-EXISTS (u1005): Product already registered
- ERR-CERTIFICATE-EXPIRED (u1006): Certificate has expired
- ERR-INSPECTOR-NOT-AUTHORIZED (u1007): Inspector lacks authorization
- ERR-INVALID-INPUT (u1008): Input validation failed
- ERR-CERTIFICATE-ALREADY-ISSUED (u1009): Certificate already issued
- ERR-SUPPLY-CHAIN-EVENT-NOT-FOUND (u1010): Event not found

## Validation Rules

### String Length Constraints
- Product identifier: 1-64 characters (ASCII)
- Product name: minimum 1 character (UTF-8, max 256)
- Product category: minimum 1 character (ASCII, max 32)
- Origin location: minimum 1 character (UTF-8, max 128)
- Batch identifier: 1-32 characters (ASCII)
- Certification notes: minimum 1 character (UTF-8, max 512)

### Environmental Monitoring
- Temperature: -100 to 100 (integer)
- Humidity: 0 to 100 (percentage)

### Temporal Constraints
- Manufacturing date must be greater than 0
- Expiration block height must be greater than current block height
- Certifications automatically expire based on block height

## Security Features

- Role-based access control with contract administrator
- Inspector authorization per certification type
- Input validation and sanitization
- Emergency suspension capability
- Immutable audit trail for all actions
- Product ownership verification
- Document hash verification for certification integrity

## Usage Example

```clarity
;; 1. Initialize contract (admin only)
(contract-call? .food-safety initialize-contract-with-admin)

;; 2. Grant inspector authorization
(contract-call? .food-safety grant-inspector-authorization 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1
    u"Organic Inspector John Doe")

;; 3. Register a product
(contract-call? .food-safety register-food-product
    "PROD-2024-001"
    u"Organic Wheat Flour"
    "FLOUR"
    u"Kansas, USA"
    u1704067200
    "BATCH-2024-001")

;; 4. Issue certification
(contract-call? .food-safety issue-product-certification
    "PROD-2024-001"
    u1
    u2000000
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
    u"Passed all organic certification requirements")

;; 5. Record supply chain event
(contract-call? .food-safety record-supply-chain-event
    "PROD-2024-001"
    "STORAGE"
    u"Distribution Center A"
    u"Product stored in temperature-controlled facility"
    (some 4)
    (some u65))

;; 6. Verify certification
(contract-call? .food-safety verify-all-product-certifications "PROD-2024-001")
```