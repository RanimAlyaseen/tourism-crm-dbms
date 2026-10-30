# Final engineering quality gate

## Scope

This review independently re-read the final schema, functions, triggers, views,
seed data, test runners, README, ERD, and publication inventory. Verification
used a new isolated MySQL 8.0.44 data directory and a dedicated localhost port;
the persistent MySQL service was not used.

## Defects found and corrected

### Expected-failure tests accepted unrelated errors

The earlier runner treated any non-zero MySQL exit code as a successful negative
test. It now requires the exact intended trigger message or constraint name.
Post-failure checks confirm that fixtures remain unchanged.

### ERD cardinalities were too strong

The earlier Mermaid diagram showed optional agent and exchange-rate references
as mandatory and showed a derived Customer-to-Review relationship as a direct
relationship. The final ERD now reflects the nullable foreign keys and the
actual composite Review-to-Booking constraint.

### Connection guidance was ambiguous

The test runner intentionally accepts no plaintext password. The README now
states that direct host/user parameters are for a passwordless isolated test
instance and that password-protected local servers should use a MySQL login
path.

### Edge-case coverage was incomplete

Tests were added for zero and negative amounts, nullable and duplicate payment
references, payment reassignment, invalid AppUser agent mapping, explicit
rollback-state verification, and a new payment on a cancelled booking.

### Concurrency behavior was unproven

A controlled two-session test now demonstrates the booking-row lock. One
payment commits; the competing payment waits and is then rejected using the
newly committed balance. The first draft of this test used a collation-sensitive
`CONCAT` assertion; that harness-only issue was corrected before the final pass.

### Booking totals could be reduced below recorded payments

The final patch reproduced a direct reduction that left booking 1 with a
negative remaining balance. A booking-level trigger now rejects totals below
the authoritative paid amount and recalculates payment status after valid total
changes. A regression test verifies both the error message and unchanged state.

### A stale payment snapshot could bypass overpayment validation

The prior locking read serialized on `Booking`, but its separate nonlocking
payment aggregate could still read an older `REPEATABLE READ` snapshot. The
final patch replaces that validation input with `Booking.paid_amount_try`, which
payment triggers maintain while holding the same booking-row lock. The original
race and a deliberately stale-snapshot scenario now both pass.

## Final result

- Clean installation: PASS
- Positive and rollback checks: 21 PASS
- Twelve intended-error negative checks: PASS
- Post-negative state verification: PASS
- Controlled insert/insert concurrency test: PASS
- Controlled stale-snapshot concurrency test: PASS
- Documentation-link validation: PASS
- Publication security scan: PASS

See [verification-results.md](verification-results.md) for detailed observed
results and limitations.
