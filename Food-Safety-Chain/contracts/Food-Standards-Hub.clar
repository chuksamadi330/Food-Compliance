;; Food Safety Certification and Supply Chain Traceability Platform Contract
;; A blockchain-based system for managing food safety certifications, inspector credentials,
;; supply chain tracking with environmental monitoring, and maintaining immutable audit trails
;; for complete product lifecycle transparency from production to distribution

;; Error constants for contract operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1001))
(define-constant ERR-PRODUCT-NOT-FOUND (err u1002))
(define-constant ERR-CERTIFICATE-NOT-FOUND (err u1003))
(define-constant ERR-INVALID-CERTIFICATE-TYPE (err u1004))
(define-constant ERR-PRODUCT-ALREADY-EXISTS (err u1005))
(define-constant ERR-CERTIFICATE-EXPIRED (err u1006))
(define-constant ERR-INSPECTOR-NOT-AUTHORIZED (err u1007))
(define-constant ERR-INVALID-INPUT (err u1008))
(define-constant ERR-CERTIFICATE-ALREADY-ISSUED (err u1009))
(define-constant ERR-SUPPLY-CHAIN-EVENT-NOT-FOUND (err u1010))

;; Administrator principal with elevated permissions
(define-constant contract-administrator tx-sender)

;; Supported food safety certification standard identifiers
(define-constant certification-organic u1)
(define-constant certification-halal u2)
(define-constant certification-kosher u3)
(define-constant certification-non-gmo u4)
(define-constant certification-fair-trade u5)
(define-constant certification-gluten-free u6)
(define-constant certification-vegan u7)

;; Core data map storing registered food product information with complete metadata
(define-map food-products
    { product-identifier: (string-ascii 64) }
    {
        manufacturing-principal: principal,
        product-name: (string-utf8 256),
        product-category: (string-ascii 32),
        origin-location: (string-utf8 128),
        manufacturing-date: uint,
        batch-identifier: (string-ascii 32),
        active-status: bool,
        registration-block-height: uint
    }
)

;; Certification records with validation details and expiration tracking
(define-map issued-certifications
    { product-identifier: (string-ascii 64), certification-type: uint }
    {
        certifying-inspector: principal,
        issuance-block-height: uint,
        expiration-block-height: uint,
        certification-document-hash: (buff 32),
        validity-status: bool,
        certification-notes: (string-utf8 512)
    }
)

;; Inspector authorization registry mapping inspectors to certification types
(define-map authorized-inspectors
    { inspector-principal: principal, certification-type: uint }
    {
        authorizing-principal: principal,
        authorization-block-height: uint,
        authorization-active: bool,
        inspector-name: (string-utf8 128)
    }
)

;; Supply chain event tracking with environmental condition monitoring
(define-map supply-chain-events
    { product-identifier: (string-ascii 64), event-sequence-number: uint }
    {
        event-category: (string-ascii 32),
        event-location: (string-utf8 128),
        event-block-height: uint,
        handling-principal: principal,
        event-description: (string-utf8 256),
        temperature-reading: (optional int),
        humidity-percentage: (optional uint)
    }
)

;; Complete audit trail for all certification lifecycle actions
(define-map certification-audit-trail
    { product-identifier: (string-ascii 64), audit-entry-number: uint }
    {
        certification-type: uint,
        audit-action: (string-ascii 32),
        action-block-height: uint,
        action-performer: principal,
        action-justification: (string-utf8 512)
    }
)

;; State variables for sequence generation and contract operational control
(define-data-var event-sequence-counter uint u1)
(define-data-var audit-sequence-counter uint u1)
(define-data-var contract-operational-status bool true)

;; Validates ASCII string length falls within acceptable minimum and maximum bounds
(define-private (validate-ascii-string-length (input-string (string-ascii 64)) (minimum-length uint) (maximum-length uint))
    (let ((string-length (len input-string)))
        (and (>= string-length minimum-length) (<= string-length maximum-length))
    )
)

;; Validates UTF-8 encoded string with 256 character limit meets minimum length
(define-private (validate-utf8-256-string (input-string (string-utf8 256)) (minimum-length uint))
    (>= (len input-string) minimum-length)
)

