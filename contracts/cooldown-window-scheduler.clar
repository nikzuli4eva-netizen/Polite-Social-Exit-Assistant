;; Cooldown Window Scheduler
;; Times exits to avoid drama and maximize mutual dignity

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-cooldown-active (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-too-soon (err u205))

;; Time constants (in blocks - ~10 min per block)
(define-constant blocks-per-day u144)
(define-constant min-cooldown-period u1008) ;; 7 days
(define-constant optimal-exit-window u2016) ;; 14 days
(define-constant max-cooldown-period u4032) ;; 28 days

;; Drama risk levels
(define-constant risk-low u1)
(define-constant risk-medium u2)
(define-constant risk-high u3)
(define-constant risk-critical u4)

;; Data Variables
(define-data-var exit-counter uint u0)
(define-data-var schedule-counter uint u0)
(define-data-var total-exits-tracked uint u0)
(define-data-var successful-exits uint u0)

;; Data Maps

;; Track scheduled exits
(define-map scheduled-exits
  { schedule-id: uint }
  {
    user: principal,
    context: (string-ascii 100),
    scheduled-block: uint,
    drama-risk: uint,
    status: (string-ascii 20),
    dignity-score: uint,
    created-at: uint
  }
)

;; Track cooldown periods for users
(define-map user-cooldowns
  { user: principal, context: (string-ascii 100) }
  {
    last-exit-block: uint,
    cooldown-end-block: uint,
    exit-count: uint,
    average-cooldown: uint
  }
)

;; Track exit history
(define-map exit-history
  { exit-id: uint }
  {
    user: principal,
    schedule-id: uint,
    executed-block: uint,
    planned-block: uint,
    drama-occurred: bool,
    dignity-preserved: bool,
    recontact-block: uint
  }
)

;; Track optimal exit windows per context
(define-map optimal-windows
  { context: (string-ascii 100) }
  {
    best-time-start: uint,
    best-time-end: uint,
    worst-time-start: uint,
    worst-time-end: uint,
    success-rate: uint
  }
)

;; Drama risk patterns
(define-map drama-patterns
  { user: principal }
  {
    high-risk-periods: (list 5 uint),
    safe-periods: (list 5 uint),
    pattern-confidence: uint
  }
)

;; Read-only functions

(define-read-only (get-schedule (schedule-id uint))
  (ok (map-get? scheduled-exits { schedule-id: schedule-id }))
)

(define-read-only (get-user-cooldown (user principal) (context (string-ascii 100)))
  (ok (map-get? user-cooldowns { user: user, context: context }))
)

(define-read-only (get-exit-history (exit-id uint))
  (ok (map-get? exit-history { exit-id: exit-id }))
)

(define-read-only (get-optimal-window (context (string-ascii 100)))
  (ok (map-get? optimal-windows { context: context }))
)

(define-read-only (get-drama-patterns (user principal))
  (ok (map-get? drama-patterns { user: user }))
)

(define-read-only (is-cooldown-active (user principal) (context (string-ascii 100)))
  (let
    (
      (cooldown (map-get? user-cooldowns { user: user, context: context }))
    )
    (match cooldown
      cd (ok (> (get cooldown-end-block cd) stacks-block-height))
      (ok false)
    )
  )
)

(define-read-only (calculate-drama-risk (user principal) (context (string-ascii 100)) (proposed-block uint))
  (let
    (
      (cooldown (map-get? user-cooldowns { user: user, context: context }))
      (patterns (map-get? drama-patterns { user: user }))
      (blocks-since-last (match cooldown
        cd (- proposed-block (get last-exit-block cd))
        u0
      ))
    )
    (if (< blocks-since-last min-cooldown-period)
      (ok risk-critical)
      (if (< blocks-since-last optimal-exit-window)
        (ok risk-high)
        (if (< blocks-since-last max-cooldown-period)
          (ok risk-medium)
          (ok risk-low)
        )
      )
    )
  )
)

(define-read-only (calculate-dignity-score (drama-risk uint) (cooldown-length uint))
  (let
    (
      (base-score u50)
      (risk-penalty (* drama-risk u10))
      (cooldown-bonus (if (>= cooldown-length optimal-exit-window) u30 u10))
      (final-score (+ (- base-score risk-penalty) cooldown-bonus))
    )
    (ok (if (> final-score u100) u100 final-score))
  )
)

(define-read-only (get-schedule-counter)
  (ok (var-get schedule-counter))
)

(define-read-only (get-exit-counter)
  (ok (var-get exit-counter))
)

(define-read-only (get-success-rate)
  (let
    (
      (total (var-get total-exits-tracked))
      (successful (var-get successful-exits))
    )
    (if (> total u0)
      (ok (/ (* successful u100) total))
      (ok u0)
    )
  )
)

;; Public functions

