;; title: funeral_home_pre_need_planning
;; version: 1.0.0
;; summary: Smart contract for Funeral Home Pre-Need Planning

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-PLAN u400)
(define-constant ERR-INSUFFICIENT-FUNDS u402)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var next-plan-id uint u1)
(define-data-var service-price uint u100000000)

(define-map pre-need-plans
  { plan-id: uint }
  { 
    customer: principal,
    service-type: (string-ascii 50),
    amount-paid: uint,
    creation-block: uint,
    status: (string-ascii 20)
  }
)

(define-map customer-plans
  { customer: principal }
  { plan-ids: (list 10 uint) }
)

(define-map service-catalog
  { service-id: uint }
  { 
    service-name: (string-ascii 100),
    base-price: uint,
    description: (string-ascii 250)
  }
)

(define-public (create-pre-need-plan (service-type (string-ascii 50)) (amount-paid uint))
  (let
    (
      (plan-id (var-get next-plan-id))
      (caller tx-sender)
    )
    (if (< amount-paid (var-get service-price))
      (err ERR-INSUFFICIENT-FUNDS)
      (begin
        (map-set pre-need-plans
          { plan-id: plan-id }
          {
            customer: caller,
            service-type: service-type,
            amount-paid: amount-paid,
            creation-block: burn-block-height,
            status: "active"
          }
        )
        (var-set next-plan-id (+ plan-id u1))
        (ok plan-id)
      )
    )
  )
)

(define-public (update-plan-status (plan-id uint) (new-status (string-ascii 20)))
  (let
    (
      (plan (map-get? pre-need-plans { plan-id: plan-id }))
    )
    (match plan
      plan-data
      (if (is-eq (get customer plan-data) tx-sender)
        (begin
          (map-set pre-need-plans
            { plan-id: plan-id }
            (merge plan-data { status: new-status })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deposit-additional-funds (plan-id uint) (additional-amount uint))
  (let
    (
      (plan (map-get? pre-need-plans { plan-id: plan-id }))
    )
    (match plan
      plan-data
      (if (is-eq (get customer plan-data) tx-sender)
        (begin
          (map-set pre-need-plans
            { plan-id: plan-id }
            (merge plan-data { amount-paid: (+ (get amount-paid plan-data) additional-amount) })
          )
          (ok (+ (get amount-paid plan-data) additional-amount))
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-plan-details (plan-id uint))
  (map-get? pre-need-plans { plan-id: plan-id })
)

(define-read-only (get-plan-balance (plan-id uint))
  (let
    (
      (plan (map-get? pre-need-plans { plan-id: plan-id }))
    )
    (match plan
      plan-data (ok (get amount-paid plan-data))
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (is-plan-active (plan-id uint))
  (let
    (
      (plan (map-get? pre-need-plans { plan-id: plan-id }))
    )
    (match plan
      plan-data (is-eq (get status plan-data) "active")
      false
    )
  )
)
