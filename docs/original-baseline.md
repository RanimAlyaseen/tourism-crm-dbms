# Original university implementation baseline

## Source identity

- Canonical source name: `crm_tourism_db.sql`
- Source size: 13,764 bytes
- SHA-256:
  `785327259B1C9D34042933F333AAC5891167AF4EDF87C96254E84109E9E3AA93`
- The source was tested without modification.
- Test environment: isolated, disposable MySQL Community Server 8.0.44 on
  localhost. No persistent MySQL database was used.

The original file is not included in the publication set because it contains
realistic personal-looking fixtures and seeded demonstration credential
material.

## Successful baseline behavior

| Check | Observed result |
|---|---|
| Clean execution | Succeeded with exit code 0 |
| Base tables | 9 |
| Seed rows | 10 per core table, 3 `AppUser` rows |
| Views | 3 |
| Functions | 2 |
| Triggers | 2, both limited to payment insertion |
| `fn_total_paid(1)` | `15900.00` |
| `fn_remaining_balance(1)` | `0.00` |
| Foreign-key rejection | Payment for a nonexistent booking was rejected |
| Insert overpayment | Rejected with SQLSTATE `45000` |

## Confirmed defects and limitations

| Test | Observed result |
|---|---|
| Seed payment synchronization | Seed payments were inserted before triggers; fully paid bookings retained `Confirmed` rather than a payment-derived status |
| Payment update | A payment for a `7500.00` booking was increased to `8000.00`; update succeeded and remaining balance became `-500.00` |
| Payment delete | Deleting the test payment left status `Partially Paid` while total paid became `0.00` |
| Cancelled booking | Inserting a payment changed lifecycle status from `Cancelled` to `Partially Paid` |
| Review ownership | A review for booking 1 naming customer 2 was accepted |
| Currency consistency | A USD payment was accepted against a TRY-denominated booking total |
| Monthly revenue view | Returned totals but omitted the grouped month from its output |
| View definitions | `v_booking_balance` was defined, dropped, and recreated redundantly |
| Stored procedures | None present |
| Authentication seed | Unsalted SHA-256 demo password material was embedded in SQL |

The baseline tests used transactions and rollbacks where an operation was
expected to succeed only for diagnostic purposes.
