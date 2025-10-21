;; title: ForexBill
;; version: 1.0.0
;; summary: International invoice system with automated currency conversion and hedging
;; description: ForexBill enables businesses to create, manage, and settle international invoices
;;              with built-in currency conversion rates and optional hedging mechanisms.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVOICE-NOT-FOUND (err u101))
(define-constant ERR-INVOICE-ALREADY-PAID (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INVALID-RATE (err u104))
(define-constant ERR-CURRENCY-NOT-SUPPORTED (err u105))
(define-constant ERR-HEDGE-NOT-FOUND (err u106))
(define-constant ERR-HEDGE-ALREADY-SETTLED (err u107))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u108))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data variables
(define-data-var invoice-nonce uint u0)
(define-data-var hedge-nonce uint u0)

;; Currency codes (using simple identifiers for common currencies)
(define-constant CURRENCY-USD u1)
(define-constant CURRENCY-EUR u2)
(define-constant CURRENCY-GBP u3)
(define-constant CURRENCY-JPY u4)
(define-constant CURRENCY-STX u5)

;; Invoice status
(define-constant STATUS-PENDING u0)
(define-constant STATUS-PAID u1)
(define-constant STATUS-CANCELLED u2)

;; Hedge status
(define-constant HEDGE-ACTIVE u0)
(define-constant HEDGE-SETTLED u1)
(define-constant HEDGE-EXPIRED u2)

;; Data maps

;; Invoice storage: invoice-id -> invoice details
(define-map invoices
  { invoice-id: uint }
  {
    issuer: principal,
    recipient: principal,
    amount: uint,
    currency: uint,
    converted-amount: uint,
    target-currency: uint,
    exchange-rate: uint,  ;; Rate multiplied by 1000000 for precision
    due-date: uint,
    status: uint,
    created-at: uint,
    paid-at: (optional uint),
    has-hedge: bool
  }
)

;; Exchange rates: currency-pair -> rate
;; Key format: from-currency, to-currency
(define-map exchange-rates
  { from-currency: uint, to-currency: uint }
  { rate: uint, updated-at: uint }  ;; Rate multiplied by 1000000 for precision
)

;; Hedging positions: hedge-id -> hedge details
(define-map hedges
  { hedge-id: uint }
  {
    invoice-id: uint,
    owner: principal,
    currency-from: uint,
    currency-to: uint,
    locked-rate: uint,
    amount: uint,
    expiry: uint,
    status: uint,
    created-at: uint
  }
)

;; User invoice tracking
(define-map user-invoices
  { user: principal, invoice-id: uint }
  { exists: bool }
)

;; Public functions

;; Initialize exchange rates (only owner can call)
(define-public (set-exchange-rate (from-currency uint) (to-currency uint) (rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> rate u0) ERR-INVALID-RATE)
    (asserts! (is-valid-currency from-currency) ERR-CURRENCY-NOT-SUPPORTED)
    (asserts! (is-valid-currency to-currency) ERR-CURRENCY-NOT-SUPPORTED)
    (ok (map-set exchange-rates
      { from-currency: from-currency, to-currency: to-currency }
      { rate: rate, updated-at: stacks-block-height }
    ))
  )
)

;; Create an invoice with automatic currency conversion
(define-public (create-invoice
  (recipient principal)
  (amount uint)
  (currency uint)
  (target-currency uint)
  (due-date uint))
  (let
    (
      (invoice-id (+ (var-get invoice-nonce) u1))
      (exchange-rate (unwrap! (get-exchange-rate currency target-currency) ERR-INVALID-RATE))
      (converted-amount (calculate-converted-amount amount exchange-rate))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-currency currency) ERR-CURRENCY-NOT-SUPPORTED)
    (asserts! (is-valid-currency target-currency) ERR-CURRENCY-NOT-SUPPORTED)

    (map-set invoices
      { invoice-id: invoice-id }
      {
        issuer: tx-sender,
        recipient: recipient,
        amount: amount,
        currency: currency,
        converted-amount: converted-amount,
        target-currency: target-currency,
        exchange-rate: exchange-rate,
        due-date: due-date,
        status: STATUS-PENDING,
        created-at: stacks-block-height,
        paid-at: none,
        has-hedge: false
      }
    )

    ;; Track invoice for both issuer and recipient
    (map-set user-invoices { user: tx-sender, invoice-id: invoice-id } { exists: true })
    (map-set user-invoices { user: recipient, invoice-id: invoice-id } { exists: true })

    (var-set invoice-nonce invoice-id)
    (ok invoice-id)
  )
)

