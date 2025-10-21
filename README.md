# ForexBill

An international invoice system with automated currency conversion and hedging options built on the Stacks blockchain using Clarity smart contracts.

## Overview

ForexBill enables businesses to create, manage, and settle international invoices with built-in currency conversion rates and optional hedging mechanisms. The smart contract automatically handles multi-currency transactions and provides protection against exchange rate volatility through a hedge position system.

## Features

### Multi-Currency Support
- Support for five major currencies: USD, EUR, GBP, JPY, and STX
- Automated currency conversion using exchange rates
- High-precision rate calculations (6 decimal places)
- Owner-managed exchange rate updates

### Invoice Management
- Create invoices with automatic currency conversion
- Track invoice lifecycle: Pending, Paid, Cancelled
- Secure payment validation and processing
- Dual-party tracking for issuers and recipients
- Due date management
- Automatic converted amount calculation

### Hedging Mechanism
- Lock exchange rates to protect against currency volatility
- Create hedge positions for pending invoices
- Available to both invoice issuers and recipients
- Independent hedge settlement
- Expiry-based hedge management
- Calculate payment amounts using hedged rates

### Security Features
- Role-based access control for all operations
- Owner-only exchange rate management
- Authorization checks for payments and cancellations
- Input validation for amounts, rates, and currencies
- Protection against double-payment
- User-based invoice access control

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3

### Supported Currencies
- `CURRENCY-USD` (u1): United States Dollar
- `CURRENCY-EUR` (u2): Euro
- `CURRENCY-GBP` (u3): British Pound Sterling
- `CURRENCY-JPY` (u4): Japanese Yen
- `CURRENCY-STX` (u5): Stacks Token

### Invoice Status Types
- `STATUS-PENDING` (u0): Invoice awaiting payment
- `STATUS-PAID` (u1): Invoice successfully paid
- `STATUS-CANCELLED` (u2): Invoice cancelled by issuer

### Hedge Status Types
- `HEDGE-ACTIVE` (u0): Hedge position is active
- `HEDGE-SETTLED` (u1): Hedge position settled
- `HEDGE-EXPIRED` (u2): Hedge position expired

### Exchange Rate Precision
All exchange rates are stored with 6 decimal places of precision by multiplying the actual rate by 1,000,000. For example:
- 1 USD = 2.5 STX is stored as 2500000
- 1 EUR = 1.08 USD is stored as 1080000

## Installation

### Prerequisites
- Node.js v16 or higher
- Clarinet v2.0 or higher
- Stacks CLI (optional, for deployment)

### Setup Instructions

1. Clone the repository:
```bash
git clone <repository-url>
cd ForexBill
```

2. Install dependencies:
```bash
cd ForexBill_contract
npm install
```

3. Verify the contract compiles:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

6. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Setting Exchange Rates (Contract Owner Only)

```clarity
;; Set USD to STX exchange rate: 1 USD = 2.5 STX
(contract-call? .ForexBill set-exchange-rate u1 u5 u2500000)

;; Set EUR to USD exchange rate: 1 EUR = 1.08 USD
(contract-call? .ForexBill set-exchange-rate u2 u1 u1080000)

;; Set GBP to STX exchange rate: 1 GBP = 3.2 STX
(contract-call? .ForexBill set-exchange-rate u3 u5 u3200000)
```

### Creating an Invoice

```clarity
;; Create a 1000 USD invoice payable in STX
;; Parameters: recipient, amount, currency, target-currency, due-date
(contract-call? .ForexBill create-invoice
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
  u1000000      ;; 1000 USD (in micro-units)
  u1            ;; USD
  u5            ;; STX
  u1000)        ;; Due at block height 1000

;; Returns: (ok u1) where u1 is the invoice ID
```

### Viewing an Invoice

```clarity
;; Get invoice details by ID
(contract-call? .ForexBill get-invoice u1)

;; Returns invoice data including:
;; - issuer: principal
;; - recipient: principal
;; - amount: uint
;; - currency: uint
;; - converted-amount: uint
;; - target-currency: uint
;; - exchange-rate: uint
;; - due-date: uint
;; - status: uint
;; - created-at: uint
;; - paid-at: (optional uint)
;; - has-hedge: bool
```

