;; Decentralized Digital License Management Platform Smart Contract
;; 
;; A robust blockchain-based platform for issuing, managing, and transferring
;; time-sensitive digital licenses with comprehensive access controls, ownership
;; verification, and administrative governance for enterprise license management

;; Core contract state management
(define-data-var contract-owner principal tx-sender)
(define-data-var total-licenses-issued uint u0)
(define-data-var platform-maintenance-active bool false)
(define-data-var temporary-license-filter uint u0)

;; Primary license data registry
(define-map license-information-store
  uint
  {
    current-owner: principal,
    creation-block-height: uint,
    validity-end-block: uint,
    transferable-status: bool,
    active-status: bool,
    license-metadata-uri: (string-ascii 256)
  }
)

;; License ownership tracking per user
(define-map user-owned-licenses 
  principal 
  (list 20 uint)
)

;; Comprehensive error handling constants
(define-constant ERR-UNAUTHORIZED-ACCESS u100)
(define-constant ERR-LICENSE-NOT-FOUND u101)
(define-constant ERR-LICENSE-EXPIRED u102)
(define-constant ERR-TRANSFER-NOT-PERMITTED u103)
(define-constant ERR-PLATFORM-UNDER-MAINTENANCE u104)
(define-constant ERR-SELF-TRANSFER-ATTEMPT u105)
(define-constant ERR-INVALID-DURATION-SPECIFIED u106)
(define-constant ERR-LICENSE-LIMIT-EXCEEDED u107)
(define-constant ERR-DUPLICATE-LICENSE-DETECTED u108)
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS u109)
(define-constant ERR-EMPTY-METADATA-PROVIDED u110)

