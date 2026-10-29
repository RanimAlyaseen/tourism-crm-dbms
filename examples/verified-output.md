# Verified example output

These results were produced by `sql/06_examples.sql` on a clean MySQL 8.0.44
installation of the portfolio edition.

## Booking balances

| ID | Customer | Total TRY | Paid TRY | Remaining TRY | Booking state | Payment state |
|---:|---|---:|---:|---:|---|---|
| 1 | Demo Customer 01 | 15,900.00 | 15,900.00 | 0.00 | Completed | Paid |
| 2 | Demo Customer 02 | 31,000.00 | 10,000.00 | 21,000.00 | Confirmed | Partially Paid |
| 3 | Demo Customer 03 | 6,400.00 | 6,400.00 | 0.00 | Completed | Paid |
| 4 | Demo Customer 04 | 19,400.00 | 0.00 | 19,400.00 | Pending | Unpaid |
| 5 | Demo Customer 05 | 42,600.00 | 15,000.00 | 27,600.00 | Confirmed | Partially Paid |
| 6 | Demo Customer 06 | 14,400.00 | 5,000.00 | 9,400.00 | Cancelled | Partially Paid |

## Monthly cash revenue

| Revenue month | Paid bookings | Payments | Revenue TRY |
|---|---:|---:|---:|
| 2025-02-01 | 5 | 6 | 52,300.00 |

## Agent activity

| Agent | Total bookings | Active bookings | Active booking value TRY |
|---|---:|---:|---:|
| Demo Agent 01 | 2 | 2 | 58,500.00 |
| Demo Agent 02 | 2 | 1 | 31,000.00 |
| Demo Agent 03 | 1 | 1 | 6,400.00 |
| Demo Agent 04 | 1 | 1 | 19,400.00 |

“Active booking value” excludes cancelled bookings. It is an operational booked
value, not audited accounting revenue.
