# University submission versus portfolio edition

## Preserved

- The nine original domain tables.
- Customer, agent, package, exchange-rate, lead, booking, payment, review, and
  application-user concepts.
- Three reporting-view concepts.
- The two payment-balance functions.
- Insert-time overpayment prevention.
- Insert-time payment-status synchronization.
- MySQL as the target database.

## Corrected or strengthened

| Area | Portfolio change |
|---|---|
| Installation | Split the monolithic script into dependency-ordered files with one documented entry point |
| Character support | Explicit `utf8mb4` database character set and collation |
| Monetary precision | Expanded amounts to `DECIMAL(12,2)` and exchange rates to six decimal places |
| Constraints | Added meaningful checks for dates, counts, prices, ratings, statuses, flags, rates, and currency |
| Foreign keys | Named constraints and made update/delete behavior explicit |
| Review integrity | Added a composite booking/customer foreign key and one-review-per-booking rule |
| Payment states | Separated booking lifecycle from derived payment status |
| Payment updates | Added overpayment validation for updates and made `booking_id` immutable |
| Payment deletion | Added payment-status recalculation after deletion |
| Concurrency | Uses the locked booking row and its paid accumulator, avoiding stale payment aggregates |
| Booking totals | Rejects total reductions below recorded payments and recalculates payment status after valid changes |
| Currency | Enforces TRY because the booking total is explicitly TRY-denominated |
| Monthly reporting | Reports payment-derived cash revenue and includes the month in output |
| Agent reporting | Distinguishes total bookings from non-cancelled booking value |
| Functions | Corrected data-reading functions from `DETERMINISTIC` to `NOT DETERMINISTIC` |
| Seed data | Replaced realistic personal-looking rows with explicit synthetic fixtures |
| Credentials | Removed all seeded `AppUser` credentials and SQL-side SHA-256 calls |
| ERD | Replaced the unrelated bookstore diagram with a schema-derived Mermaid ERD |
| Testing | Added intended-error assertions, rollback checks, booking-total regression coverage, and two controlled concurrency scenarios |

## Intentionally not added

- Stored procedures. None existed in the canonical implementation, and adding
  one is not necessary for the corrected design.
- A web application or API.
- Refund, chargeback, or cancellation-settlement rules.
- Foreign-currency payment conversion.
- Automated lead assignment or conversion.
- Interaction/task history.
- Production authentication.