### Creating a Hedge Position

```clarity
;; Create hedge to lock current exchange rate for invoice #1
;; Parameters: invoice-id, expiry (block height)
(contract-call? .ForexBill create-hedge u1 u2000)

;; Returns: (ok u1) where u1 is the hedge ID
```

### Calculating Payment with Hedge

```clarity
;; Calculate payment amount using hedged rate
(contract-call? .ForexBill calculate-payment-with-hedge u1 u1)

;; Returns: (ok uint) converted amount using locked rate
```

### Paying an Invoice

```clarity
;; Pay invoice #1 with 2500 STX (recipient only)
;; Parameters: invoice-id, payment-amount
(contract-call? .ForexBill pay-invoice u1 u2500000)

;; Returns: (ok true) on successful payment
```

### Settling a Hedge

```clarity
;; Settle hedge position #1 (hedge owner only)
(contract-call? .ForexBill settle-hedge u1)

;; Returns: (ok true) on successful settlement
```

### Cancelling an Invoice

```clarity
;; Cancel invoice #1 (issuer only, must be pending)
(contract-call? .ForexBill cancel-invoice u1)

;; Returns: (ok true) on successful cancellation
```

### Checking Invoice Access

```clarity
;; Check if user has access to invoice
(contract-call? .ForexBill has-invoice-access
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
  u1)

;; Returns: true or false
```

## Contract Functions Documentation

### Public Functions

#### set-exchange-rate
```clarity
(define-public (set-exchange-rate
  (from-currency uint)
  (to-currency uint)
  (rate uint)))
```
**Description**: Sets or updates the exchange rate between two currencies.
**Authorization**: Contract owner only
**Parameters**:
- `from-currency`: Source currency code (u1-u5)
- `to-currency`: Target currency code (u1-u5)
- `rate`: Exchange rate multiplied by 1,000,000
**Returns**: `(ok bool)` on success
**Errors**:
- ERR-NOT-AUTHORIZED (u100): Caller is not contract owner
- ERR-INVALID-RATE (u104): Rate is zero
- ERR-CURRENCY-NOT-SUPPORTED (u105): Invalid currency code

#### create-invoice
```clarity
(define-public (create-invoice
  (recipient principal)
  (amount uint)
  (currency uint)
  (target-currency uint)
  (due-date uint)))
```
**Description**: Creates a new invoice with automatic currency conversion.
**Authorization**: Any user can create invoices
**Parameters**:
- `recipient`: Principal who will pay the invoice
- `amount`: Invoice amount in source currency
- `currency`: Source currency code
- `target-currency`: Currency for payment
- `due-date`: Block height when payment is due
**Returns**: `(ok uint)` invoice ID on success
**Errors**:
- ERR-INVALID-AMOUNT (u103): Amount is zero
- ERR-CURRENCY-NOT-SUPPORTED (u105): Invalid currency code
- ERR-INVALID-RATE (u104): Exchange rate not set

#### pay-invoice
```clarity
(define-public (pay-invoice
  (invoice-id uint)
  (payment-amount uint)))
```
**Description**: Pays an invoice and marks it as paid.
**Authorization**: Invoice recipient only
**Parameters**:
- `invoice-id`: ID of invoice to pay
- `payment-amount`: Amount being paid in target currency
**Returns**: `(ok bool)` on success
**Errors**:
- ERR-INVOICE-NOT-FOUND (u101): Invoice does not exist
- ERR-NOT-AUTHORIZED (u100): Caller is not recipient
- ERR-INVOICE-ALREADY-PAID (u102): Invoice already paid or cancelled
- ERR-INSUFFICIENT-PAYMENT (u108): Payment less than converted amount

