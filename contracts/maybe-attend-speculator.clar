;; title: maybe-attend-speculator
;; version: 1.0
;; summary: Probabilistic RSVP Management System
;; description: Manages overlapping meeting commitments with probability scores

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-probability (err u101))
(define-constant err-invalid-priority (err u102))
(define-constant err-meeting-not-found (err u103))
(define-constant err-invalid-time (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-meeting-exists (err u106))
(define-constant err-max-meetings-reached (err u107))

(define-constant max-meetings-per-user u100)
(define-constant min-probability u0)
(define-constant max-probability u100)
(define-constant min-priority u1)
(define-constant max-priority u10)

;; Data Variables
(define-data-var meeting-id-nonce uint u0)
(define-data-var total-meetings uint u0)

;; Data Maps
(define-map meetings
  { meeting-id: uint }
  {
    organizer: principal,
    participant: principal,
    start-time: uint,
    end-time: uint,
    probability: uint,
    priority: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint
  }
)

(define-map user-meetings
  { user: principal, index: uint }
  { meeting-id: uint }
)

(define-map user-meeting-count
  { user: principal }
  { count: uint }
)

(define-map credibility-scores
  { user: principal }
  { score: uint, total-commitments: uint, fulfilled: uint }
)

;; Private Functions

(define-private (is-valid-probability (prob uint))
  (and (>= prob min-probability) (<= prob max-probability))
)

(define-private (is-valid-priority (prio uint))
  (and (>= prio min-priority) (<= prio max-priority))
)

(define-private (is-valid-time-range (start uint) (end uint))
  (< start end)
)

(define-private (get-user-meeting-count-or-default (user principal))
  (default-to u0
    (get count (map-get? user-meeting-count { user: user }))
  )
)

(define-private (increment-meeting-id)
  (let ((current-id (var-get meeting-id-nonce)))
    (var-set meeting-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (times-overlap (start1 uint) (end1 uint) (start2 uint) (end2 uint))
  (or
    (and (>= start1 start2) (< start1 end2))
    (and (>= start2 start1) (< start2 end1))
  )
)

;; Public Functions

(define-public (register-meeting (organizer principal) (start-time uint) (end-time uint) (probability uint) (priority uint))
  (let
    (
      (participant tx-sender)
      (new-meeting-id (increment-meeting-id))
      (user-count (get-user-meeting-count-or-default participant))
      (current-block stacks-block-height)
    )
    (asserts! (is-valid-probability probability) err-invalid-probability)
    (asserts! (is-valid-priority priority) err-invalid-priority)
    (asserts! (is-valid-time-range start-time end-time) err-invalid-time)
    (asserts! (< user-count max-meetings-per-user) err-max-meetings-reached)
    
    (map-set meetings
      { meeting-id: new-meeting-id }
      {
        organizer: organizer,
        participant: participant,
        start-time: start-time,
        end-time: end-time,
        probability: probability,
        priority: priority,
        status: "pending",
        created-at: current-block,
        updated-at: current-block
      }
    )
    
    (map-set user-meetings
      { user: participant, index: user-count }
      { meeting-id: new-meeting-id }
    )
    
    (map-set user-meeting-count
      { user: participant }
      { count: (+ user-count u1) }
    )
    
    (var-set total-meetings (+ (var-get total-meetings) u1))
    
    (ok new-meeting-id)
  )
)

(define-public (update-probability (meeting-id uint) (new-probability uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings { meeting-id: meeting-id }) err-meeting-not-found))
      (participant (get participant meeting))
    )
    (asserts! (is-eq tx-sender participant) err-unauthorized)
    (asserts! (is-valid-probability new-probability) err-invalid-probability)
    
    (map-set meetings
      { meeting-id: meeting-id }
      (merge meeting { probability: new-probability, updated-at: stacks-block-height })
    )
    
    (ok true)
  )
)

(define-public (update-priority (meeting-id uint) (new-priority uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings { meeting-id: meeting-id }) err-meeting-not-found))
      (participant (get participant meeting))
    )
    (asserts! (is-eq tx-sender participant) err-unauthorized)
    (asserts! (is-valid-priority new-priority) err-invalid-priority)
    
    (map-set meetings
      { meeting-id: meeting-id }
      (merge meeting { priority: new-priority, updated-at: stacks-block-height })
    )
    
    (ok true)
  )
)

(define-public (update-status (meeting-id uint) (new-status (string-ascii 20)))
  (let
    (
      (meeting (unwrap! (map-get? meetings { meeting-id: meeting-id }) err-meeting-not-found))
      (participant (get participant meeting))
    )
    (asserts! (is-eq tx-sender participant) err-unauthorized)
    
    (map-set meetings
      { meeting-id: meeting-id }
      (merge meeting { status: new-status, updated-at: stacks-block-height })
    )
    
    (ok true)
  )
)

(define-public (record-fulfillment (user principal) (fulfilled bool))
  (let
    (
      (current-record (default-to
        { score: u100, total-commitments: u0, fulfilled: u0 }
        (map-get? credibility-scores { user: user })
      ))
      (new-total (+ (get total-commitments current-record) u1))
      (new-fulfilled (if fulfilled (+ (get fulfilled current-record) u1) (get fulfilled current-record)))
      (new-score (/ (* new-fulfilled u100) new-total))
    )
    (map-set credibility-scores
      { user: user }
      {
        score: new-score,
        total-commitments: new-total,
        fulfilled: new-fulfilled
      }
    )
    (ok new-score)
  )
)

;; Read-Only Functions

(define-read-only (get-meeting (meeting-id uint))
  (ok (map-get? meetings { meeting-id: meeting-id }))
)

(define-read-only (get-user-meeting-by-index (user principal) (index uint))
  (match (map-get? user-meetings { user: user, index: index })
    meeting-ref (map-get? meetings { meeting-id: (get meeting-id meeting-ref) })
    none
  )
)

(define-read-only (get-credibility (user principal))
  (ok (map-get? credibility-scores { user: user }))
)

(define-read-only (get-total-meetings)
  (ok (var-get total-meetings))
)

(define-read-only (get-user-meeting-count (user principal))
  (ok (get-user-meeting-count-or-default user))
)

