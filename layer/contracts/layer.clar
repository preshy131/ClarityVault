;; ClarityVault - Automated Yield Aggregator for Stacks
;; A smart contract that automatically optimizes yield across multiple DeFi protocols

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-balance (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-vault-paused (err u103))
(define-constant err-strategy-not-found (err u104))
(define-constant err-withdraw-failed (err u105))

;; Data Variables
(define-data-var vault-paused bool false)
(define-data-var total-value-locked uint u0)
(define-data-var management-fee uint u200) ;; 2% in basis points (200/10000)
(define-data-var performance-fee uint u1000) ;; 10% in basis points

;; Data Maps
(define-map user-deposits principal uint)
(define-map user-shares principal uint)
(define-map strategies 
  { strategy-id: uint }
  {
    name: (string-ascii 50),
    allocation: uint, ;; percentage in basis points
    total-deposited: uint,
    active: bool
  }
)

(define-data-var strategy-counter uint u0)
(define-data-var total-shares uint u0)

;; Read-only functions
(define-read-only (get-user-balance (user principal))
  (default-to u0 (map-get? user-deposits user))
)

(define-read-only (get-user-shares (user principal))
  (default-to u0 (map-get? user-shares user))
)

(define-read-only (get-total-value-locked)
  (var-get total-value-locked)
)

(define-read-only (get-vault-status)
  (var-get vault-paused)
)

(define-read-only (get-strategy (strategy-id uint))
  (map-get? strategies { strategy-id: strategy-id })
)

(define-read-only (calculate-shares (amount uint))
  (let (
    (total-supply (var-get total-shares))
    (tvl (var-get total-value-locked))
  )
    (if (is-eq total-supply u0)
      amount ;; First deposit: 1:1 ratio
      (/ (* amount total-supply) tvl)
    )
  )
)

(define-read-only (calculate-withdrawal-amount (shares uint))
  (let (
    (total-supply (var-get total-shares))
    (tvl (var-get total-value-locked))
  )
    (if (is-eq total-supply u0)
      u0
      (/ (* shares tvl) total-supply)
    )
  )
)

;; Public functions
(define-public (deposit (amount uint))
  (let (
    (user tx-sender)
    (current-balance (get-user-balance user))
    (shares-to-mint (calculate-shares amount))
    (current-shares (get-user-shares user))
  )
    (asserts! (not (var-get vault-paused)) err-vault-paused)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from user to contract
    (try! (stx-transfer? amount user (as-contract tx-sender)))
    
    ;; Update user deposits and shares
    (map-set user-deposits user (+ current-balance amount))
    (map-set user-shares user (+ current-shares shares-to-mint))
    
    ;; Update total values
    (var-set total-value-locked (+ (var-get total-value-locked) amount))
    (var-set total-shares (+ (var-get total-shares) shares-to-mint))
    
    (ok { deposited: amount, shares: shares-to-mint })
  )
)

(define-public (withdraw (shares uint))
  (let (
    (user tx-sender)
    (user-total-shares (get-user-shares user))
    (withdrawal-amount (calculate-withdrawal-amount shares))
    (current-balance (get-user-balance user))
  )
    (asserts! (>= user-total-shares shares) err-insufficient-balance)
    (asserts! (> shares u0) err-invalid-amount)
    (asserts! (> withdrawal-amount u0) err-withdraw-failed)
    
    ;; Update user shares and deposits
    (map-set user-shares user (- user-total-shares shares))
    (map-set user-deposits user (- current-balance withdrawal-amount))
    
    ;; Update total values
    (var-set total-shares (- (var-get total-shares) shares))
    (var-set total-value-locked (- (var-get total-value-locked) withdrawal-amount))
    
    ;; Transfer STX back to user
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender user)))
    
    (ok { withdrawn: withdrawal-amount, shares-burned: shares })
  )
)

(define-public (add-strategy (name (string-ascii 50)) (allocation uint))
  (let (
    (new-id (+ (var-get strategy-counter) u1))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= allocation u10000) err-invalid-amount) ;; Max 100%
    
    (map-set strategies 
      { strategy-id: new-id }
      {
        name: name,
        allocation: allocation,
        total-deposited: u0,
        active: true
      }
    )
    
    (var-set strategy-counter new-id)
    (ok new-id)
  )
)

(define-public (update-strategy-allocation (strategy-id uint) (new-allocation uint))
  (let (
    (strategy (unwrap! (get-strategy strategy-id) err-strategy-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-allocation u10000) err-invalid-amount)
    
    (map-set strategies
      { strategy-id: strategy-id }
      (merge strategy { allocation: new-allocation })
    )
    (ok true)
  )
)

(define-public (toggle-vault-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set vault-paused (not (var-get vault-paused)))
    (ok (var-get vault-paused))
  )
)

(define-public (update-management-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set management-fee new-fee)
    (ok true)
  )
)

(define-public (update-performance-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u3000) err-invalid-amount) ;; Max 30%
    (var-set performance-fee new-fee)
    (ok true)
  )
)

;; Emergency withdrawal by owner (only in case of critical issues)
(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (var-get vault-paused) err-vault-paused)
    (as-contract (stx-transfer? amount tx-sender recipient))
  )
)