;; Validates UTF-8 encoded string with 128 character limit meets minimum length
(define-private (validate-utf8-128-string (input-string (string-utf8 128)) (minimum-length uint))
    (>= (len input-string) minimum-length)
)

;; Validates UTF-8 encoded string with 512 character limit meets minimum length
(define-private (validate-utf8-512-string (input-string (string-utf8 512)) (minimum-length uint))
    (>= (len input-string) minimum-length)
)

;; Validates ASCII string with 32 character limit meets minimum length
(define-private (validate-ascii-32-string (input-string (string-ascii 32)) (minimum-length uint))
    (>= (len input-string) minimum-length)
)

;; Validates batch number format adheres to length constraints
(define-private (validate-batch-number-format (batch-number (string-ascii 32)))
    (and 
        (> (len batch-number) u0)
        (<= (len batch-number) u32)
    )
)

;; Validates temperature reading falls within acceptable storage range
(define-private (validate-temperature-range (temperature-value (optional int)))
    (match temperature-value
        actual-value (and (>= actual-value -100) (<= actual-value 100))
        true
    )
)

;; Validates humidity percentage is within valid measurement range
(define-private (validate-humidity-range (humidity-value (optional uint)))
    (match humidity-value
        actual-value (<= actual-value u100)
        true
    )
)

;; Validates certification document hash contains valid data
(define-private (validate-document-hash-integrity (hash-value (buff 32)))
    (> (len hash-value) u0)
)

;; Sanitizes batch number input to prevent malformed data storage
(define-private (sanitize-batch-identifier (batch-number (string-ascii 32)))
    (if (validate-batch-number-format batch-number)
        batch-number
        "SANITIZED-BATCH"
    )
)

;; Retrieves complete product information from registry by identifier
(define-read-only (get-product-details (product-identifier (string-ascii 64)))
    (map-get? food-products { product-identifier: product-identifier })
)

;; Retrieves active certification if valid and not expired
(define-read-only (get-active-certification (product-identifier (string-ascii 64)) (certification-type uint))
    (let ((certificate-data (map-get? issued-certifications { product-identifier: product-identifier, certification-type: certification-type })))
        (match certificate-data
            certification-record (if (and (get validity-status certification-record) (>= (get expiration-block-height certification-record) block-height))
                    (some certification-record)
                    none)
            none
        )
    )
)

;; Verifies inspector has active authorization for specified certification type
(define-read-only (check-inspector-authorization (inspector-principal principal) (certification-type uint))
    (match (map-get? authorized-inspectors { inspector-principal: inspector-principal, certification-type: certification-type })
        authorization-record (get authorization-active authorization-record)
        false
    )
)

;; Retrieves all valid certifications currently held by product
(define-read-only (get-all-product-certifications (product-identifier (string-ascii 64)))
    (let ((organic-cert (get-active-certification product-identifier certification-organic))
          (halal-cert (get-active-certification product-identifier certification-halal))
          (kosher-cert (get-active-certification product-identifier certification-kosher))
          (non-gmo-cert (get-active-certification product-identifier certification-non-gmo))
          (fair-trade-cert (get-active-certification product-identifier certification-fair-trade))
          (gluten-free-cert (get-active-certification product-identifier certification-gluten-free))
          (vegan-cert (get-active-certification product-identifier certification-vegan)))
        {
            organic: organic-cert,
            halal: halal-cert,
            kosher: kosher-cert,
            non-gmo: non-gmo-cert,
            fair-trade: fair-trade-cert,
            gluten-free: gluten-free-cert,
            vegan: vegan-cert
        }
    )
)

;; Retrieves specific supply chain event details by sequence number
(define-read-only (get-supply-chain-event-details (product-identifier (string-ascii 64)) (event-sequence-number uint))
    (map-get? supply-chain-events { product-identifier: product-identifier, event-sequence-number: event-sequence-number })
)

;; Retrieves specific audit trail entry by sequence number
(define-read-only (get-audit-trail-entry (product-identifier (string-ascii 64)) (audit-entry-number uint))
    (map-get? certification-audit-trail { product-identifier: product-identifier, audit-entry-number: audit-entry-number })
)

;; Validates certification type identifier is within supported range
(define-read-only (validate-certification-type (certification-type uint))
    (and (>= certification-type u1) (<= certification-type u7))
)

