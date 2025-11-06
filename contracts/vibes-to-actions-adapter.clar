;; vibes-to-actions-adapter.clar
;; Converts lo-fi beats into TODO completions
;; Acts as an adapter layer between mood states and productivity

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-vibe (err u202))
(define-constant err-already-completed (err u203))
(define-constant err-insufficient-energy (err u204))
(define-constant err-cooldown-active (err u205))
(define-constant err-unauthorized (err u206))
(define-constant err-task-limit-reached (err u207))

;; Vibe level thresholds
(define-constant min-vibe-level u0)
(define-constant max-vibe-level u100)
(define-constant productive-vibe-threshold u60)
(define-constant super-productive-threshold u85)

;; Energy and conversion rates
(define-constant energy-per-vibe u2)
(define-constant energy-cost-per-task u20)
(define-constant cooldown-blocks u10)
(define-constant max-tasks-per-user u50)

;; Data Variables
(define-data-var total-conversions uint u0)
(define-data-var total-tasks-completed uint u0)
(define-data-var global-vibe-multiplier uint u100)
(define-data-var adapter-enabled bool true)

;; Data Maps
;; Track vibe states for users
(define-map user-vibe-state
  { user: principal }
  {
    current-vibe: uint,
    energy-level: uint,
    last-vibe-update: uint,
    total-vibe-sessions: uint,
    streak-count: uint,
    is-synced: bool
  }
)

;; Track tasks/actions
(define-map task-registry
  { task-id: uint }
  {
    owner: principal,
    description: (string-ascii 256),
    energy-required: uint,
    vibe-generated: uint,
    completed: bool,
    completed-at: uint,
    created-at: uint
  }
)

;; Track user tasks
(define-map user-task-list
  { user: principal, index: uint }
  { task-id: uint }
)

;; Track task count per user
(define-map user-task-count
  { user: principal }
  { count: uint }
)

;; Track conversion history
(define-map conversion-log
  { user: principal, block: uint }
  {
    vibe-input: uint,
    energy-output: uint,
    multiplier-applied: uint
  }
)

;; Beat synchronization state
(define-map beat-sync-state
  { user: principal }
  {
    bpm: uint,
    sync-quality: uint,
    last-beat: uint,
    beats-tracked: uint
  }
)

;; Read-only functions

(define-read-only (get-user-vibe-state (user principal))
  (default-to
    {
      current-vibe: u50,
      energy-level: u0,
      last-vibe-update: u0,
      total-vibe-sessions: u0,
      streak-count: u0,
      is-synced: false
    }
    (map-get? user-vibe-state { user: user })
  )
)

(define-read-only (get-task-details (task-id uint))
  (map-get? task-registry { task-id: task-id })
)

(define-read-only (get-user-task-count-value (user principal))
  (default-to u0 (get count (map-get? user-task-count { user: user })))
)

(define-read-only (get-total-conversions)
  (var-get total-conversions)
)

(define-read-only (get-total-tasks-completed)
  (var-get total-tasks-completed)
)

(define-read-only (get-vibe-multiplier)
  (var-get global-vibe-multiplier)
)

(define-read-only (is-adapter-enabled)
  (var-get adapter-enabled)
)

(define-read-only (calculate-energy-from-vibe (vibe-level uint))
  (let
    (
      (base-energy (* vibe-level energy-per-vibe))
      (multiplier (var-get global-vibe-multiplier))
    )
    (/ (* base-energy multiplier) u100)
  )
)

(define-read-only (can-complete-task (user principal) (energy-required uint))
  (let
    (
      (user-state (get-user-vibe-state user))
      (energy (get energy-level user-state))
    )
    (>= energy energy-required)
  )
)

(define-read-only (is-productive-vibe (vibe-level uint))
  (>= vibe-level productive-vibe-threshold)
)

(define-read-only (get-beat-sync (user principal))
  (map-get? beat-sync-state { user: user })
)

;; Public functions

(define-public (record-vibe (vibe-level uint))
  (let
    (
      (user-state (get-user-vibe-state tx-sender))
      (energy-generated (calculate-energy-from-vibe vibe-level))
      (new-energy (+ (get energy-level user-state) energy-generated))
      (is-productive (is-productive-vibe vibe-level))
      (new-streak (if is-productive 
                      (+ (get streak-count user-state) u1)
                      u0))
    )
    (asserts! (and (>= vibe-level min-vibe-level) 
                   (<= vibe-level max-vibe-level)) 
              err-invalid-vibe)
    (asserts! (var-get adapter-enabled) err-unauthorized)
    
    (map-set user-vibe-state
      { user: tx-sender }
      {
        current-vibe: vibe-level,
        energy-level: new-energy,
        last-vibe-update: stacks-block-height,
        total-vibe-sessions: (+ (get total-vibe-sessions user-state) u1),
        streak-count: new-streak,
        is-synced: is-productive
      }
    )
    
    (map-set conversion-log
      { user: tx-sender, block: stacks-block-height }
      {
        vibe-input: vibe-level,
        energy-output: energy-generated,
        multiplier-applied: (var-get global-vibe-multiplier)
      }
    )
    
    (var-set total-conversions (+ (var-get total-conversions) u1))
    (ok new-energy)
  )
)

