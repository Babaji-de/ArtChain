;; ArtChain Smart Contract 
;; Enables transparent tracking of digital artwork lifecycle and authentication

(define-trait artchain-trait
  (
    (create-artwork (uint uint) (response bool uint))
    (update-artwork-status (uint uint) (response bool uint))
    (get-artwork-history (uint) (response (list 10 {status: uint, timestamp: uint}) uint))
    (add-authentication (uint uint principal) (response bool uint))
    (verify-artwork-authenticity (uint uint) (response bool uint))
  )
)

;; Define artwork status constants
(define-constant STATUS_CREATED u1)
(define-constant STATUS_AUTHENTICATED u2)
(define-constant STATUS_EXHIBITED u3)
(define-constant STATUS_SOLD u4)

;; Define authentication type constants
(define-constant AUTH_MUSEUM u1)
(define-constant AUTH_GALLERY u2)
(define-constant AUTH_AUCTION_HOUSE u3)
(define-constant AUTH_ART_CRITIC u4)

;; Error constants
(define-constant ERR_UNAUTHORIZED (err u1))
(define-constant ERR_INVALID_ARTWORK (err u2))
(define-constant ERR_STATUS_UPDATE_FAILED (err u3))
(define-constant ERR_INVALID_STATUS (err u4))
(define-constant ERR_INVALID_AUTHENTICATION (err u5))
(define-constant ERR_AUTHENTICATION_EXISTS (err u6))

;; Contract administrator
(define-data-var contract-administrator principal tx-sender)

;; Current sequence counter
(define-data-var sequence-counter uint u0)

;; Digital artwork tracking map
(define-map artwork-registry 
  {artwork-id: uint} 
  {
    artist: principal,
    current-status: uint,
    history: (list 10 {status: uint, timestamp: uint})
  }
)

;; Authentication tracking map
(define-map artwork-authentications
  {artwork-id: uint, auth-type: uint}
  {
    authenticator: principal,
    timestamp: uint,
    authenticated: bool
  }
)

;; Approved authentication institutions
(define-map authentication-institutions
  {authenticator: principal, auth-type: uint}
  {approved: bool}
)

;; Get current sequence timestamp and increment counter
(define-private (get-current-sequence-time)
  (begin
    (var-set sequence-counter (+ (var-get sequence-counter) u1))
    (var-get sequence-counter)
  )
)

;; Only contract administrator can perform certain actions
(define-read-only (is-contract-administrator (sender principal))
  (is-eq sender (var-get contract-administrator))
)

;; Validate status
(define-private (is-valid-status (status uint))
  (or 
    (is-eq status STATUS_CREATED)
    (is-eq status STATUS_AUTHENTICATED)
    (is-eq status STATUS_EXHIBITED)
    (is-eq status STATUS_SOLD)
  )
)

;; Validate authentication type
(define-private (is-valid-auth-type (auth-type uint))
  (or
    (is-eq auth-type AUTH_MUSEUM)
    (is-eq auth-type AUTH_GALLERY)
    (is-eq auth-type AUTH_AUCTION_HOUSE)
    (is-eq auth-type AUTH_ART_CRITIC)
  )
)

;; Validate artwork ID
(define-private (is-valid-artwork-id (artwork-id uint))
  (and (> artwork-id u0) (<= artwork-id u1000000))
)

;; Check if sender is approved authentication institution
(define-private (is-authentication-institution (authenticator principal) (auth-type uint))
  (default-to 
    false
    (get approved (map-get? authentication-institutions {authenticator: authenticator, auth-type: auth-type}))
  )
)

;; Create a new digital artwork entry
(define-public (create-artwork (artwork-id uint) (initial-status uint))
  (begin
    (asserts! (is-valid-artwork-id artwork-id) ERR_INVALID_ARTWORK)
    (asserts! (is-valid-status initial-status) ERR_INVALID_STATUS)
    (asserts! (or (is-contract-administrator tx-sender) (is-eq initial-status STATUS_CREATED)) ERR_UNAUTHORIZED)
    
    (map-set artwork-registry 
      {artwork-id: artwork-id}
      {
        artist: tx-sender,
        current-status: initial-status,
        history: (list {status: initial-status, timestamp: (get-current-sequence-time)})
      }
    )
    (ok true)
  )
)