;; Checks whether product exists in registry
(define-read-only (check-product-exists (product-identifier (string-ascii 64)))
    (is-some (map-get? food-products { product-identifier: product-identifier }))
)

;; Registers new food product with complete manufacturing details
(define-public (register-food-product 
    (product-identifier (string-ascii 64))
    (product-name (string-utf8 256))
    (product-category (string-ascii 32))
    (origin-location (string-utf8 128))
    (manufacturing-date uint)
    (batch-identifier (string-ascii 32)))
    (begin
        (asserts! (validate-ascii-string-length product-identifier u1 u64) ERR-INVALID-INPUT)
        (asserts! (validate-utf8-256-string product-name u1) ERR-INVALID-INPUT)
        (asserts! (validate-ascii-32-string product-category u1) ERR-INVALID-INPUT)
        (asserts! (validate-utf8-128-string origin-location u1) ERR-INVALID-INPUT)
        (asserts! (> manufacturing-date u0) ERR-INVALID-INPUT)
        (asserts! (validate-batch-number-format batch-identifier) ERR-INVALID-INPUT)
        (asserts! (var-get contract-operational-status) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none (map-get? food-products { product-identifier: product-identifier })) ERR-PRODUCT-ALREADY-EXISTS)
        
        (let ((sanitized-batch (sanitize-batch-identifier batch-identifier)))
            (map-set food-products
                { product-identifier: product-identifier }
                {
                    manufacturing-principal: tx-sender,
                    product-name: product-name,
                    product-category: product-category,
                    origin-location: origin-location,
                    manufacturing-date: manufacturing-date,
                    batch-identifier: sanitized-batch,
                    active-status: true,
                    registration-block-height: block-height
                }
            )
            
            (let ((current-event-sequence (var-get event-sequence-counter)))
                (map-set supply-chain-events
                    { product-identifier: product-identifier, event-sequence-number: current-event-sequence }
                    {
                        event-category: "PRODUCTION",
                        event-location: origin-location,
                        event-block-height: block-height,
                        handling-principal: tx-sender,
                        event-description: u"Product registered and manufactured",
                        temperature-reading: none,
                        humidity-percentage: none
                    }
                )
                (var-set event-sequence-counter (+ current-event-sequence u1))
            )
            
            (ok product-identifier)
        )
    )
)

