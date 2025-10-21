# ForexBill Smart Contract

## Overview
ForexBill is a Clarity smart contract for managing international invoices with automated currency conversion and hedging options on the Stacks blockchain.

## Key Features

### 1. **Multi-Currency Support**
- USD (u1), EUR (u2), GBP (u3), JPY (u4), STX (u5)
- Automated exchange rate management
- Precision-based conversion (rates multiplied by 1,000,000)

### 2. **Invoice Management**
- Create invoices with automatic currency conversion
- Track invoice status (Pending, Paid, Cancelled)
- Record issuer, recipient, amounts, and due dates
- Secure payment processing with validation

### 3. **Hedging Mechanism**
- Lock exchange rates to protect against volatility
- Create hedge positions for pending invoices
- Both issuers and recipients can hedge
- Settle hedges independently

## Main Functions

### Public Functions

1. **set-exchange-rate** (owner only)
   - Set or update currency exchange rates
   - Parameters: from-currency, to-currency, rate

2. **create-invoice**
   - Create a new invoice with automatic conversion
   - Parameters: recipient, amount, currency, target-currency, due-date
   - Returns: invoice-id

3. **pay-invoice**
   - Pay an invoice (recipient only)
   - Parameters: invoice-id, payment-amount
   - Validates payment amount against converted amount

4. **create-hedge**
   - Create a hedge position for currency protection
   - Parameters: invoice-id, expiry
   - Locks current exchange rate

5. **settle-hedge**
   - Settle an active hedge position
   - Parameters: hedge-id

6. **cancel-invoice**
   - Cancel a pending invoice (issuer only)
   - Parameters: invoice-id

### Read-Only Functions

- **get-invoice**: Retrieve invoice details
- **get-exchange-rate**: Get current rate between two currencies
- **get-hedge**: Retrieve hedge position details
- **has-invoice-access**: Check user access to invoice
- **get-invoice-nonce**: Get current invoice counter
- **get-hedge-nonce**: Get current hedge counter
- **calculate-payment-with-hedge**: Calculate payment using hedged rate

## Usage Example

```clarity
;; 1. Set exchange rate (contract owner)
(contract-call? .ForexBill set-exchange-rate u1 u5 u2500000) ;; 1 USD = 2.5 STX

;; 2. Create an invoice for 1000 USD -> STX
(contract-call? .ForexBill create-invoice 
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC 
  u1000 
  u1     ;; USD
  u5     ;; STX
  u1000) ;; due date

;; 3. Create a hedge to lock the rate
(contract-call? .ForexBill create-hedge u1 u2000) ;; invoice-id 1, expiry 2000

;; 4. Pay the invoice
(contract-call? .ForexBill pay-invoice u1 u2500000) ;; 2500 STX (1000 * 2.5)
```

## Security Features

- Authorization checks for all critical operations
- Input validation (amounts, currencies, rates)
- Status checks prevent double-payment
- Access control for invoice viewing
- Owner-only rate management

## Error Codes

- u100: Not authorized
- u101: Invoice not found
- u102: Invoice already paid
- u103: Invalid amount
- u104: Invalid rate
- u105: Currency not supported
- u106: Hedge not found
- u107: Hedge already settled
- u108: Insufficient payment

## Contract Status
✅ Compiled successfully with Clarinet
✅ Clarity version 3
✅ Ready for testing and deployment
