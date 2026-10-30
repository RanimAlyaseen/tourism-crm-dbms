# Tourism CRM Database Management System

A reproducible MySQL database for a small tourism CRM. It models customer and
lead management, travel packages, bookings, payments, reviews, agents, exchange
rate snapshots, and application-user metadata.

This repository is a portfolio-engineered edition of a university DBMS project.
It contains the database layer only; it is not a complete CRM web application.

## Project scope

The database supports:

- Customers, leads, agents, and tourism packages.
- Bookings with lifecycle and payment states kept separate.
- TRY-denominated payments with overpayment prevention.
- Customer reviews tied to the customer who owns the booking.
- Reporting views for balances, monthly cash revenue, and agent activity.
- Reusable functions for total paid and remaining balance.
- Publication-safe synthetic demonstration data.

It does **not** provide a web UI, API, email workflow, lead conversion workflow,
refund accounting, multi-currency settlement, or production authentication.

## Architecture

```mermaid
erDiagram
    CUSTOMER ||--o{ BOOKING : makes
    AGENT ||--o{ BOOKING : manages
    PACKAGE ||--o{ BOOKING : selected_for
    EXCHANGE_RATE o|--o{ BOOKING : snapshots
    AGENT o|--o{ LEAD : assigned
    BOOKING ||--o{ PAYMENT : receives
    BOOKING ||--o| REVIEW : has
    AGENT o|--o{ APP_USER : may_map_to

    CUSTOMER {
        int customer_id PK
        varchar full_name
        varchar email UK
        varchar phone
        datetime created_at
    }
    AGENT {
        int agent_id PK
        varchar full_name
        varchar email UK
        varchar branch
        boolean is_active
    }
    PACKAGE {
        int package_id PK
        varchar title
        varchar destination
        smallint duration_days
        decimal base_price_try
    }
    EXCHANGE_RATE {
        int rate_id PK
        date rate_date UK
        decimal try_to_usd
    }
    LEAD {
        int lead_id PK
        int agent_id FK
        varchar full_name
        varchar source
        varchar status
    }
    BOOKING {
        int booking_id PK
        int customer_id FK
        int agent_id FK
        int package_id FK
        int rate_id FK
        decimal total_price_try
        decimal paid_amount_try
        varchar status
        varchar payment_status
    }
    PAYMENT {
        int payment_id PK
        int booking_id FK
        decimal amount
        char currency
        varchar reference UK
    }
    REVIEW {
        int review_id PK
        int booking_id FK, UK
        int customer_id FK
        tinyint rating
    }
    APP_USER {
        int user_id PK
        int agent_id FK
        varchar username UK
        varchar password_hash
        varchar role
    }
```

The review relationship uses a composite foreign key from
`Review(booking_id, customer_id)` to `Booking(booking_id, customer_id)`. This
prevents a review from naming a customer who does not own the booking.

See [the ERD documentation](docs/er-diagram.md) and
[data dictionary](docs/data-dictionary.md) for more detail.

## Database objects

| Object type | Objects |
|---|---|
| Tables | `Customer`, `Agent`, `Package`, `ExchangeRate`, `Lead`, `Booking`, `Payment`, `Review`, `AppUser` |
| Views | `v_agent_performance`, `v_booking_balance`, `v_monthly_revenue` |
| Functions | `fn_total_paid`, `fn_remaining_balance` |
| Triggers | Five payment validation/synchronization triggers and one booking-total guard |
| Stored procedures | None |

### Payment integrity

`Booking.status` represents the booking lifecycle (`Pending`, `Confirmed`,
`Cancelled`, or `Completed`). `Booking.payment_status` independently represents
money received (`Unpaid`, `Partially Paid`, or `Paid`). Separating the two avoids
the original design problem where adding a payment could turn a cancelled
booking into “Partially Paid.”