;; Grants inspector authorization for specific certification type
(define-public (grant-inspector-authorization 
    (inspector-principal principal)
    (certification-type uint)
    (inspector-name (string-utf8 128)))
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-certification-type certification-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (validate-utf8-128-string inspector-name u1) ERR-INVALID-INPUT)
        (asserts! (not (is-eq inspector-principal 'SP000000000000000000002Q6VF78)) ERR-INVALID-INPUT)
        
        (map-set authorized-inspectors
            { inspector-principal: inspector-principal, certification-type: certification-type }
            {
                authorizing-principal: tx-sender,
                authorization-block-height: block-height,
                authorization-active: true,
                inspector-name: inspector-name
            }
        )
        
        (ok true)
    )
)

;; Revokes inspector authorization for specified certification type
(define-public (revoke-inspector-authorization (inspector-principal principal) (certification-type uint))
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-certification-type certification-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (not (is-eq inspector-principal 'SP000000000000000000002Q6VF78)) ERR-INVALID-INPUT)
        
        (match (map-get? authorized-inspectors { inspector-principal: inspector-principal, certification-type: certification-type })
            authorization-record (begin
                (map-set authorized-inspectors
                    { inspector-principal: inspector-principal, certification-type: certification-type }
                    (merge authorization-record { authorization-active: false })
                )
                (ok true)
            )
            ERR-INSPECTOR-NOT-AUTHORIZED
        )
    )
)

;; Issues new food safety certification with expiration and documentation
(define-public (issue-product-certification
    (product-identifier (string-ascii 64))
    (certification-type uint)
    (expiration-block-height uint)
    (certification-document-hash (buff 32))
    (certification-notes (string-utf8 512)))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        (asserts! (validate-certification-type certification-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (> expiration-block-height block-height) ERR-INVALID-INPUT)
        (asserts! (validate-document-hash-integrity certification-document-hash) ERR-INVALID-INPUT)
        (asserts! (validate-utf8-512-string certification-notes u1) ERR-INVALID-INPUT)
        (asserts! (check-inspector-authorization tx-sender certification-type) ERR-INSPECTOR-NOT-AUTHORIZED)
        (asserts! (is-none (get-active-certification product-identifier certification-type)) ERR-CERTIFICATE-ALREADY-ISSUED)
        
        (map-set issued-certifications
            { product-identifier: product-identifier, certification-type: certification-type }
            {
                certifying-inspector: tx-sender,
                issuance-block-height: block-height,
                expiration-block-height: expiration-block-height,
                certification-document-hash: certification-document-hash,
                validity-status: true,
                certification-notes: certification-notes
            }
        )
        
        (let ((current-audit-sequence (var-get audit-sequence-counter)))
            (map-set certification-audit-trail
                { product-identifier: product-identifier, audit-entry-number: current-audit-sequence }
                {
                    certification-type: certification-type,
                    audit-action: "ISSUED",
                    action-block-height: block-height,
                    action-performer: tx-sender,
                    action-justification: certification-notes
                }
            )
            (var-set audit-sequence-counter (+ current-audit-sequence u1))
        )
        
        (ok true)
    )
)

;; Renews existing certification with updated expiration and documentation
(define-public (renew-product-certification
    (product-identifier (string-ascii 64))
    (certification-type uint)
    (new-expiration-block-height uint)
    (new-certification-document-hash (buff 32))
    (certification-notes (string-utf8 512)))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        (asserts! (validate-certification-type certification-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (> new-expiration-block-height block-height) ERR-INVALID-INPUT)
        (asserts! (validate-document-hash-integrity new-certification-document-hash) ERR-INVALID-INPUT)
        (asserts! (validate-utf8-512-string certification-notes u1) ERR-INVALID-INPUT)
        (asserts! (check-inspector-authorization tx-sender certification-type) ERR-INSPECTOR-NOT-AUTHORIZED)
        
        (match (map-get? issued-certifications { product-identifier: product-identifier, certification-type: certification-type })
            certificate-record (begin
                (map-set issued-certifications
                    { product-identifier: product-identifier, certification-type: certification-type }
                    (merge certificate-record
                        {
                            certifying-inspector: tx-sender,
                            issuance-block-height: block-height,
                            expiration-block-height: new-expiration-block-height,
                            certification-document-hash: new-certification-document-hash,
                            validity-status: true,
                            certification-notes: certification-notes
                        }
                    )
                )
                
                (let ((current-audit-sequence (var-get audit-sequence-counter)))
                    (map-set certification-audit-trail
                        { product-identifier: product-identifier, audit-entry-number: current-audit-sequence }
                        {
                            certification-type: certification-type,
                            audit-action: "RENEWED",
                            action-block-height: block-height,
                            action-performer: tx-sender,
                            action-justification: certification-notes
                        }
                    )
                    (var-set audit-sequence-counter (+ current-audit-sequence u1))
                )
                
                (ok true)
            )
            ERR-CERTIFICATE-NOT-FOUND
        )
    )
)

;; Revokes product certification due to violations or non-compliance
(define-public (revoke-product-certification
    (product-identifier (string-ascii 64))
    (certification-type uint)
    (revocation-justification (string-utf8 256)))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        (asserts! (validate-certification-type certification-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (validate-utf8-256-string revocation-justification u1) ERR-INVALID-INPUT)
        (asserts! (check-inspector-authorization tx-sender certification-type) ERR-INSPECTOR-NOT-AUTHORIZED)
        
        (match (map-get? issued-certifications { product-identifier: product-identifier, certification-type: certification-type })
            certificate-record (begin
                (map-set issued-certifications
                    { product-identifier: product-identifier, certification-type: certification-type }
                    (merge certificate-record { validity-status: false })
                )
                
                (let ((current-audit-sequence (var-get audit-sequence-counter)))
                    (map-set certification-audit-trail
                        { product-identifier: product-identifier, audit-entry-number: current-audit-sequence }
                        {
                            certification-type: certification-type,
                            audit-action: "REVOKED",
                            action-block-height: block-height,
                            action-performer: tx-sender,
                            action-justification: revocation-justification
                        }
                    )
                    (var-set audit-sequence-counter (+ current-audit-sequence u1))
                )
                
                (ok true)
            )
            ERR-CERTIFICATE-NOT-FOUND
        )
    )
)

;; Records supply chain event with location and environmental monitoring data
(define-public (record-supply-chain-event
    (product-identifier (string-ascii 64))
    (event-category (string-ascii 32))
    (event-location (string-utf8 128))
    (event-description (string-utf8 256))
    (temperature-reading (optional int))
    (humidity-percentage (optional uint)))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        (asserts! (validate-ascii-32-string event-category u1) ERR-INVALID-INPUT)
        (asserts! (validate-utf8-128-string event-location u1) ERR-INVALID-INPUT)
        (asserts! (validate-utf8-256-string event-description u0) ERR-INVALID-INPUT)
        (asserts! (validate-temperature-range temperature-reading) ERR-INVALID-INPUT)
        (asserts! (validate-humidity-range humidity-percentage) ERR-INVALID-INPUT)
        
        (let ((product-record (unwrap! (get-product-details product-identifier) ERR-PRODUCT-NOT-FOUND)))
            (asserts! (or 
                (is-eq tx-sender (get manufacturing-principal product-record))
                (or (check-inspector-authorization tx-sender certification-organic)
                    (or (check-inspector-authorization tx-sender certification-halal)
                        (or (check-inspector-authorization tx-sender certification-kosher)
                            (or (check-inspector-authorization tx-sender certification-non-gmo)
                                (or (check-inspector-authorization tx-sender certification-fair-trade)
                                    (or (check-inspector-authorization tx-sender certification-gluten-free)
                                        (check-inspector-authorization tx-sender certification-vegan))))))))
                ERR-UNAUTHORIZED-ACCESS)
        )
        
        (let ((current-event-sequence (var-get event-sequence-counter))
              (safe-description (if (> (len event-description) u0) event-description u"Event recorded"))
              (validated-temperature (if (validate-temperature-range temperature-reading) temperature-reading none))
              (validated-humidity (if (validate-humidity-range humidity-percentage) humidity-percentage none)))
            (map-set supply-chain-events
                { product-identifier: product-identifier, event-sequence-number: current-event-sequence }
                {
                    event-category: event-category,
                    event-location: event-location,
                    event-block-height: block-height,
                    handling-principal: tx-sender,
                    event-description: safe-description,
                    temperature-reading: validated-temperature,
                    humidity-percentage: validated-humidity
                }
            )
            (var-set event-sequence-counter (+ current-event-sequence u1))
            (ok current-event-sequence)
        )
    )
)

;; Updates product active status flag
(define-public (modify-product-active-status (product-identifier (string-ascii 64)) (new-active-status bool))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        
        (let ((product-record (unwrap! (get-product-details product-identifier) ERR-PRODUCT-NOT-FOUND)))
            (asserts! (is-eq tx-sender (get manufacturing-principal product-record)) ERR-UNAUTHORIZED-ACCESS)
            
            (map-set food-products
                { product-identifier: product-identifier }
                (merge product-record { active-status: new-active-status })
            )
            
            (ok true)
        )
    )
)

