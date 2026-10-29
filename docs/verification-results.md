# Verification results

## Environment

- Date: 2026-10-30
- Server: MySQL Community Server 8.0.44 for Win64
- Client: MySQL 8.0.44
- Isolation: temporary local data directory and dedicated TCP port `33307`
- Credentials: temporary empty-password root account bound to localhost only
- Persistent `MySQL80` service: not used or modified
- Docker: installed but its daemon was unavailable; no Docker result is claimed

The isolated server and both databases were disposable. The original university
source was tested before any portfolio SQL was installed.

## Original baseline

The untouched canonical script executed successfully and created nine tables,
three views, two functions, and two triggers. Detailed baseline successes and
confirmed defects are recorded in [original-baseline.md](original-baseline.md).

## Portfolio clean installation

Command executed from the repository root:

```powershell
./tests/run-tests.ps1 `
  -MySqlPath 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe' `
  -HostName 127.0.0.1 `
  -Port 33307 `
  -User root
```

The runner invoked `sql/install.sql`. Installation completed with exit code 0.

## Positive checks

| Check | Result |
|---|---|
| Nine base tables | PASS |
| Three views | PASS |
| Two functions | PASS |
| Five payment triggers | PASS |
| No seeded credentials | PASS |
| Seed payment-status synchronization | PASS |
| Cancelled lifecycle preserved | PASS |
| Balance functions | PASS |
| Monthly view exposes month | PASS |
| Insert recalculates payment status | PASS |
| Update recalculates payment status | PASS |
| Delete recalculates payment status | PASS |
| Null payment reference is accepted | PASS |
| Valid transaction rollback restores state | PASS |
| New payment preserves cancelled lifecycle | PASS |
| Cancelled-booking test rollback restores state | PASS |

## Expected-failure checks

| Invalid operation | Result | Enforcement |
|---|---|---|
| Insert payment above remaining balance | Rejected | `trg_prevent_overpayment` |
| Increase existing payment above remaining balance | Rejected | `trg_validate_payment_update` |
| Zero payment | Rejected | Positive-amount trigger rule |
| Negative payment | Rejected | Positive-amount trigger rule |
| Payment for nonexistent booking | Rejected | `fk_payment_booking` |
| Review naming a customer who does not own the booking | Rejected | `fk_review_booking_customer` |
| USD payment against TRY booking total | Rejected | Payment trigger and `chk_payment_currency` |
| Rating of 6 | Rejected | `chk_review_rating` |
| Duplicate non-null payment reference | Rejected | `uq_payment_reference` |
| Reassign existing payment to another booking | Rejected | Immutable-booking update trigger rule |
| Agent user without an agent | Rejected | `chk_app_user_agent_mapping` |

Every expected-failure test now asserts the intended constraint name or trigger
message. A different SQL error no longer counts as a pass. The runner then
verifies that payment totals, reviews, application users, and the updated seed
payment are unchanged.

## Controlled concurrency result

`tests/run-concurrency-test.ps1` opened two separate MySQL client sessions against
booking 4, whose starting balance was TRY 19,400.00:

1. Session A inserted TRY 12,000.00 inside an uncommitted transaction and held
   the booking-row lock for five seconds.
2. Session B attempted a competing TRY 12,000.00 payment while Session A held
   the lock.
3. Session B waited **4,881 ms**, then re-evaluated the committed balance and was
   rejected with the expected overpayment trigger message.
4. Exactly one payment remained, totaling TRY 12,000.00; the remaining balance
   was TRY 7,400.00 and status was `Partially Paid`.
5. The concurrency runner restored the clean seed database after verification.

Result: **PASS**. Competing inserts did not bypass the balance constraint in the
tested MySQL 8.0.44 configuration.

## Reset-scope and schema-introspection checks

A separate sentinel database and marker row were created inside the disposable
server before rerunning `sql/install.sql`. The marker survived unchanged, proving
that the installer dropped only `tourism_crm`. The sentinel was removed after
the check.

`information_schema` inspection confirmed eight foreign-key constraints:

- `Lead.agent_id` → `Agent.agent_id`
- Four `Booking` references to `Customer`, `Agent`, `Package`, and
  `ExchangeRate`
- `Payment.booking_id` → `Booking.booking_id`
- Composite `Review(booking_id, customer_id)` →
  `Booking(booking_id, customer_id)`
- `AppUser.agent_id` → `Agent.agent_id`

The inspected view columns matched the README and data dictionary. Re-executing
`sql/06_examples.sql` reproduced every value in `examples/verified-output.md`.

## Verified reporting output

- Six synthetic bookings were returned by `v_booking_balance`.
- Booking 1 showed `15900.00` paid and `0.00` remaining.
- Booking 4 showed `0.00` paid and `19400.00` remaining.
- The monthly view returned `2025-02-01`, five paid bookings, six payments, and
  `52300.00` TRY received.
- The cancelled fixture retained lifecycle `Cancelled` and independently showed
  payment state `Partially Paid`.

The complete compact example output is in
[examples/verified-output.md](../examples/verified-output.md).

## Remaining test limitations

- Tests use a small synthetic fixture rather than production volume.
- No long-running concurrency stress test was performed.
- The concurrency result covers one controlled insert/insert race, not every
  possible workload or failure mode.
- No application integration exists to test.
- Refunds and multi-currency settlement are deliberately outside scope.
- Only MySQL 8.0.44 was executed; other supported 8.0.x releases were not
  independently tested.