All booking totals and payments are denominated in TRY. The schema rejects other
payment currencies because no conversion policy is implemented. `ExchangeRate`
stores a rate snapshot for reporting or a future application, but this database
does not perform settlement conversion.

The payment triggers:

1. Reject zero or negative payments.
2. Reject a payment that would exceed the booking balance.
3. Apply the same validation to payment updates.
4. Prevent reassignment of an existing payment to another booking.
5. Recalculate `payment_status` after inserts, updates, and deletions.
6. Lock the booking row during validation to serialize concurrent payments for
   the same booking.

`Booking.paid_amount_try` is the locked, authoritative paid-total accumulator.
Payment triggers update it atomically with each payment change, avoiding stale
consistent reads under InnoDB `REPEATABLE READ`. A booking-total trigger rejects
reductions below the recorded paid amount and recalculates payment status after
valid total changes.

## Repository structure

```text
tourism-crm-dbms/
├── .gitattributes
├── README.md
├── .gitignore
├── sql/
│   ├── install.sql
│   ├── 00_database.sql
│   ├── 01_schema.sql
│   ├── 02_functions.sql
│   ├── 03_triggers.sql
│   ├── 04_views.sql
│   ├── 05_seed.sql
│   └── 06_examples.sql
├── tests/
│   ├── run-concurrency-test.ps1
│   ├── run-stale-snapshot-test.ps1
│   ├── run-tests.ps1
│   ├── positive_checks.sql
│   ├── post_negative_state_checks.sql
│   └── negative_*.sql
├── docs/
│   ├── er-diagram.md
│   ├── data-dictionary.md
│   ├── original-baseline.md
│   ├── portfolio-changes.md
│   ├── publication-audit.md
│   ├── quality-gate-report.md
│   ├── technical-decisions.md
│   └── verification-results.md
└── examples/
    └── verified-output.md
```

## Requirements

- MySQL Community Server **8.0.16 or later**. The repository was verified on
  MySQL **8.0.44**.
- The MySQL command-line client.
- PowerShell 7 or Windows PowerShell for the provided test runner.

MySQL 8.0.16+ is required because the schema relies on enforced `CHECK`
constraints.

## Clean installation

> [!WARNING]
> `sql/install.sql` drops and recreates the database named `tourism_crm`.
> Review the script and use an isolated local instance before running it. It does
> not address any other database.

Configure a password-protected local connection once:

```bash
mysql_config_editor set --login-path=tourism_crm_local --host=127.0.0.1 --user=root --password
```

Then run the installer from the repository root using the command for your
shell.

Windows PowerShell:

```powershell
mysql --login-path=tourism_crm_local --execute="source sql/install.sql"
```

Windows Command Prompt:

```bat
mysql --login-path=tourism_crm_local < sql\install.sql
```

Linux, macOS, or another Unix-like shell:

```sh
mysql --login-path=tourism_crm_local < sql/install.sql
```

The entry point runs the scripts in dependency order: database, tables,
functions, triggers, views, then synthetic seed data.

## Demonstration

Run the verified reporting examples:

```bash
mysql -u root -p --execute="source sql/06_examples.sql"
```

The examples show:

- Paid and remaining amounts for each booking.
- Separate booking and payment statuses.
- Cash revenue grouped by an explicit month.
- Agent workload and active booking value.
- Both balance functions.

Representative verified results are recorded in
[examples/verified-output.md](examples/verified-output.md).

## Testing

The test runner performs a clean installation, executes positive smoke checks,
and confirms that invalid operations fail.

For a passwordless isolated test instance only:

```powershell
./tests/run-tests.ps1 -HostName 127.0.0.1 -Port 3306 -User root
```

Using an encrypted MySQL login path:

```powershell
./tests/run-tests.ps1 -LoginPath tourism_crm_local
```

The runner deliberately does not accept a plaintext password argument. Use a
MySQL login path for a password-protected local server.

The runner verifies:

- Nine base tables, three views, two functions, five payment triggers, and one
  booking-total trigger.