;; Performs batch verification of organic certifications for multiple products
(define-public (batch-verify-organic-certifications 
    (product-identifiers (list 10 (string-ascii 64))))
    (ok (map verify-organic-certification product-identifiers))
)

;; Performs batch verification of halal certifications for multiple products
(define-public (batch-verify-halal-certifications 
    (product-identifiers (list 10 (string-ascii 64))))
    (ok (map verify-halal-certification product-identifiers))
)

;; Performs batch verification of kosher certifications for multiple products
(define-public (batch-verify-kosher-certifications 
    (product-identifiers (list 10 (string-ascii 64))))
    (ok (map verify-kosher-certification product-identifiers))
)

;; Helper function verifying organic certification status
(define-private (verify-organic-certification (product-identifier (string-ascii 64)))
    {
        product-id: product-identifier,
        is-certified: (is-some (get-active-certification product-identifier certification-organic))
    }
)

;; Helper function verifying halal certification status
(define-private (verify-halal-certification (product-identifier (string-ascii 64)))
    {
        product-id: product-identifier,
        is-certified: (is-some (get-active-certification product-identifier certification-halal))
    }
)

;; Helper function verifying kosher certification status
(define-private (verify-kosher-certification (product-identifier (string-ascii 64)))
    {
        product-id: product-identifier,
        is-certified: (is-some (get-active-certification product-identifier certification-kosher))
    }
)

