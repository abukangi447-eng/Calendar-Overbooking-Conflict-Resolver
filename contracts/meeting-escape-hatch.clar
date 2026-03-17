;; title: meeting-escape-hatch
;; version: 1.0
;; summary: Automated Excuse Generation System
;; description: Generates and validates polite excuses with cryptographic plausibility

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-excuse-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-excuse-type (err u203))
(define-constant err-already-used (err u204))
(define-constant err-cooldown-active (err u205))
(define-constant err-credibility-too-low (err u206))
(define-constant err-template-not-found (err u207))

(define-constant max-excuses-per-user u50)
(define-constant cooldown-period u144) ;; approximately 1 day in blocks
(define-constant min-credibility-score u30)
(define-constant base-credibility u100)
(define-constant penalty-per-excuse u5)

;; Data Variables
(define-data-var excuse-id-nonce uint u0)
(define-data-var total-excuses-generated uint u0)
(define-data-var template-count uint u0)

;; Data Maps
(define-map excuses
  { excuse-id: uint }
  {
    user: principal,
    meeting-id: uint,
    excuse-type: (string-ascii 30),
    credibility-impact: uint,
    timestamp: uint,
    verified: bool,
    used: bool
  }
)

(define-map user-excuses
  { user: principal, index: uint }
  { excuse-id: uint }
)

(define-map user-excuse-count
  { user: principal }
  { count: uint }
)

(define-map excuse-templates
  { template-id: uint }
  {
    name: (string-ascii 30),
    base-credibility: uint,
    cooldown-multiplier: uint,
    active: bool
  }
)

(define-map user-last-excuse-time
  { user: principal }
  { last-used: uint }
)

(define-map user-credibility-impact
  { user: principal }
  { total-impact: uint, excuse-count: uint }
)

;; Private Functions

(define-private (get-user-excuse-count-or-default (user principal))
  (default-to u0
    (get count (map-get? user-excuse-count { user: user }))
  )
)

(define-private (increment-excuse-id)
  (let ((current-id (var-get excuse-id-nonce)))
    (var-set excuse-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (calculate-credibility-penalty (excuse-type (string-ascii 30)))
  penalty-per-excuse
)

(define-private (is-cooldown-expired (user principal))
  (match (map-get? user-last-excuse-time { user: user })
    last-time (> (- stacks-block-height (get last-used last-time)) cooldown-period)
    true ;; No previous excuse, cooldown is expired
  )
)

(define-private (get-template-credibility (template-id uint))
  (match (map-get? excuse-templates { template-id: template-id })
    template (get base-credibility template)
    u50 ;; Default credibility if template not found
  )
)

(define-private (update-user-credibility-impact (user principal) (impact uint))
  (let
    (
      (current-impact (default-to
        { total-impact: u0, excuse-count: u0 }
        (map-get? user-credibility-impact { user: user })
      ))
      (new-total (+ (get total-impact current-impact) impact))
      (new-count (+ (get excuse-count current-impact) u1))
    )
    (map-set user-credibility-impact
      { user: user }
      { total-impact: new-total, excuse-count: new-count }
    )
    new-total
  )
)

;; Public Functions

(define-public (initialize-templates)
  (begin
    (map-set excuse-templates
      { template-id: u0 }
      { name: "emergency", base-credibility: u90, cooldown-multiplier: u1, active: true }
    )
    (map-set excuse-templates
      { template-id: u1 }
      { name: "illness", base-credibility: u80, cooldown-multiplier: u2, active: true }
    )
    (map-set excuse-templates
      { template-id: u2 }
      { name: "technical-issues", base-credibility: u60, cooldown-multiplier: u1, active: true }
    )
    (map-set excuse-templates
      { template-id: u3 }
      { name: "scheduling-conflict", base-credibility: u70, cooldown-multiplier: u1, active: true }
    )
    (map-set excuse-templates
      { template-id: u4 }
      { name: "family-matter", base-credibility: u85, cooldown-multiplier: u2, active: true }
    )
    (var-set template-count u5)
    (ok true)
  )
)

(define-public (generate-excuse (meeting-id uint) (excuse-type (string-ascii 30)))
  (let
    (
      (user tx-sender)
      (new-excuse-id (increment-excuse-id))
      (user-count (get-user-excuse-count-or-default user))
      (credibility-penalty (calculate-credibility-penalty excuse-type))
    )
    (asserts! (is-cooldown-expired user) err-cooldown-active)
    (asserts! (< user-count max-excuses-per-user) err-already-used)
    
    (map-set excuses
      { excuse-id: new-excuse-id }
      {
        user: user,
        meeting-id: meeting-id,
        excuse-type: excuse-type,
        credibility-impact: credibility-penalty,
        timestamp: stacks-block-height,
        verified: true,
        used: false
      }
    )
    
    (map-set user-excuses
      { user: user, index: user-count }
      { excuse-id: new-excuse-id }
    )
    
    (map-set user-excuse-count
      { user: user }
      { count: (+ user-count u1) }
    )
    
    (map-set user-last-excuse-time
      { user: user }
      { last-used: stacks-block-height }
    )
    
    (update-user-credibility-impact user credibility-penalty)
    (var-set total-excuses-generated (+ (var-get total-excuses-generated) u1))
    
    (ok new-excuse-id)
  )
)

(define-public (mark-excuse-used (excuse-id uint))
  (let
    (
      (excuse (unwrap! (map-get? excuses { excuse-id: excuse-id }) err-excuse-not-found))
      (user (get user excuse))
    )
    (asserts! (is-eq tx-sender user) err-unauthorized)
    
    (map-set excuses
      { excuse-id: excuse-id }
      (merge excuse { used: true })
    )
    
    (ok true)
  )
)

(define-public (verify-excuse (excuse-id uint))
  (let
    (
      (excuse (unwrap! (map-get? excuses { excuse-id: excuse-id }) err-excuse-not-found))
    )
    (ok (get verified excuse))
  )
)

(define-public (register-custom-template (name (string-ascii 30)) (base-cred uint) (cooldown-mult uint))
  (let
    (
      (new-template-id (var-get template-count))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set excuse-templates
      { template-id: new-template-id }
      {
        name: name,
        base-credibility: base-cred,
        cooldown-multiplier: cooldown-mult,
        active: true
      }
    )
    
    (var-set template-count (+ new-template-id u1))
    (ok new-template-id)
  )
)

;; Read-Only Functions

(define-read-only (get-excuse (excuse-id uint))
  (ok (map-get? excuses { excuse-id: excuse-id }))
)

(define-read-only (get-user-excuse-by-index (user principal) (index uint))
  (match (map-get? user-excuses { user: user, index: index })
    excuse-ref (map-get? excuses { excuse-id: (get excuse-id excuse-ref) })
    none
  )
)

(define-read-only (get-user-excuse-count (user principal))
  (ok (get-user-excuse-count-or-default user))
)

(define-read-only (get-total-excuses)
  (ok (var-get total-excuses-generated))
)

(define-read-only (get-template (template-id uint))
  (ok (map-get? excuse-templates { template-id: template-id }))
)

(define-read-only (get-user-credibility-impact (user principal))
  (ok (map-get? user-credibility-impact { user: user }))
)

(define-read-only (check-cooldown-status (user principal))
  (ok (is-cooldown-expired user))
)