#### create-hedge
```clarity
(define-public (create-hedge
  (invoice-id uint)
  (expiry uint)))
```
**Description**: Creates a hedge position to lock the current exchange rate for an invoice.
**Authorization**: Invoice issuer or recipient
**Parameters**:
- `invoice-id`: ID of invoice to hedge
- `expiry`: Block height when hedge expires
**Returns**: `(ok uint)` hedge ID on success
**Errors**:
- ERR-INVOICE-NOT-FOUND (u101): Invoice does not exist
- ERR-NOT-AUTHORIZED (u100): Caller not issuer or recipient
- ERR-INVOICE-ALREADY-PAID (u102): Cannot hedge paid invoice
- ERR-INVALID-RATE (u104): Exchange rate not available

#### settle-hedge
```clarity
(define-public (settle-hedge
  (hedge-id uint)))
```
**Description**: Settles an active hedge position.
**Authorization**: Hedge owner only
**Parameters**:
- `hedge-id`: ID of hedge to settle
**Returns**: `(ok bool)` on success
**Errors**:
- ERR-HEDGE-NOT-FOUND (u106): Hedge does not exist
- ERR-NOT-AUTHORIZED (u100): Caller is not hedge owner
- ERR-HEDGE-ALREADY-SETTLED (u107): Hedge already settled

#### cancel-invoice
```clarity
(define-public (cancel-invoice
  (invoice-id uint)))
```
**Description**: Cancels a pending invoice.
**Authorization**: Invoice issuer only
**Parameters**:
- `invoice-id`: ID of invoice to cancel
**Returns**: `(ok bool)` on success
**Errors**:
- ERR-INVOICE-NOT-FOUND (u101): Invoice does not exist
- ERR-NOT-AUTHORIZED (u100): Caller is not issuer
- ERR-INVOICE-ALREADY-PAID (u102): Cannot cancel paid invoice

### Read-Only Functions

#### get-invoice
```clarity
(define-read-only (get-invoice
  (invoice-id uint)))
```
**Description**: Retrieves complete invoice details.
**Returns**: `(optional invoice-data)` or none

#### get-exchange-rate
```clarity
(define-read-only (get-exchange-rate
  (from-currency uint)
  (to-currency uint)))
```
**Description**: Gets the current exchange rate between two currencies.
**Returns**: `(optional uint)` rate or none

#### get-hedge
```clarity
(define-read-only (get-hedge
  (hedge-id uint)))
```
**Description**: Retrieves complete hedge position details.
**Returns**: `(optional hedge-data)` or none

#### has-invoice-access
```clarity
(define-read-only (has-invoice-access
  (user principal)
  (invoice-id uint)))
```
**Description**: Checks if a user has access to view an invoice.
**Returns**: `bool` true if user is issuer or recipient

#### get-invoice-nonce
```clarity
(define-read-only (get-invoice-nonce))
```
**Description**: Gets the current invoice counter.
**Returns**: `(ok uint)` current invoice nonce

#### get-hedge-nonce
```clarity
(define-read-only (get-hedge-nonce))
```
**Description**: Gets the current hedge counter.
**Returns**: `(ok uint)` current hedge nonce

#### calculate-payment-with-hedge
```clarity
(define-read-only (calculate-payment-with-hedge
  (invoice-id uint)
  (hedge-id uint)))
```
**Description**: Calculates payment amount using hedged exchange rate.
**Returns**: `(ok uint)` converted amount using locked rate
**Errors**:
- ERR-INVOICE-NOT-FOUND (u101): Invoice does not exist
- ERR-HEDGE-NOT-FOUND (u106): Hedge does not exist or doesn't match invoice

## Deployment Guide

### Development Environment (Clarinet)

1. Test the contract locally:
```bash
clarinet console
```

2. Deploy to devnet:
```bash
clarinet integrate
```

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Or use Stacks CLI:
```bash
stacks deploy ForexBill_contract/contracts/ForexBill.clar \
  --network testnet \
  --private-key <your-private-key>
```

### Mainnet Deployment

1. Thoroughly test on testnet first

2. Audit the contract for security vulnerabilities

3. Configure mainnet settings in `Clarinet.toml`

4. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

5. Initialize exchange rates immediately after deployment:
```bash
stacks contract-call <contract-address> ForexBill set-exchange-rate \
  u1 u5 u2500000 \
  --network mainnet \
  --private-key <owner-private-key>
```

