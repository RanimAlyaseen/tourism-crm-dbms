# Technical decisions and unresolved policy

## Separate lifecycle and payment states

The original `Booking.status` mixed two independent concepts. The portfolio
edition keeps lifecycle state in `status` and introduces derived
`payment_status`. Payment operations can no longer erase a cancellation or
confirmation decision.

## TRY-only payment enforcement

The schema names booking totals `total_price_try`, so comparing an unconverted
USD amount with that value is mathematically invalid. Until an approved
conversion policy defines source rate, rate date, rounding, settlement amount,
and audit fields, the unambiguous safe behavior is to accept TRY only.

`ExchangeRate` is retained as a dated reference snapshot because it belonged to
the original model. It does not silently convert payments.

## Cancellation and refunds remain policy decisions

The synthetic data intentionally includes a cancelled booking with a historical
payment because the original submission did. The database preserves both facts:
the lifecycle remains `Cancelled`, while payment status reports money received.

The following require owner approval before implementation:

- Whether new payments are permitted after cancellation.
- Whether cancellation automatically creates a refund obligation.
- Partial versus full refund rules.
- Whether fees are retained.
- How negative/refund transactions are represented.

No refund behavior was invented in this edition.

## Payment reassignment is prohibited

Changing `Payment.booking_id` after insertion complicates audit history and
requires recalculating two bookings atomically. The portfolio edition treats it
as immutable. An incorrect payment should be reversed under a future approved
accounting policy rather than silently reassigned.

## Authoritative paid-total accumulator

The initial portfolio triggers locked the `Booking` row but calculated prior
payments with a nonlocking `SUM(Payment.amount)`. Under InnoDB `REPEATABLE READ`,
that aggregate could use a snapshot created before a competing payment
committed. Testing also confirmed that adding `FOR UPDATE` to the aggregate is
not a valid trigger fix: MySQL raises error 1442 because the invoking statement
is already using `Payment`.

`Booking.paid_amount_try` is therefore the authoritative current balance input.
Every payment insert, update, or delete locks the booking row, validates against
its current values, and changes the accumulator in the same transaction. The
single booking-row lock serializes competing payments without relying on a
snapshot read of `Payment`. A booking update cannot reduce `total_price_try`
below this accumulator; valid total changes recalculate `payment_status`.

## AppUser is not production authentication

The table is retained to preserve the original nine-entity design, but it is not
seeded. If an application uses it, the application must create an adaptive hash
outside MySQL and provide all other authentication controls. The database alone
does not constitute an authentication system.

## Revenue terminology

`v_monthly_revenue` sums recorded positive payments by payment month. This is
more defensible than summing booking totals by booking date, but it is still an
operational CRM report rather than audited accounting revenue. Refunds, taxes,
fees, accruals, and chargebacks are out of scope.

## Deletion behavior

Foreign keys use `RESTRICT`. CRM history should not disappear through cascading
deletes. Lifecycle/status fields provide a safer archival mechanism until a
formal retention policy exists.