;; Update artwork status
(define-public (update-artwork-status (artwork-id uint) (new-status uint))
  (let 
    (
      (artwork (unwrap! (map-get? artwork-registry {artwork-id: artwork-id}) ERR_INVALID_ARTWORK))
    )
    (asserts! (is-valid-artwork-id artwork-id) ERR_INVALID_ARTWORK)
    (asserts! (is-valid-status new-status) ERR_INVALID_STATUS)
    (asserts! 
      (or 
        (is-contract-administrator tx-sender)
        (is-eq (get artist artwork) tx-sender)
      ) 
      ERR_UNAUTHORIZED
    )
    
    (map-set artwork-registry 
      {artwork-id: artwork-id}
      (merge artwork 
        {
          current-status: new-status,
          history: (unwrap-panic 
            (as-max-len? 
              (append (get history artwork) {status: new-status, timestamp: (get-current-sequence-time)}) 
              u10
            )
          )
        }
      )
    )
    (ok true)
  )
)

;; Validate authenticator principal
(define-private (is-valid-authenticator (authenticator principal))
  (and 
    (not (is-eq authenticator (var-get contract-administrator)))
    (not (is-eq authenticator tx-sender))
    (not (is-eq authenticator 'SP000000000000000000002Q6VF78))
  )
)

;; Add authentication institution with additional validation
(define-public (add-authentication-institution (authenticator principal) (auth-type uint))
  (begin
    (asserts! (is-contract-administrator tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-valid-auth-type auth-type) ERR_INVALID_AUTHENTICATION)
    (asserts! (is-valid-authenticator authenticator) ERR_UNAUTHORIZED)
    
    (map-set authentication-institutions
      {authenticator: authenticator, auth-type: auth-type}
      {approved: true}
    )
    (ok true)
  )
)

;; Add authentication to artwork
(define-public (add-authentication (artwork-id uint) (auth-type uint))
  (begin
    (asserts! (is-valid-artwork-id artwork-id) ERR_INVALID_ARTWORK)
    (asserts! (is-valid-auth-type auth-type) ERR_INVALID_AUTHENTICATION)
    (asserts! (is-authentication-institution tx-sender auth-type) ERR_UNAUTHORIZED)
    
    (asserts! 
      (is-none 
        (map-get? artwork-authentications {artwork-id: artwork-id, auth-type: auth-type})
      )
      ERR_AUTHENTICATION_EXISTS
    )
    
    (let
      ((validated-artwork-id artwork-id)
       (validated-auth-type auth-type))
      (map-set artwork-authentications
        {artwork-id: validated-artwork-id, auth-type: validated-auth-type}
        {
          authenticator: tx-sender,
          timestamp: (get-current-sequence-time),
          authenticated: true
        }
      )
      (ok true)
    )
  )
)

;; Verify artwork authenticity
(define-read-only (verify-artwork-authenticity (artwork-id uint) (auth-type uint))
  (let
    (
      (authentication (unwrap! 
        (map-get? artwork-authentications {artwork-id: artwork-id, auth-type: auth-type})
        ERR_INVALID_AUTHENTICATION
      ))
    )
    (ok (get authenticated authentication))
  )
)

;; Revoke authentication
(define-public (revoke-authentication (artwork-id uint) (auth-type uint))
  (begin
    (asserts! (is-valid-artwork-id artwork-id) ERR_INVALID_ARTWORK)
    (asserts! (is-valid-auth-type auth-type) ERR_INVALID_AUTHENTICATION)
    
    (let
      (
        (authentication (unwrap! 
          (map-get? artwork-authentications {artwork-id: artwork-id, auth-type: auth-type})
          ERR_INVALID_AUTHENTICATION
        ))
        (validated-artwork-id artwork-id)
        (validated-auth-type auth-type)
      )
      (asserts! 
        (or
          (is-contract-administrator tx-sender)
          (is-eq (get authenticator authentication) tx-sender)
        )
        ERR_UNAUTHORIZED
      )
      
      (map-set artwork-authentications
        {artwork-id: validated-artwork-id, auth-type: validated-auth-type}
        (merge authentication {authenticated: false})
      )
      (ok true)
    )
  )
)

;; Get artwork history
(define-read-only (get-artwork-history (artwork-id uint))
  (let 
    (
      (artwork (unwrap! (map-get? artwork-registry {artwork-id: artwork-id}) ERR_INVALID_ARTWORK))
    )
    (ok (get history artwork))
  )
)

;; Get current artwork status
(define-read-only (get-artwork-status (artwork-id uint))
  (let 
    (
      (artwork (unwrap! (map-get? artwork-registry {artwork-id: artwork-id}) ERR_INVALID_ARTWORK))
    )
    (ok (get current-status artwork))
  )
)

;; Get authentication details
(define-read-only (get-authentication-details (artwork-id uint) (auth-type uint))
  (ok (map-get? artwork-authentications {artwork-id: artwork-id, auth-type: auth-type}))
)
