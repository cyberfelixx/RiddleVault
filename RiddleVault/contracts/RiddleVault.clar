;; RiddleVault - Daily Riddle Challenge Game
;; A smart contract for daily riddle challenges with escalating difficulty and token prizes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-solved (err u102))
(define-constant err-incorrect-answer (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-not-active (err u106))

;; Data Variables
(define-data-var riddle-counter uint u0)
(define-data-var total-prize-pool uint u0)

;; Data Maps
(define-map riddles
  { riddle-id: uint }
  {
    question: (string-ascii 500),
    answer-hash: (buff 32),
    difficulty: uint,
    prize: uint,
    active: bool,
    solver: (optional principal),
    created-at: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    riddles-solved: uint,
    total-earned: uint,
    current-streak: uint
  }
)

(define-map user-riddle-attempts
  { user: principal, riddle-id: uint }
  {
    solved: bool,
    attempts: uint
  }
)

;; Read-Only Functions
(define-read-only (get-riddle (riddle-id uint))
  (map-get? riddles { riddle-id: riddle-id })
)

(define-read-only (get-user-stats (user principal))
  (default-to 
    { riddles-solved: u0, total-earned: u0, current-streak: u0 }
    (map-get? user-stats { user: user })
  )
)

(define-read-only (get-user-attempts (user principal) (riddle-id uint))
  (default-to
    { solved: false, attempts: u0 }
    (map-get? user-riddle-attempts { user: user, riddle-id: riddle-id })
  )
)

(define-read-only (get-current-riddle-id)
  (var-get riddle-counter)
)

(define-read-only (get-prize-pool)
  (var-get total-prize-pool)
)

(define-read-only (calculate-prize (difficulty uint))
  (if (is-eq difficulty u1)
    u1000000 ;; 1 STX for easy
    (if (is-eq difficulty u2)
      u2500000 ;; 2.5 STX for medium
      (if (is-eq difficulty u3)
        u5000000 ;; 5 STX for hard
        u10000000 ;; 10 STX for expert
      )
    )
  )
)

;; Private Functions
(define-private (hash-answer (answer (string-ascii 100)))
  (sha256 (unwrap-panic (to-consensus-buff? answer)))
)

;; Public Functions

;; Create a new riddle (only owner)
(define-public (create-riddle 
  (question (string-ascii 500))
  (answer (string-ascii 100))
  (difficulty uint))
  (let
    (
      (new-id (+ (var-get riddle-counter) u1))
      (prize (calculate-prize difficulty))
      (answer-hash (hash-answer answer))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? riddles { riddle-id: new-id })) err-already-exists)
    (asserts! (and (>= difficulty u1) (<= difficulty u4)) (err u107))
    
    (map-set riddles
      { riddle-id: new-id }
      {
        question: question,
        answer-hash: answer-hash,
        difficulty: difficulty,
        prize: prize,
        active: true,
        solver: none,
        created-at: stacks-block-height
      }
    )
    
    (var-set riddle-counter new-id)
    (ok new-id)
  )
)

;; Solve a riddle
(define-public (solve-riddle (riddle-id uint) (answer (string-ascii 100)))
  (let
    (
      (riddle (unwrap! (map-get? riddles { riddle-id: riddle-id }) err-not-found))
      (user-attempt (get-user-attempts tx-sender riddle-id))
      (user-stat (get-user-stats tx-sender))
      (answer-hash (hash-answer answer))
    )
    (asserts! (get active riddle) err-not-active)
    (asserts! (not (get solved user-attempt)) err-already-solved)
    (asserts! (is-eq answer-hash (get answer-hash riddle)) err-incorrect-answer)
    
    ;; Update riddle as solved
    (map-set riddles
      { riddle-id: riddle-id }
      (merge riddle { 
        active: false,
        solver: (some tx-sender)
      })
    )
    
    ;; Update user attempts
    (map-set user-riddle-attempts
      { user: tx-sender, riddle-id: riddle-id }
      {
        solved: true,
        attempts: (+ (get attempts user-attempt) u1)
      }
    )
    
    ;; Update user stats
    (map-set user-stats
      { user: tx-sender }
      {
        riddles-solved: (+ (get riddles-solved user-stat) u1),
        total-earned: (+ (get total-earned user-stat) (get prize riddle)),
        current-streak: (+ (get current-streak user-stat) u1)
      }
    )
    
    ;; Transfer prize to solver
    (try! (as-contract (stx-transfer? (get prize riddle) tx-sender tx-sender)))
    
    (ok (get prize riddle))
  )
)

;; Record failed attempt
(define-public (submit-wrong-answer (riddle-id uint))
  (let
    (
      (riddle (unwrap! (map-get? riddles { riddle-id: riddle-id }) err-not-found))
      (user-attempt (get-user-attempts tx-sender riddle-id))
    )
    (asserts! (get active riddle) err-not-active)
    (asserts! (not (get solved user-attempt)) err-already-solved)
    
    (map-set user-riddle-attempts
      { user: tx-sender, riddle-id: riddle-id }
      {
        solved: false,
        attempts: (+ (get attempts user-attempt) u1)
      }
    )
    
    (ok true)
  )
)

;; Fund the contract (anyone can add to prize pool)
(define-public (fund-contract (amount uint))
  (begin
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-prize-pool (+ (var-get total-prize-pool) amount))
    (ok true)
  )
)

;; Deactivate a riddle (only owner, in case of issues)
(define-public (deactivate-riddle (riddle-id uint))
  (let
    (
      (riddle (unwrap! (map-get? riddles { riddle-id: riddle-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set riddles
      { riddle-id: riddle-id }
      (merge riddle { active: false })
    )
    
    (ok true)
  )
)

;; Initialize contract with first riddle
(begin
  (var-set riddle-counter u0)
  (var-set total-prize-pool u0)
)