;; Generic single certification verification helper
(define-private (verify-single-certification-status (product-identifier (string-ascii 64)) (certification-type uint))
    {
        product-id: product-identifier,
        is-certified: (is-some (get-active-certification product-identifier certification-type))
    }
)

;; Transfers product ownership to different manufacturing principal
(define-public (transfer-product-ownership 
    (product-identifier (string-ascii 64))
    (new-manufacturing-principal principal))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        (asserts! (not (is-eq new-manufacturing-principal 'SP000000000000000000002Q6VF78)) ERR-INVALID-INPUT)
        
        (let ((product-record (unwrap! (get-product-details product-identifier) ERR-PRODUCT-NOT-FOUND)))
            (asserts! (is-eq tx-sender (get manufacturing-principal product-record)) ERR-UNAUTHORIZED-ACCESS)
            
            (map-set food-products
                { product-identifier: product-identifier }
                (merge product-record { manufacturing-principal: new-manufacturing-principal })
            )
            
            (let ((current-event-sequence (var-get event-sequence-counter)))
                (map-set supply-chain-events
                    { product-identifier: product-identifier, event-sequence-number: current-event-sequence }
                    {
                        event-category: "OWNERSHIP-TRANSFER",
                        event-location: u"Transfer Location",
                        event-block-height: block-height,
                        handling-principal: tx-sender,
                        event-description: u"Ownership transferred",
                        temperature-reading: none,
                        humidity-percentage: none
                    }
                )
                (var-set event-sequence-counter (+ current-event-sequence u1))
            )
            
            (ok true)
        )
    )
)

;; Emergency suspension of all contract operations
(define-public (emergency-suspend-operations)
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (var-set contract-operational-status false)
        (ok true)
    )
)

;; Resumes normal contract operations after emergency suspension
(define-public (resume-normal-operations)
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (var-set contract-operational-status true)
        (ok true)
    )
)

;; Emergency revocation of certificate by contract administrator
(define-public (emergency-revoke-certification
    (product-identifier (string-ascii 64))
    (certification-type uint)
    (revocation-justification (string-utf8 256)))
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        (asserts! (validate-certification-type certification-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (validate-utf8-256-string revocation-justification u1) ERR-INVALID-INPUT)
        
        (match (map-get? issued-certifications { product-identifier: product-identifier, certification-type: certification-type })
            certificate-record (begin
                (map-set issued-certifications
                    { product-identifier: product-identifier, certification-type: certification-type }
                    (merge certificate-record { validity-status: false })
                )
                
                (let ((current-audit-sequence (var-get audit-sequence-counter)))
                    (map-set certification-audit-trail
                        { product-identifier: product-identifier, audit-entry-number: current-audit-sequence }
                        {
                            certification-type: certification-type,
                            audit-action: "EMERGENCY-REVOKED",
                            action-block-height: block-height,
                            action-performer: tx-sender,
                            action-justification: revocation-justification
                        }
                    )
                    (var-set audit-sequence-counter (+ current-audit-sequence u1))
                )
                
                (ok true)
            )
            ERR-CERTIFICATE-NOT-FOUND
        )
    )
)

;; Retrieves products by manufacturing principal (requires external indexing)
(define-read-only (get-products-by-manufacturer (manufacturing-principal principal))
    (ok "Requires external indexing for optimal performance")
)

;; Verifies certificate document hash matches stored hash
(define-public (verify-certification-document-hash 
    (product-identifier (string-ascii 64))
    (certification-type uint)
    (provided-hash (buff 32)))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        (asserts! (validate-certification-type certification-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (validate-document-hash-integrity provided-hash) ERR-INVALID-INPUT)
        
        (match (get-active-certification product-identifier certification-type)
            certificate-record (ok (is-eq (get certification-document-hash certificate-record) provided-hash))
            ERR-CERTIFICATE-NOT-FOUND
        )
    )
)

;; Checks whether certification has expired based on block height
(define-read-only (check-certification-expiration (product-identifier (string-ascii 64)) (certification-type uint))
    (match (map-get? issued-certifications { product-identifier: product-identifier, certification-type: certification-type })
        certificate-record (< (get expiration-block-height certificate-record) block-height)
        true
    )
)