- Clean synthetic seed loading.
- Absence of seeded credentials.
- Correct balance functions and reporting views.
- Consistency between payment rows and the booking paid-total accumulator.
- Payment-status recalculation after insert, update, and delete.
- Rejection of booking-total reductions below recorded payments.
- Transaction rollback and post-failure state consistency.
- Rejection of insert and update overpayments.
- Rejection of zero and negative payment amounts.
- Foreign-key enforcement.
- Review-to-booking/customer consistency.
- TRY-only payment consistency.
- Rating-domain enforcement.
- Unique non-null payment references and permitted null references.
- Payment-to-booking immutability.
- `AppUser` role/agent consistency.

The separate two-session concurrency check verifies that competing payments
cannot both pass against the same remaining balance:

```powershell
./tests/run-concurrency-test.ps1 -LoginPath tourism_crm_local
```

The concurrency runner performs a clean reset, holds one uncommitted payment in
Session A, starts a competing payment in Session B, verifies that Session B
waits for the booking-row lock and is then rejected, validates the final
balance, and restores the clean synthetic seed state.

The stale-snapshot scenario establishes a `REPEATABLE READ` snapshot in Session
B before Session A commits, then verifies that Session B still validates against
the current locked booking balance:

```powershell
./tests/run-stale-snapshot-test.ps1 -LoginPath tourism_crm_local
```

See [verification results](docs/verification-results.md) for the observed MySQL
8.0.44 results and [original baseline](docs/original-baseline.md) for the
untouched university script’s behavior.

The final inclusion/exclusion review is recorded in
[docs/publication-audit.md](docs/publication-audit.md).

The independent Phase 3 findings and corrections are summarized in
[docs/quality-gate-report.md](docs/quality-gate-report.md).

## Security notes

The original submission seeded demo usernames and passwords using unsalted
SHA-256. Those records are not included here. `AppUser` remains only as database
metadata for the original design.

A real application must:

- Hash passwords outside MySQL with an adaptive password hasher such as Argon2id
  or bcrypt.
- Use a dedicated least-privilege database account.
- Store connection secrets outside the repository.
- Add authentication rate limiting, session management, and password-reset
  controls in the application layer.

The repository contains no database password, connection string, API key, or
real customer record.

## Project history

The university submission established the nine-table CRM domain, three reporting
views, two balance functions, and insert-time payment triggers. The portfolio
edition keeps that domain while correcting verified integrity and
reproducibility problems.

Major portfolio changes include:

- Synthetic publication-safe data.
- A correct ER diagram derived from the final SQL.
- Stronger constraints and explicit foreign-key behavior.
- Review/customer consistency enforcement.
- Separate booking lifecycle and payment states.
- Payment validation and synchronization for insert, update, and delete.
- Atomic paid-total tracking and guarded booking-total updates.
- A corrected monthly cash-revenue view with an explicit month.
- Removal of redundant view definitions and seeded credential material.
- Ordered installation, reproducible smoke tests, and verified examples.

No stored procedure was inherited or added. Full change details are in
[docs/portfolio-changes.md](docs/portfolio-changes.md).

## Limitations

- No web application, API, or user interface is included.
- `AppUser` is not a complete authentication system.
- Payments are TRY-only; currency conversion is not implemented.
- Refunds, chargebacks, and cancellation settlement are not modeled.
- Exchange rates are snapshots and are not automatically applied.
- Lead conversion and interaction/task history are not implemented.
- Revenue reporting represents recorded positive payments, not audited
  accounting revenue.
- Test fixtures are synthetic and do not represent production scale.

## Attribution

- **Original university project and domain design:** Ranim Alyaseen
  (`RanimAlyaseen` on GitHub).
- **Portfolio edition:** engineered from the original submission under the
  project owner’s direction, with the original functionality and later
  corrections documented separately.

No open-source license has been selected. Publication or reuse terms require the
owner’s explicit decision.
