;; title: city_parking_meter_management
;; version: 1.0.0
;; summary: Smart contract for City Parking Meter Management

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-EXPIRED u410)
(define-constant ERR-INSUFFICIENT-BALANCE u402)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var parking-meter-count uint u0)
(define-data-var total-revenue uint u0)

(define-map parking-meters
  { meter-id: uint }
  { location: (string-ascii 100), hourly-rate: uint, is-active: bool, created-at: uint }
)

(define-map parking-sessions
  { session-id: uint }
  { meter-id: uint, user: principal, start-time: uint, duration-hours: uint, amount-paid: uint, is-active: bool }
)

(define-map meter-balances
  { meter-id: uint }
  { collected-amount: uint }
)

(define-public (create-parking-meter (meter-id uint) (location (string-ascii 100)) (hourly-rate uint))
  (begin
    (map-set parking-meters
      { meter-id: meter-id }
      { location: location, hourly-rate: hourly-rate, is-active: true, created-at: burn-block-height }
    )
    (var-set parking-meter-count (+ (var-get parking-meter-count) u1))
    (ok meter-id)
  )
)

(define-public (start-parking-session (session-id uint) (meter-id uint) (duration-hours uint))
  (let
    (
      (meter (map-get? parking-meters { meter-id: meter-id }))
    )
    (if (is-none meter)
      (err ERR-NOT-FOUND)
      (let
        (
          (meter-data (unwrap! meter (err ERR-NOT-FOUND)))
          (amount-due (* duration-hours (get hourly-rate meter-data)))
          (current-balance (default-to { collected-amount: u0 } (map-get? meter-balances { meter-id: meter-id })))
        )
        (map-set parking-sessions
          { session-id: session-id }
          { meter-id: meter-id, user: tx-sender, start-time: burn-block-height, duration-hours: duration-hours, amount-paid: amount-due, is-active: true }
        )
        (map-set meter-balances
          { meter-id: meter-id }
          { collected-amount: (+ (get collected-amount current-balance) amount-due) }
        )
        (var-set total-revenue (+ (var-get total-revenue) amount-due))
        (ok session-id)
      )
    )
  )
)

(define-public (end-parking-session (session-id uint))
  (let ((session (map-get? parking-sessions { session-id: session-id })))
    (if (is-none session)
      (err ERR-NOT-FOUND)
      (let
        (
          (session-data (unwrap! session (err ERR-NOT-FOUND)))
        )
        (map-set parking-sessions
          { session-id: session-id }
          { meter-id: (get meter-id session-data), user: (get user session-data), start-time: (get start-time session-data), duration-hours: (get duration-hours session-data), amount-paid: (get amount-paid session-data), is-active: false }
        )
        (ok true)
      )
    )
  )
)

(define-public (deactivate-meter (meter-id uint))
  (let ((meter (map-get? parking-meters { meter-id: meter-id })))
    (if (is-none meter)
      (err ERR-NOT-FOUND)
      (let
        (
          (meter-data (unwrap! meter (err ERR-NOT-FOUND)))
        )
        (map-set parking-meters
          { meter-id: meter-id }
          { location: (get location meter-data), hourly-rate: (get hourly-rate meter-data), is-active: false, created-at: (get created-at meter-data) }
        )
        (ok true)
      )
    )
  )
)

(define-read-only (get-meter-info (meter-id uint))
  (map-get? parking-meters { meter-id: meter-id })
)

(define-read-only (get-session-info (session-id uint))
  (map-get? parking-sessions { session-id: session-id })
)

(define-read-only (get-meter-balance (meter-id uint))
  (get collected-amount (default-to { collected-amount: u0 } (map-get? meter-balances { meter-id: meter-id })))
)