;; Returns current contract operational statistics and state
(define-read-only (get-contract-statistics)
    {
        is-active: (var-get contract-operational-status),
        next-event-id: (var-get event-sequence-counter),
        next-history-id: (var-get audit-sequence-counter),
        current-block: block-height
    }
)

;; Validates product data integrity and returns status information
(define-read-only (validate-product-data-integrity (product-identifier (string-ascii 64)))
    (match (get-product-details product-identifier)
        product-record (ok {
            exists: true,
            is-active: (get active-status product-record),
            producer: (get manufacturing-principal product-record),
            registered-at: (get registration-block-height product-record)
        })
        (ok {
            exists: false,
            is-active: false,
            producer: contract-administrator,
            registered-at: u0
        })
    )
)

;; Verifies all certification types for specified product
(define-public (verify-all-product-certifications (product-identifier (string-ascii 64)))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        
        (let ((organic-valid (is-some (get-active-certification product-identifier certification-organic)))
              (halal-valid (is-some (get-active-certification product-identifier certification-halal)))
              (kosher-valid (is-some (get-active-certification product-identifier certification-kosher)))
              (non-gmo-valid (is-some (get-active-certification product-identifier certification-non-gmo)))
              (fair-trade-valid (is-some (get-active-certification product-identifier certification-fair-trade)))
              (gluten-free-valid (is-some (get-active-certification product-identifier certification-gluten-free)))
              (vegan-valid (is-some (get-active-certification product-identifier certification-vegan))))
            (ok {
                product-id: product-identifier,
                organic: organic-valid,
                halal: halal-valid,
                kosher: kosher-valid,
                non-gmo: non-gmo-valid,
                fair-trade: fair-trade-valid,
                gluten-free: gluten-free-valid,
                vegan: vegan-valid,
                all-valid: (and organic-valid (and halal-valid (and kosher-valid (and non-gmo-valid (and fair-trade-valid (and gluten-free-valid vegan-valid))))))
            })
        )
    )
)

;; Verifies both organic and non-GMO certifications simultaneously
(define-public (verify-organic-and-non-gmo-certifications (product-identifier (string-ascii 64)))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        
        (let ((organic-valid (is-some (get-active-certification product-identifier certification-organic)))
              (non-gmo-valid (is-some (get-active-certification product-identifier certification-non-gmo))))
            (ok {
                product-id: product-identifier,
                has-organic: organic-valid,
                has-non-gmo: non-gmo-valid,
                both-valid: (and organic-valid non-gmo-valid)
            })
        )
    )
)

;; Verifies religious dietary certifications (halal and kosher)
(define-public (verify-religious-dietary-certifications (product-identifier (string-ascii 64)))
    (begin
        (asserts! (check-product-exists product-identifier) ERR-PRODUCT-NOT-FOUND)
        
        (let ((halal-valid (is-some (get-active-certification product-identifier certification-halal)))
              (kosher-valid (is-some (get-active-certification product-identifier certification-kosher))))
            (ok {
                product-id: product-identifier,
                has-halal: halal-valid,
                has-kosher: kosher-valid,
                has-religious-cert: (or halal-valid kosher-valid)
            })
        )
    )
)

;; Helper function for fold operation on certification verification
(define-private (verify-certification-fold (certification-type uint) (accumulator (list 7 bool)))
    (unwrap-panic (as-max-len? 
        (append accumulator (is-some (get-active-certification "TEMP-ID" certification-type))) 
        u7))
)

;; Combines boolean results for verification operations
(define-private (combine-boolean-results (current-value bool) (accumulator bool))
    (and current-value accumulator)
)

;; Single certification verification for analysis purposes
(define-private (verify-single-for-analysis (product-identifier (string-ascii 64)) (certification-type uint))
    (is-some (get-active-certification product-identifier certification-type))
)

;; Initializes contract with default administrator inspector authorization
(define-public (initialize-contract-with-admin)
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set authorized-inspectors
            { inspector-principal: contract-administrator, certification-type: certification-organic }
            {
                authorizing-principal: contract-administrator,
                authorization-block-height: block-height,
                authorization-active: true,
                inspector-name: u"Contract Administrator - Default Inspector"
            }
        )
        
        (ok true)
    )
)