;; Platform configuration parameters
(define-constant max-licenses-per-user u20)
(define-constant min-license-duration-blocks u1)
(define-constant zero-address 'SP000000000000000000002Q6VF78)

;; License information retrieval functions
(define-read-only (get-license-information (license-id uint))
  (map-get? license-information-store license-id)
)

(define-read-only (get-user-license-portfolio (user-address principal))
  (default-to (list) (map-get? user-owned-licenses user-address))
)

(define-read-only (check-license-validity-status (license-id uint))
  (match (map-get? license-information-store license-id)
    license-record (let ((current-block block-height))
                     (and 
                       (get active-status license-record) 
                       (< current-block (get validity-end-block license-record))
                     ))
    false
  )
)

(define-read-only (get-platform-license-count)
  (var-get total-licenses-issued)
)

(define-read-only (verify-contract-ownership)
  (is-eq tx-sender (var-get contract-owner))
)

(define-read-only (get-maintenance-status)
  (var-get platform-maintenance-active)
)

;; Input validation helper functions
(define-private (validate-principal-address (target-address principal))
  (and 
    (not (is-eq target-address zero-address))
    true
  )
)

(define-private (validate-metadata-string (metadata-content (string-ascii 256)))
  (> (len metadata-content) u0)
)

(define-private (validate-time-duration (duration-blocks uint))
  (>= duration-blocks min-license-duration-blocks)
)

;; Portfolio management helper functions
(define-private (add-license-to-user-portfolio (target-user principal) (license-id uint))
  (begin
    (asserts! (validate-principal-address target-user) (err ERR-INVALID-PRINCIPAL-ADDRESS))
    
    (let (
      (current-user-licenses (default-to (list) (map-get? user-owned-licenses target-user)))
      (license-exists-check (is-some (index-of current-user-licenses license-id)))
    )
      (if license-exists-check
        (err ERR-DUPLICATE-LICENSE-DETECTED)
        (if (>= (len current-user-licenses) (- max-licenses-per-user u1))
          (err ERR-LICENSE-LIMIT-EXCEEDED)
          (begin
            (map-set user-owned-licenses target-user 
              (unwrap! (as-max-len? (concat current-user-licenses (list license-id)) u20) 
                      (err ERR-LICENSE-LIMIT-EXCEEDED)))
            (ok true)
          )
        )
      )
    )
  )
)

(define-private (license-removal-filter (license-id uint))
  (not (is-eq license-id (var-get temporary-license-filter)))
)

(define-private (remove-license-from-user-portfolio (target-user principal) (license-id uint))
  (begin
    (asserts! (validate-principal-address target-user) (err ERR-INVALID-PRINCIPAL-ADDRESS))
    
    (let ((current-user-licenses (default-to (list) (map-get? user-owned-licenses target-user))))
      (var-set temporary-license-filter license-id)
      (map-set user-owned-licenses target-user 
        (filter license-removal-filter current-user-licenses)
      )
    )
    (ok true)
  )
)

;; Core license management operations
(define-public (create-new-digital-license 
                (license-holder principal) 
                (validity-period-blocks uint) 
                (allow-transfer bool)
                (metadata-uri (string-ascii 256)))
  (begin
    (asserts! (not (var-get platform-maintenance-active)) (err ERR-PLATFORM-UNDER-MAINTENANCE))
    (asserts! (verify-contract-ownership) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (validate-time-duration validity-period-blocks) (err ERR-INVALID-DURATION-SPECIFIED))
    (asserts! (validate-principal-address license-holder) (err ERR-INVALID-PRINCIPAL-ADDRESS))
    (asserts! (validate-metadata-string metadata-uri) (err ERR-EMPTY-METADATA-PROVIDED))
    
    (let ((next-license-id (+ (var-get total-licenses-issued) u1))
          (creation-block-height block-height)
          (expiration-block-height (+ block-height validity-period-blocks)))
      
      (var-set total-licenses-issued next-license-id)
      
      (map-set license-information-store next-license-id
        {
          current-owner: license-holder,
          creation-block-height: creation-block-height,
          validity-end-block: expiration-block-height,
          transferable-status: allow-transfer,
          active-status: true,
          license-metadata-uri: metadata-uri
        }
      )
      
      (let ((portfolio-addition-result (add-license-to-user-portfolio license-holder next-license-id)))
        (match portfolio-addition-result
          success-result (ok next-license-id)
          error-result (begin
            (map-delete license-information-store next-license-id)
            (var-set total-licenses-issued (- next-license-id u1))
            (err error-result)
          )
        )
      )
    )
  )
)

(define-public (transfer-license-ownership (license-id uint) (new-owner principal))
  (begin
    (asserts! (validate-principal-address new-owner) (err ERR-INVALID-PRINCIPAL-ADDRESS))
    
    (let ((license-data (map-get? license-information-store license-id)))
      (asserts! (is-some license-data) (err ERR-LICENSE-NOT-FOUND))
      
      (let ((license-details (unwrap-panic license-data)))
        (asserts! (not (var-get platform-maintenance-active)) (err ERR-PLATFORM-UNDER-MAINTENANCE))
        (asserts! (is-eq tx-sender (get current-owner license-details)) (err ERR-UNAUTHORIZED-ACCESS))
        (asserts! (get transferable-status license-details) (err ERR-TRANSFER-NOT-PERMITTED))
        (asserts! (get active-status license-details) (err ERR-LICENSE-NOT-FOUND))
        (asserts! (< block-height (get validity-end-block license-details)) (err ERR-LICENSE-EXPIRED))
        (asserts! (not (is-eq tx-sender new-owner)) (err ERR-SELF-TRANSFER-ATTEMPT))
        
        (let ((new-owner-portfolio-update (add-license-to-user-portfolio new-owner license-id)))
          (asserts! (is-ok new-owner-portfolio-update) (err (unwrap-err-panic new-owner-portfolio-update)))
          
          (unwrap-panic (remove-license-from-user-portfolio tx-sender license-id))
          
          (map-set license-information-store license-id
            (merge license-details { current-owner: new-owner })
          )
          
          (ok true)
        )
      )
    )
  )
)

(define-public (extend-license-expiration (license-id uint) (additional-blocks uint))
  (begin
    (asserts! (validate-time-duration additional-blocks) (err ERR-INVALID-DURATION-SPECIFIED))
    
    (let ((license-data (map-get? license-information-store license-id)))
      (asserts! (is-some license-data) (err ERR-LICENSE-NOT-FOUND))
      
      (let ((license-details (unwrap-panic license-data)))
        (asserts! (not (var-get platform-maintenance-active)) (err ERR-PLATFORM-UNDER-MAINTENANCE))
        (asserts! (or (verify-contract-ownership) 
                     (is-eq tx-sender (get current-owner license-details))) (err ERR-UNAUTHORIZED-ACCESS))
        
        (map-set license-information-store license-id
          (merge license-details 
            { 
              validity-end-block: (+ (get validity-end-block license-details) additional-blocks),
              active-status: true
            }
          )
        )
        
        (ok true)
      )
    )
  )
)

(define-public (deactivate-license (license-id uint))
  (begin
    (let ((license-data (map-get? license-information-store license-id)))
      (asserts! (is-some license-data) (err ERR-LICENSE-NOT-FOUND))
      
      (let ((license-details (unwrap-panic license-data)))
        (asserts! (not (var-get platform-maintenance-active)) (err ERR-PLATFORM-UNDER-MAINTENANCE))
        (asserts! (verify-contract-ownership) (err ERR-UNAUTHORIZED-ACCESS))
        
        (map-set license-information-store license-id
          (merge license-details { active-status: false })
        )
        
        (ok true)
      )
    )
  )
)

;; Platform administration functions
(define-public (update-contract-ownership (new-contract-owner principal))
  (begin
    (asserts! (verify-contract-ownership) (err ERR-UNAUTHORIZED-ACCESS))
    (asserts! (validate-principal-address new-contract-owner) (err ERR-INVALID-PRINCIPAL-ADDRESS))
    (var-set contract-owner new-contract-owner)
    (ok true)
  )
)

(define-public (set-maintenance-mode (enable-maintenance bool))
  (begin
    (asserts! (verify-contract-ownership) (err ERR-UNAUTHORIZED-ACCESS))
    (var-set platform-maintenance-active enable-maintenance)
    (ok true)
  )
)