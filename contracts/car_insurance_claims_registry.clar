;; title: car_insurance_claims_registry
;; version: 1.0.0
;; summary: Smart contract for Car Insurance Claims Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-INVALID-STATUS u422)
(define-constant ERR-CLAIM-EXISTS u409)

(define-data-var total-claims uint u0)

(define-map claims
  { claim-id: uint }
  {
    claimant: principal,
    vehicle-vin: (string-ascii 17),
    claim-amount: uint,
    status: (string-ascii 20),
    incident-date: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map claim-assessments
  { claim-id: uint }
  {
    assessor: principal,
    damage-assessment: (string-ascii 200),
    approved-amount: uint,
    assessment-date: uint
  }
)

(define-map user-claims
  { user: principal }
  { claim-ids: (list 100 uint) }
)

(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-claim-assessment (claim-id uint))
  (map-get? claim-assessments { claim-id: claim-id })
)

(define-read-only (get-total-claims)
  (ok (var-get total-claims))
)

(define-public (file-claim
  (vehicle-vin (string-ascii 17))
  (claim-amount uint)
)
  (let
    (
      (new-claim-id (+ (var-get total-claims) u1))
    )
    (map-set claims
      { claim-id: new-claim-id }
      {
        claimant: tx-sender,
        vehicle-vin: vehicle-vin,
        claim-amount: claim-amount,
        status: "pending",
        incident-date: burn-block-height,
        created-at: burn-block-height,
        updated-at: burn-block-height
      }
    )
    (var-set total-claims new-claim-id)
    (ok new-claim-id)
  )
)

(define-public (submit-assessment
  (claim-id uint)
  (damage-assessment (string-ascii 200))
  (approved-amount uint)
)
  (let
    (
      (claim (map-get? claims { claim-id: claim-id }))
    )
    (if (is-none claim)
      (err ERR-NOT-FOUND)
      (begin
        (map-set claim-assessments
          { claim-id: claim-id }
          {
            assessor: tx-sender,
            damage-assessment: damage-assessment,
            approved-amount: approved-amount,
            assessment-date: burn-block-height
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (update-claim-status
  (claim-id uint)
  (new-status (string-ascii 20))
)
  (let
    (
      (claim (map-get? claims { claim-id: claim-id }))
    )
    (if (is-none claim)
      (err ERR-NOT-FOUND)
      (if (and
        (not (is-eq new-status "pending"))
        (not (is-eq new-status "approved"))
        (not (is-eq new-status "rejected"))
        (not (is-eq new-status "settled"))
      )
        (err ERR-INVALID-STATUS)
        (begin
          (map-set claims
            { claim-id: claim-id }
            (merge
              (unwrap-panic claim)
              { status: new-status, updated-at: burn-block-height }
            )
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (approve-claim (claim-id uint))
  (let
    (
      (claim (map-get? claims { claim-id: claim-id }))
    )
    (if (is-none claim)
      (err ERR-NOT-FOUND)
      (begin
        (map-set claims
          { claim-id: claim-id }
          (merge
            (unwrap-panic claim)
            { status: "approved", updated-at: burn-block-height }
          )
        )
        (ok true)
      )
    )
  )
)
