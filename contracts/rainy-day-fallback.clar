;; rainy-day-fallback.clar
;; Swaps 'not today' with a mock motivation service
;; Provides fallback mechanisms when primary motivation fails

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-fallback-inactive (err u105))
(define-constant err-no-fallbacks-available (err u106))
(define-constant err-already-activated (err u107))

;; Motivation level thresholds
(define-constant min-motivation-level u10)
(define-constant max-motivation-level u100)
(define-constant critical-threshold u25)
(define-constant optimal-threshold u70)

;; Data Variables
(define-data-var total-fallbacks uint u0)
(define-data-var emergency-activations uint u0)
(define-data-var global-motivation-reserve uint u1000)
(define-data-var system-active bool true)

;; Data Maps
;; Track fallback motivation sources
(define-map fallback-registry
  { fallback-id: uint }
  {
    name: (string-ascii 64),
    provider: principal,
    motivation-power: uint,
    reliability-score: uint,
    activation-count: uint,
    is-active: bool,
    created-at: uint
  }
)

;; Track user motivation states
(define-map user-motivation-state
  { user: principal }
  {
    current-level: uint,
    fallback-active: bool,
    active-fallback-id: uint,
    total-boosts: uint,
    last-boost-height: uint,
    motivation-debt: uint
  }
)

;; Track fallback usage history
(define-map fallback-usage-log
  { user: principal, timestamp: uint }
  {
    fallback-id: uint,
    motivation-received: uint,
    reason: (string-ascii 128)
  }
)

;; Map user to their registered fallbacks
(define-map user-fallback-list
  { user: principal, index: uint }
  { fallback-id: uint }
)

;; Read-only functions

(define-read-only (get-fallback-details (fallback-id uint))
  (map-get? fallback-registry { fallback-id: fallback-id })
)

(define-read-only (get-user-motivation (user principal))
  (default-to
    {
      current-level: u50,
      fallback-active: false,
      active-fallback-id: u0,
      total-boosts: u0,
      last-boost-height: u0,
      motivation-debt: u0
    }
    (map-get? user-motivation-state { user: user })
  )
)

(define-read-only (get-total-fallbacks)
  (var-get total-fallbacks)
)

(define-read-only (get-emergency-activations)
  (var-get emergency-activations)
)

(define-read-only (get-motivation-reserve)
  (var-get global-motivation-reserve)
)

(define-read-only (is-system-active)
  (var-get system-active)
)

(define-read-only (calculate-motivation-boost (current-level uint) (boost-power uint))
  (let
    (
      (new-level (+ current-level boost-power))
    )
    (if (> new-level max-motivation-level)
      max-motivation-level
      new-level
    )
  )
)

(define-read-only (needs-fallback (user principal))
  (let
    (
      (user-state (get-user-motivation user))
      (current (get current-level user-state))
    )
    (<= current critical-threshold)
  )
)

;; Public functions

(define-public (register-fallback (name (string-ascii 64)) (motivation-power uint))
  (let
    (
      (new-id (+ (var-get total-fallbacks) u1))
    )
    (asserts! (and (>= motivation-power min-motivation-level) 
                   (<= motivation-power max-motivation-level)) 
              err-invalid-input)
    (asserts! (var-get system-active) err-fallback-inactive)
    
    (map-set fallback-registry
      { fallback-id: new-id }
      {
        name: name,
        provider: tx-sender,
        motivation-power: motivation-power,
        reliability-score: u100,
        activation-count: u0,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    (var-set total-fallbacks new-id)
    (ok new-id)
  )
)

(define-public (activate-fallback (fallback-id uint))
  (let
    (
      (fallback-data (unwrap! (get-fallback-details fallback-id) err-not-found))
      (user-state (get-user-motivation tx-sender))
      (current-level (get current-level user-state))
      (boost-power (get motivation-power fallback-data))
      (new-level (calculate-motivation-boost current-level boost-power))
    )
    (asserts! (get is-active fallback-data) err-fallback-inactive)
    (asserts! (not (get fallback-active user-state)) err-already-activated)
    (asserts! (var-get system-active) err-fallback-inactive)
    
    ;; Update fallback registry
    (map-set fallback-registry
      { fallback-id: fallback-id }
      (merge fallback-data { activation-count: (+ (get activation-count fallback-data) u1) })
    )
    
    ;; Update user state
    (map-set user-motivation-state
      { user: tx-sender }
      {
        current-level: new-level,
        fallback-active: true,
        active-fallback-id: fallback-id,
        total-boosts: (+ (get total-boosts user-state) u1),
        last-boost-height: stacks-block-height,
        motivation-debt: u0
      }
    )
    
    (var-set emergency-activations (+ (var-get emergency-activations) u1))
    (ok new-level)
  )
)

(define-public (deactivate-fallback)
  (let
    (
      (user-state (get-user-motivation tx-sender))
    )
    (asserts! (get fallback-active user-state) err-fallback-inactive)
    
    (map-set user-motivation-state
      { user: tx-sender }
      (merge user-state { 
        fallback-active: false,
        active-fallback-id: u0
      })
    )
    (ok true)
  )
)

(define-public (boost-motivation (amount uint))
  (let
    (
      (user-state (get-user-motivation tx-sender))
      (current-level (get current-level user-state))
      (new-level (calculate-motivation-boost current-level amount))
    )
    (asserts! (and (>= amount u1) (<= amount u50)) err-invalid-input)
    (asserts! (var-get system-active) err-fallback-inactive)
    
    (map-set user-motivation-state
      { user: tx-sender }
      (merge user-state { 
        current-level: new-level,
        total-boosts: (+ (get total-boosts user-state) u1),
        last-boost-height: stacks-block-height
      })
    )
    (ok new-level)
  )
)

(define-public (emergency-motivation-injection)
  (let
    (
      (user-state (get-user-motivation tx-sender))
      (reserve (var-get global-motivation-reserve))
    )
    (asserts! (needs-fallback tx-sender) err-invalid-input)
    (asserts! (>= reserve u50) err-insufficient-balance)
    (asserts! (var-get system-active) err-fallback-inactive)
    
    (var-set global-motivation-reserve (- reserve u50))
    (map-set user-motivation-state
      { user: tx-sender }
      (merge user-state { 
        current-level: optimal-threshold,
        total-boosts: (+ (get total-boosts user-state) u1),
        last-boost-height: stacks-block-height,
        motivation-debt: u50
      })
    )
    (ok optimal-threshold)
  )
)

(define-public (replenish-reserve (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set global-motivation-reserve (+ (var-get global-motivation-reserve) amount))
    (ok (var-get global-motivation-reserve))
  )
)

(define-public (toggle-system-active)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-active (not (var-get system-active)))
    (ok (var-get system-active))
  )
)


