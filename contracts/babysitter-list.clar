;; Babysitter Emergency Registry
;; Core contract for managing backup childcare availability and basic verification

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-RATE (err u103))

;; Data structures
(define-map babysitters
  { sitter: principal }
  {
    name: (string-ascii 50),
    phone: (string-ascii 20),
    hourly-rate: uint,
    verified: bool,
    available: bool,
    registered-at: uint
  }
)

(define-map availability-slots
  { sitter: principal, slot-id: uint }
  {
    start-time: uint,
    end-time: uint,
    date: (string-ascii 10),
    booked: bool
  }
)

(define-data-var next-slot-id uint u1)

;; Register as babysitter
(define-public (register-sitter (name (string-ascii 50)) (phone (string-ascii 20)) (hourly-rate uint))
  (let ((sitter tx-sender))
    (asserts! (is-none (map-get? babysitters { sitter: sitter })) ERR-ALREADY-EXISTS)
    (asserts! (> hourly-rate u0) ERR-INVALID-RATE)
    (ok (map-set babysitters
      { sitter: sitter }
      {
        name: name,
        phone: phone,
        hourly-rate: hourly-rate,
        verified: false,
        available: true,
        registered-at: stacks-block-height
      }
    ))
  )
)

;; Update availability status
(define-public (set-availability (available bool))
  (let ((sitter tx-sender))
    (match (map-get? babysitters { sitter: sitter })
      sitter-data
      (ok (map-set babysitters
        { sitter: sitter }
        (merge sitter-data { available: available })
      ))
      ERR-NOT-FOUND
    )
  )
)

;; Post availability slot
(define-public (post-availability (start-time uint) (end-time uint) (date (string-ascii 10)))
  (let (
    (sitter tx-sender)
    (slot-id (var-get next-slot-id))
  )
    (asserts! (is-some (map-get? babysitters { sitter: sitter })) ERR-NOT-FOUND)
    (asserts! (< start-time end-time) ERR-INVALID-RATE)
    (map-set availability-slots
      { sitter: sitter, slot-id: slot-id }
      {
        start-time: start-time,
        end-time: end-time,
        date: date,
        booked: false
      }
    )
    (var-set next-slot-id (+ slot-id u1))
    (ok slot-id)
  )
)

;; Book availability slot
(define-public (book-slot (sitter principal) (slot-id uint))
  (match (map-get? availability-slots { sitter: sitter, slot-id: slot-id })
    slot-data
    (if (get booked slot-data)
      ERR-ALREADY-EXISTS
      (ok (map-set availability-slots
        { sitter: sitter, slot-id: slot-id }
        (merge slot-data { booked: true })
      ))
    )
    ERR-NOT-FOUND
  )
)

;; Update hourly rate
(define-public (update-rate (new-rate uint))
  (let ((sitter tx-sender))
    (asserts! (> new-rate u0) ERR-INVALID-RATE)
    (match (map-get? babysitters { sitter: sitter })
      sitter-data
      (ok (map-set babysitters
        { sitter: sitter }
        (merge sitter-data { hourly-rate: new-rate })
      ))
      ERR-NOT-FOUND
    )
  )
)

;; Read functions
(define-read-only (get-sitter-info (sitter principal))
  (map-get? babysitters { sitter: sitter })
)

(define-read-only (get-availability-slot (sitter principal) (slot-id uint))
  (map-get? availability-slots { sitter: sitter, slot-id: slot-id })
)

(define-read-only (is-sitter-available (sitter principal))
  (match (map-get? babysitters { sitter: sitter })
    sitter-data (get available sitter-data)
    false
  )
)
