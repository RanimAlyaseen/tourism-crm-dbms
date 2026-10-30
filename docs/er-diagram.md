# Entity-relationship diagram

This diagram is derived from `sql/01_schema.sql`. It replaces the unrelated
online-bookstore PDF that had been stored with the university submission.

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
        INT customer_id PK
        VARCHAR full_name
        VARCHAR email UK
        VARCHAR phone
        VARCHAR nationality
        VARCHAR preferred_language
        DATETIME created_at
    }

    AGENT {
        INT agent_id PK
        VARCHAR full_name
        VARCHAR email UK
        VARCHAR phone
        VARCHAR branch
        VARCHAR role
        DATE hire_date
        BOOLEAN is_active
    }

    PACKAGE {
        INT package_id PK
        VARCHAR title
        VARCHAR destination
        SMALLINT duration_days
        DECIMAL base_price_try
        VARCHAR season
        BOOLEAN is_active
    }

    EXCHANGE_RATE {
        INT rate_id PK
        DATE rate_date UK
        DECIMAL try_to_usd
        DATETIME created_at
    }

    LEAD {
        INT lead_id PK
        INT agent_id FK
        VARCHAR full_name
        VARCHAR email
        VARCHAR phone
        VARCHAR source
        VARCHAR status
        DATETIME created_at
    }

    BOOKING {
        INT booking_id PK
        INT customer_id FK
        INT agent_id FK
        INT package_id FK
        INT rate_id FK
        DATE booking_date
        DATE travel_start
        DATE travel_end
        SMALLINT adults_count
        SMALLINT children_count
        DECIMAL discount_amount_try
        DECIMAL total_price_try
        DECIMAL paid_amount_try
        VARCHAR status
        VARCHAR payment_status
        TEXT notes
    }

    PAYMENT {
        INT payment_id PK
        INT booking_id FK
        DATE payment_date
        DECIMAL amount
        CHAR currency
        VARCHAR method
        VARCHAR reference UK
        DATETIME created_at
    }

    REVIEW {
        INT review_id PK
        INT booking_id FK, UK
        INT customer_id FK
        TINYINT rating
        TEXT comment
        VARCHAR source
        VARCHAR media_url
        DATETIME created_at
    }

    APP_USER {
        INT user_id PK
        INT agent_id FK
        VARCHAR username UK
        VARCHAR password_hash
        VARCHAR role
        BOOLEAN is_active
        DATETIME created_at
    }
```

## Relationship notes

- A customer can make many bookings; every booking has one customer.
- An agent can manage bookings and leads. An application user may optionally map
  to an agent.
- A booking selects one package and may retain one exchange-rate snapshot.
- A booking can receive many payments and at most one review.
- Review ownership is enforced by the composite foreign key
  `(booking_id, customer_id)`, not by two independent references.
- Deleting referenced records is intentionally restricted. Archiving or status
  changes are safer than accidental loss of CRM history.