(define-public (create-task (description (string-ascii 256)) (energy-required uint))
  (let
    (
      (task-count (get-user-task-count-value tx-sender))
      (new-task-id (+ (var-get total-tasks-completed) task-count u1))
    )
    (asserts! (< task-count max-tasks-per-user) err-task-limit-reached)
    (asserts! (and (>= energy-required u1) 
                   (<= energy-required u100)) 
              err-invalid-vibe)
    (asserts! (var-get adapter-enabled) err-unauthorized)
    
    (map-set task-registry
      { task-id: new-task-id }
      {
        owner: tx-sender,
        description: description,
        energy-required: energy-required,
        vibe-generated: u0,
        completed: false,
        completed-at: u0,
        created-at: stacks-block-height
      }
    )
    
    (map-set user-task-list
      { user: tx-sender, index: task-count }
      { task-id: new-task-id }
    )
    
    (map-set user-task-count
      { user: tx-sender }
      { count: (+ task-count u1) }
    )
    
    (ok new-task-id)
  )
)

(define-public (convert-to-action (task-id uint))
  (let
    (
      (task-data (unwrap! (get-task-details task-id) err-not-found))
      (user-state (get-user-vibe-state tx-sender))
      (energy-required (get energy-required task-data))
      (current-energy (get energy-level user-state))
      (vibe-bonus (if (>= (get current-vibe user-state) super-productive-threshold) u25 u10))
    )
    (asserts! (is-eq (get owner task-data) tx-sender) err-unauthorized)
    (asserts! (not (get completed task-data)) err-already-completed)
    (asserts! (>= current-energy energy-required) err-insufficient-energy)
    (asserts! (var-get adapter-enabled) err-unauthorized)
    
    ;; Update task
    (map-set task-registry
      { task-id: task-id }
      (merge task-data {
        completed: true,
        completed-at: stacks-block-height,
        vibe-generated: vibe-bonus
      })
    )
    
    ;; Update user state
    (map-set user-vibe-state
      { user: tx-sender }
      (merge user-state {
        energy-level: (- current-energy energy-required),
        current-vibe: (+ (get current-vibe user-state) vibe-bonus)
      })
    )
    
    (var-set total-tasks-completed (+ (var-get total-tasks-completed) u1))
    (ok true)
  )
)

(define-public (sync-with-beats (bpm uint))
  (let
    (
      (current-sync (default-to 
        { bpm: u0, sync-quality: u0, last-beat: u0, beats-tracked: u0 }
        (get-beat-sync tx-sender)))
      (quality-score (if (and (>= bpm u60) (<= bpm u180)) u100 u50))
    )
    (asserts! (and (>= bpm u1) (<= bpm u200)) err-invalid-vibe)
    (asserts! (var-get adapter-enabled) err-unauthorized)
    
    (map-set beat-sync-state
      { user: tx-sender }
      {
        bpm: bpm,
        sync-quality: quality-score,
        last-beat: stacks-block-height,
        beats-tracked: (+ (get beats-tracked current-sync) u1)
      }
    )
    
    ;; Boost vibe if sync quality is high
    (if (is-eq quality-score u100)
      (record-vibe u75)
      (record-vibe u50)
    )
  )
)

(define-public (boost-energy (amount uint))
  (let
    (
      (user-state (get-user-vibe-state tx-sender))
      (new-energy (+ (get energy-level user-state) amount))
    )
    (asserts! (and (>= amount u1) (<= amount u100)) err-invalid-vibe)
    (asserts! (var-get adapter-enabled) err-unauthorized)
    
    (map-set user-vibe-state
      { user: tx-sender }
      (merge user-state { energy-level: new-energy })
    )
    (ok new-energy)
  )
)

(define-public (set-vibe-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-multiplier u50) (<= new-multiplier u200)) err-invalid-vibe)
    (var-set global-vibe-multiplier new-multiplier)
    (ok new-multiplier)
  )
)

(define-public (toggle-adapter)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set adapter-enabled (not (var-get adapter-enabled)))
    (ok (var-get adapter-enabled))
  )
)

(define-public (reset-user-state)
  (begin
    (map-set user-vibe-state
      { user: tx-sender }
      {
        current-vibe: u50,
        energy-level: u0,
        last-vibe-update: stacks-block-height,
        total-vibe-sessions: u0,
        streak-count: u0,
        is-synced: false
      }
    )
    (ok true)
  )
)


