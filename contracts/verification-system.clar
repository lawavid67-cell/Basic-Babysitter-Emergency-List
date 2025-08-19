;; Babysitter Verification System
;; Basic background check and reference management

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-NOT-FOUND (err u201))
(define-constant ERR-ALREADY-VERIFIED (err u202))

;; Admin principals (for verification approval)
(define-data-var contract-admin principal tx-sender)

;; Verification data
(define-map verification-requests
  { sitter: principal }
  {
    submitted-at: uint,
    documents-hash: (string-ascii 64),
    status: (string-ascii 20),
    admin-notes: (string-ascii 200)
  }
)

(define-map references
  { sitter: principal, ref-id: uint }
  {
    name: (string-ascii 50),
    phone: (string-ascii 20),
    relationship: (string-ascii 30),
    verified: bool
  }
)

(define-data-var next-ref-id uint u1)

;; Submit verification request
(define-public (submit-verification (documents-hash (string-ascii 64)))
  (let ((sitter tx-sender))
    (ok (map-set verification-requests
      { sitter: sitter }
      {
        submitted-at: stacks-block-height,
        documents-hash: documents-hash,
        status: "pending",
        admin-notes: ""
      }
    ))
  )
)

;; Add reference
(define-public (add-reference (name (string-ascii 50)) (phone (string-ascii 20)) (relationship (string-ascii 30)))
  (let (
    (sitter tx-sender)
    (ref-id (var-get next-ref-id))
  )
    (map-set references
      { sitter: sitter, ref-id: ref-id }
      {
        name: name,
        phone: phone,
        relationship: relationship,
        verified: false
      }
    )
    (var-set next-ref-id (+ ref-id u1))
    (ok ref-id)
  )
)

;; Admin functions
(define-public (approve-verification (sitter principal) (notes (string-ascii 200)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (match (map-get? verification-requests { sitter: sitter })
      req-data
      (ok (map-set verification-requests
        { sitter: sitter }
        (merge req-data { status: "approved", admin-notes: notes })
      ))
      ERR-NOT-FOUND
    )
  )
)

(define-public (reject-verification (sitter principal) (notes (string-ascii 200)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (match (map-get? verification-requests { sitter: sitter })
      req-data
      (ok (map-set verification-requests
        { sitter: sitter }
        (merge req-data { status: "rejected", admin-notes: notes })
      ))
      ERR-NOT-FOUND
    )
  )
)

(define-public (verify-reference (sitter principal) (ref-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (match (map-get? references { sitter: sitter, ref-id: ref-id })
      ref-data
      (ok (map-set references
        { sitter: sitter, ref-id: ref-id }
        (merge ref-data { verified: true })
      ))
      ERR-NOT-FOUND
    )
  )
)

;; Read functions
(define-read-only (get-verification-status (sitter principal))
  (map-get? verification-requests { sitter: sitter })
)

(define-read-only (get-reference (sitter principal) (ref-id uint))
  (map-get? references { sitter: sitter, ref-id: ref-id })
)

(define-read-only (get-admin)
  (var-get contract-admin)
)