;; Pay an invoice
(define-public (pay-invoice (invoice-id uint) (payment-amount uint))
  (let
    (
      (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get recipient invoice)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status invoice) STATUS-PENDING) ERR-INVOICE-ALREADY-PAID)
    (asserts! (>= payment-amount (get converted-amount invoice)) ERR-INSUFFICIENT-PAYMENT)

    (map-set invoices
      { invoice-id: invoice-id }
      (merge invoice {
        status: STATUS-PAID,
        paid-at: (some stacks-block-height)
      })
    )

    (ok true)
  )
)

;; Create a hedge position for an invoice
(define-public (create-hedge (invoice-id uint) (expiry uint))
  (let
    (
      (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
      (hedge-id (+ (var-get hedge-nonce) u1))
      (current-rate (unwrap! (get-exchange-rate (get currency invoice) (get target-currency invoice)) ERR-INVALID-RATE))
    )
    (asserts! (or (is-eq tx-sender (get issuer invoice)) (is-eq tx-sender (get recipient invoice))) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status invoice) STATUS-PENDING) ERR-INVOICE-ALREADY-PAID)

    (map-set hedges
      { hedge-id: hedge-id }
      {
        invoice-id: invoice-id,
        owner: tx-sender,
        currency-from: (get currency invoice),
        currency-to: (get target-currency invoice),
        locked-rate: current-rate,
        amount: (get amount invoice),
        expiry: expiry,
        status: HEDGE-ACTIVE,
        created-at: stacks-block-height
      }
    )

    (map-set invoices
      { invoice-id: invoice-id }
      (merge invoice { has-hedge: true })
    )

    (var-set hedge-nonce hedge-id)
    (ok hedge-id)
  )
)

;; Settle a hedge position
(define-public (settle-hedge (hedge-id uint))
  (let
    (
      (hedge (unwrap! (map-get? hedges { hedge-id: hedge-id }) ERR-HEDGE-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get owner hedge)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status hedge) HEDGE-ACTIVE) ERR-HEDGE-ALREADY-SETTLED)

    (map-set hedges
      { hedge-id: hedge-id }
      (merge hedge { status: HEDGE-SETTLED })
    )

    (ok true)
  )
)

;; Cancel an invoice (only issuer can cancel)
(define-public (cancel-invoice (invoice-id uint))
  (let
    (
      (invoice (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get issuer invoice)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status invoice) STATUS-PENDING) ERR-INVOICE-ALREADY-PAID)

    (map-set invoices
      { invoice-id: invoice-id }
      (merge invoice { status: STATUS-CANCELLED })
    )

    (ok true)
  )
)

;; Read-only functions

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
  (map-get? invoices { invoice-id: invoice-id })
)

;; Get exchange rate between two currencies
(define-read-only (get-exchange-rate (from-currency uint) (to-currency uint))
  (match (map-get? exchange-rates { from-currency: from-currency, to-currency: to-currency })
    rate-info (some (get rate rate-info))
    none
  )
)

;; Get hedge details
(define-read-only (get-hedge (hedge-id uint))
  (map-get? hedges { hedge-id: hedge-id })
)

;; Check if user has access to invoice
(define-read-only (has-invoice-access (user principal) (invoice-id uint))
  (default-to false (get exists (map-get? user-invoices { user: user, invoice-id: invoice-id })))
)

;; Get current invoice nonce
(define-read-only (get-invoice-nonce)
  (ok (var-get invoice-nonce))
)

;; Get current hedge nonce
(define-read-only (get-hedge-nonce)
  (ok (var-get hedge-nonce))
)

;; Calculate converted amount with potential savings from hedge
(define-read-only (calculate-payment-with-hedge (invoice-id uint) (hedge-id uint))
  (match (map-get? invoices { invoice-id: invoice-id })
    invoice (match (map-get? hedges { hedge-id: hedge-id })
      hedge (if (is-eq (get invoice-id hedge) invoice-id)
        (ok (calculate-converted-amount (get amount invoice) (get locked-rate hedge)))
        ERR-HEDGE-NOT-FOUND
      )
      ERR-HEDGE-NOT-FOUND
    )
    ERR-INVOICE-NOT-FOUND
  )
)

;; Private functions

;; Calculate converted amount using exchange rate
(define-private (calculate-converted-amount (amount uint) (rate uint))
  (/ (* amount rate) u1000000)
)

;; Validate currency code
(define-private (is-valid-currency (currency uint))
  (or
    (is-eq currency CURRENCY-USD)
    (or (is-eq currency CURRENCY-EUR)
    (or (is-eq currency CURRENCY-GBP)
    (or (is-eq currency CURRENCY-JPY)
        (is-eq currency CURRENCY-STX))))
  )
)