### Post-Deployment Steps

1. Set initial exchange rates for all currency pairs you plan to support
2. Test with small transactions first
3. Monitor contract activity and gas costs
4. Set up automated exchange rate updates if needed
5. Document the deployed contract address
6. Verify contract on Stacks Explorer

## Security Notes

### Authorization and Access Control

- **Owner Privileges**: Only the contract owner (deployer) can set exchange rates. This centralized control point should be carefully managed and consider using a multi-sig wallet.

- **Invoice Authorization**:
  - Only invoice recipients can pay invoices
  - Only invoice issuers can cancel invoices
  - Both issuers and recipients can create hedges

- **Data Privacy**: Invoice and hedge data are publicly readable on the blockchain. Do not include sensitive business information in on-chain data.

### Input Validation

- All amounts must be greater than zero
- Currency codes must be valid (u1-u5)
- Exchange rates must be set before creating invoices
- Payment amounts are validated against converted amounts

### State Management

- **Double-Payment Prevention**: Invoices cannot be paid twice due to status checks
- **Hedge Safety**: Hedges can only be settled once and only by their owner
- **Nonce Tracking**: Invoice and hedge IDs are sequential and unique

### Known Limitations

1. **Exchange Rate Oracle**: The contract requires manual exchange rate updates by the owner. Consider integrating with a decentralized oracle for production use.

2. **No Token Transfers**: This version tracks invoices and hedges but does not handle actual token transfers. Integrate with SIP-010 fungible tokens for real payments.

3. **Time-Based Logic**: Uses block heights instead of timestamps. Plan due dates and hedge expiries accordingly.

4. **No Partial Payments**: Invoices must be paid in full in a single transaction.

5. **Static Currency List**: Adding new currencies requires contract upgrade.

### Recommended Security Practices

1. **Multi-Signature Wallet**: Use a multi-sig wallet for the contract owner to reduce centralization risks.

2. **Rate Update Frequency**: Establish a regular schedule for updating exchange rates to maintain accuracy.

3. **Emergency Procedures**: Document procedures for handling issues like stuck invoices or incorrect rates.

4. **Audit Trail**: Monitor all transactions and maintain off-chain records for reconciliation.

5. **Testing**: Thoroughly test all functions with various scenarios before mainnet deployment.

6. **Rate Limits**: Consider implementing rate limits or maximum invoice amounts to reduce risk exposure.

7. **Upgrade Path**: Plan for contract upgrades or migration strategies for future improvements.

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller not authorized for this operation |
| u101 | ERR-INVOICE-NOT-FOUND | Invoice with specified ID does not exist |
| u102 | ERR-INVOICE-ALREADY-PAID | Invoice already paid or cancelled |
| u103 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u104 | ERR-INVALID-RATE | Exchange rate invalid or not set |
| u105 | ERR-CURRENCY-NOT-SUPPORTED | Currency code not in supported list |
| u106 | ERR-HEDGE-NOT-FOUND | Hedge with specified ID does not exist |
| u107 | ERR-HEDGE-ALREADY-SETTLED | Hedge already settled |
| u108 | ERR-INSUFFICIENT-PAYMENT | Payment amount less than required |

## Development

### Project Structure

```
ForexBill/
├── ForexBill_contract/
│   ├── contracts/
│   │   └── ForexBill.clar       # Main smart contract
│   ├── tests/                   # Test files
│   ├── package.json             # Node dependencies
│   ├── tsconfig.json            # TypeScript config
│   └── CONTRACT_SUMMARY.md      # Contract summary
├── README.md                    # This file
└── .vscode/                     # VS Code settings
```

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

### Contributing

When contributing to ForexBill:

1. Follow Clarity best practices and style guidelines
2. Add comprehensive tests for new features
3. Update documentation for any API changes
4. Test on devnet before submitting pull requests
5. Include security considerations in your PR description

## License

ISC

## Version History

- **v1.0.0** (Current)
  - Initial release
  - Multi-currency invoice support
  - Hedging mechanism
  - Basic security features

## Support and Contact

For issues, questions, or contributions, please refer to the project repository.