(define-public (schedule-exit (context (string-ascii 100)) (proposed-block uint))
  (let
    (
      (new-schedule-id (+ (var-get schedule-counter) u1))
      (drama-risk (unwrap! (calculate-drama-risk tx-sender context proposed-block) err-invalid-input))
      (cooldown-check (unwrap! (is-cooldown-active tx-sender context) err-invalid-input))
      (cooldown-length (- proposed-block stacks-block-height))
      (dignity (unwrap! (calculate-dignity-score drama-risk cooldown-length) err-invalid-input))
    )
    (asserts! (not cooldown-check) err-cooldown-active)
    (asserts! (> proposed-block stacks-block-height) err-invalid-input)
    (asserts! (>= cooldown-length min-cooldown-period) err-too-soon)
    
    (map-set scheduled-exits
      { schedule-id: new-schedule-id }
      {
        user: tx-sender,
        context: context,
        scheduled-block: proposed-block,
        drama-risk: drama-risk,
        status: "scheduled",
        dignity-score: dignity,
        created-at: stacks-block-height
      }
    )
    
    (var-set schedule-counter new-schedule-id)
    (ok new-schedule-id)
  )
)

(define-public (execute-exit (schedule-id uint))
  (let
    (
      (schedule (unwrap! (map-get? scheduled-exits { schedule-id: schedule-id }) err-not-found))
      (new-exit-id (+ (var-get exit-counter) u1))
      (cooldown-period (- (get scheduled-block schedule) stacks-block-height))
      (new-cooldown-end (+ stacks-block-height optimal-exit-window))
    )
    (asserts! (is-eq (get user schedule) tx-sender) err-unauthorized)
    (asserts! (>= stacks-block-height (get scheduled-block schedule)) err-too-soon)
    (asserts! (is-eq (get status schedule) "scheduled") err-invalid-input)
    
    ;; Record exit history
    (map-set exit-history
      { exit-id: new-exit-id }
      {
        user: tx-sender,
        schedule-id: schedule-id,
        executed-block: stacks-block-height,
        planned-block: (get scheduled-block schedule),
        drama-occurred: false,
        dignity-preserved: true,
        recontact-block: u0
      }
    )
    
    ;; Update schedule status
    (map-set scheduled-exits
      { schedule-id: schedule-id }
      (merge schedule { status: "executed" })
    )
    
    ;; Set cooldown period
    (let
      (
        (existing-cooldown (default-to
          { last-exit-block: u0, cooldown-end-block: u0, exit-count: u0, average-cooldown: u0 }
          (map-get? user-cooldowns { user: tx-sender, context: (get context schedule) })
        ))
      )
      (map-set user-cooldowns
        { user: tx-sender, context: (get context schedule) }
        {
          last-exit-block: stacks-block-height,
          cooldown-end-block: new-cooldown-end,
          exit-count: (+ (get exit-count existing-cooldown) u1),
          average-cooldown: (/ (+ (get average-cooldown existing-cooldown) optimal-exit-window) u2)
        }
      )
    )
    
    ;; Update global counters
    (var-set exit-counter new-exit-id)
    (var-set total-exits-tracked (+ (var-get total-exits-tracked) u1))
    (var-set successful-exits (+ (var-get successful-exits) u1))
    
    (ok new-exit-id)
  )
)

(define-public (record-exit-outcome (exit-id uint) (drama-occurred bool) (recontact-block uint))
  (let
    (
      (exit-record (unwrap! (map-get? exit-history { exit-id: exit-id }) err-not-found))
    )
    (asserts! (is-eq (get user exit-record) tx-sender) err-unauthorized)
    
    (map-set exit-history
      { exit-id: exit-id }
      (merge exit-record {
        drama-occurred: drama-occurred,
        dignity-preserved: (not drama-occurred),
        recontact-block: recontact-block
      })
    )
    
    ;; Adjust success counter if drama occurred
    (if drama-occurred
      (var-set successful-exits (- (var-get successful-exits) u1))
      true
    )
    
    (ok true)
  )
)

(define-public (cancel-schedule (schedule-id uint))
  (let
    (
      (schedule (unwrap! (map-get? scheduled-exits { schedule-id: schedule-id }) err-not-found))
    )
    (asserts! (is-eq (get user schedule) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status schedule) "scheduled") err-invalid-input)
    
    (map-set scheduled-exits
      { schedule-id: schedule-id }
      (merge schedule { status: "cancelled" })
    )
    (ok true)
  )
)

(define-public (update-optimal-window (context (string-ascii 100)) (start uint) (end uint) (success-rate uint))
  (begin
    (asserts! (< start end) err-invalid-input)
    (asserts! (<= success-rate u100) err-invalid-input)
    
    (map-set optimal-windows
      { context: context }
      {
        best-time-start: start,
        best-time-end: end,
        worst-time-start: u0,
        worst-time-end: u0,
        success-rate: success-rate
      }
    )
    (ok true)
  )
)

;; title: cooldown-window-scheduler
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

