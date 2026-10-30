# Publication audit

## Proposed publication set

Every file currently under the repository root is proposed for publication:

```text
.gitattributes
.gitignore
README.md
docs/data-dictionary.md
docs/er-diagram.md
docs/original-baseline.md
docs/portfolio-changes.md
docs/publication-audit.md
docs/quality-gate-report.md
docs/technical-decisions.md
docs/verification-results.md
examples/verified-output.md
sql/00_database.sql
sql/01_schema.sql
sql/02_functions.sql
sql/03_triggers.sql
sql/04_views.sql
sql/05_seed.sql
sql/06_examples.sql
sql/install.sql
tests/negative_currency.sql
tests/negative_app_user_mapping.sql
tests/negative_booking_total_below_paid.sql
tests/negative_duplicate_reference.sql
tests/negative_foreign_key.sql
tests/negative_negative_amount.sql
tests/negative_overpayment_insert.sql
tests/negative_overpayment_update.sql
tests/negative_payment_reassignment.sql
tests/negative_rating.sql
tests/negative_review_mismatch.sql
tests/negative_zero_amount.sql
tests/post_negative_state_checks.sql
tests/positive_checks.sql
tests/run-concurrency-test.ps1
tests/run-stale-snapshot-test.ps1
tests/run-tests.ps1
```

## Scan findings

Repository-wide pattern scans found:

- No API key, token, private key, connection password, or plaintext password.
- No email address outside the reserved `example.test` domain.
- No copied student number or submission receipt.
- No third-party report, PDF, image, or Office document.
- No unrelated project source.
- No file larger than 1 MB.
- No generated MySQL data directory or log.
- No license file.

The word `password_hash` remains because it is a schema field, and documentation
discusses why the original SHA-256 demonstration was removed. No credential or
hash value is included.

## Explicit exclusions

Do not add the following university artifacts to the public repository:

- The canonical original SQL, because it contains realistic personal-looking
  fixtures and seeded demo credential material.
- The purported ER-diagram PDF, because it documents an unrelated online
  bookstore.
- Submission receipts, student identifiers, and grading metadata.
- Duplicate or obsolete Word/PDF submissions.
- The incomplete MySQL Workbench model.
- Small CSV exports containing original fixtures.
- Any separate modern travel-agency application or blueprint.
- Skilio or unrelated NemoTech material.

## Owner decisions still required

- Whether and when to create the GitHub repository.
- Whether to make the repository public.
- Which open-source or source-available license, if any, to adopt.
- Whether future work should implement refunds/cancellation settlement.
- Whether future work should support converted foreign-currency payments.

No remote repository has been created and no file has been uploaded.
