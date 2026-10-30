# Data dictionary

## Table summary

| Table | Purpose | Important integrity rules |
|---|---|---|
| `Customer` | Customer contact and preference data | Unique nullable email; required name |
| `Agent` | CRM/travel-agent staff records | Unique email; active flag constrained to boolean values |
| `Package` | Tourism package catalogue | Positive duration; non-negative TRY base price |
| `ExchangeRate` | Dated TRY-to-USD reference snapshot | One rate per date; rate must be positive |
| `Lead` | Pre-customer sales leads | Controlled status; optional valid agent assignment |
| `Booking` | Customer/package reservation | Valid references and domains; paid accumulator must remain between zero and total; total cannot fall below recorded payments |
| `Payment` | Positive TRY payment against a booking | Valid booking, positive amount, unique nullable reference, TRY-only, overpayment triggers |
| `Review` | One customer review per booking | Rating 1–5; composite booking/customer ownership foreign key |
| `AppUser` | Demonstration authorization metadata | Unique username; role/agent mapping; no seeded credentials |

## Booking states

### Lifecycle status

| Value | Meaning |
|---|---|
| `Pending` | Booking is awaiting confirmation or another business decision |
| `Confirmed` | Booking has been accepted |
| `Cancelled` | Booking lifecycle is cancelled; refund handling is not modeled |
| `Completed` | Travel has been completed |

### Payment status

| Value | Meaning |
|---|---|
| `Unpaid` | No payment has been recorded |
| `Partially Paid` | Positive payment exists and a balance remains |
| `Paid` | Recorded payments exactly equal the booking total |

Payment status and `paid_amount_try` are derived and maintained by triggers.
Lifecycle status is not automatically changed by payments.

## Monetary conventions

- Fields ending in `_try` are Turkish lira amounts.
- `Payment.amount` is also TRY because `Payment.currency` is constrained to
  `TRY`.
- `ExchangeRate.try_to_usd` is a dated reference snapshot only.
- The database does not convert or settle foreign-currency payments.

## Reporting objects

| Object | Meaning |
|---|---|
| `v_booking_balance` | Booking total, paid amount, remaining amount, lifecycle status, and payment status |
| `v_agent_performance` | Total bookings, non-cancelled bookings, and non-cancelled booking value per agent |
| `v_monthly_revenue` | Positive payments grouped by explicit payment month |
| `fn_total_paid(id)` | Authoritative paid accumulator for one booking |
| `fn_remaining_balance(id)` | Booking total minus its paid accumulator |
