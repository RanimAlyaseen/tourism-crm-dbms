USE tourism_crm;

CREATE TABLE Customer (
  customer_id INT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(254) NULL,
  phone VARCHAR(30) NULL,
  nationality VARCHAR(50) NULL,
  preferred_language VARCHAR(30) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_customer_email UNIQUE (email)
) ENGINE = InnoDB;

CREATE TABLE Agent (
  agent_id INT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(254) NOT NULL,
  phone VARCHAR(30) NULL,
  branch VARCHAR(50) NOT NULL,
  role VARCHAR(50) NOT NULL,
  hire_date DATE NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT uq_agent_email UNIQUE (email),
  CONSTRAINT chk_agent_active CHECK (is_active IN (0, 1))
) ENGINE = InnoDB;

CREATE TABLE Package (
  package_id INT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  title VARCHAR(150) NOT NULL,
  destination VARCHAR(100) NOT NULL,
  duration_days SMALLINT UNSIGNED NOT NULL,
  base_price_try DECIMAL(12,2) NOT NULL,
  season VARCHAR(30) NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT chk_package_duration CHECK (duration_days > 0),
  CONSTRAINT chk_package_price CHECK (base_price_try >= 0),
  CONSTRAINT chk_package_active CHECK (is_active IN (0, 1))
) ENGINE = InnoDB;

CREATE TABLE ExchangeRate (
  rate_id INT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  rate_date DATE NOT NULL,
  try_to_usd DECIMAL(12,6) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_exchange_rate_date UNIQUE (rate_date),
  CONSTRAINT chk_exchange_rate_positive CHECK (try_to_usd > 0)
) ENGINE = InnoDB;

CREATE TABLE `Lead` (
  lead_id INT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  full_name VARCHAR(100) NOT NULL,
  email VARCHAR(254) NULL,
  phone VARCHAR(30) NULL,
  source VARCHAR(50) NULL,
  status VARCHAR(30) NOT NULL DEFAULT 'New',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  agent_id INT UNSIGNED NULL,
  CONSTRAINT chk_lead_status
    CHECK (status IN ('New', 'Contacted', 'Interested', 'Qualified', 'Lost', 'Converted')),
  CONSTRAINT fk_lead_agent
    FOREIGN KEY (agent_id) REFERENCES Agent (agent_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Booking (
  booking_id INT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  customer_id INT UNSIGNED NOT NULL,
  agent_id INT UNSIGNED NOT NULL,
  package_id INT UNSIGNED NOT NULL,
  rate_id INT UNSIGNED NULL,
  booking_date DATE NOT NULL,
  travel_start DATE NOT NULL,
  travel_end DATE NOT NULL,
  adults_count SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  children_count SMALLINT UNSIGNED NOT NULL DEFAULT 0,
  discount_amount_try DECIMAL(12,2) NOT NULL DEFAULT 0,
  total_price_try DECIMAL(12,2) NOT NULL,
  paid_amount_try DECIMAL(12,2) NOT NULL DEFAULT 0,
  status VARCHAR(30) NOT NULL DEFAULT 'Pending',
  payment_status VARCHAR(30) NOT NULL DEFAULT 'Unpaid',
  notes TEXT NULL,
  CONSTRAINT uq_booking_customer UNIQUE (booking_id, customer_id),
  CONSTRAINT chk_booking_dates CHECK (travel_end >= travel_start),
  CONSTRAINT chk_booking_adults CHECK (adults_count > 0),
  CONSTRAINT chk_booking_discount CHECK (discount_amount_try >= 0),
  CONSTRAINT chk_booking_total CHECK (total_price_try >= 0),
  CONSTRAINT chk_booking_paid_amount
    CHECK (paid_amount_try >= 0 AND paid_amount_try <= total_price_try),
  CONSTRAINT chk_booking_status
    CHECK (status IN ('Pending', 'Confirmed', 'Cancelled', 'Completed')),
  CONSTRAINT chk_booking_payment_status
    CHECK (payment_status IN ('Unpaid', 'Partially Paid', 'Paid')),
  CONSTRAINT fk_booking_customer
    FOREIGN KEY (customer_id) REFERENCES Customer (customer_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_booking_agent
    FOREIGN KEY (agent_id) REFERENCES Agent (agent_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_booking_package
    FOREIGN KEY (package_id) REFERENCES Package (package_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_booking_rate
    FOREIGN KEY (rate_id) REFERENCES ExchangeRate (rate_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Payment (
  payment_id INT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  booking_id INT UNSIGNED NOT NULL,
  payment_date DATE NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  currency CHAR(3) NOT NULL DEFAULT 'TRY',
  method VARCHAR(30) NOT NULL,
  reference VARCHAR(100) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_payment_reference UNIQUE (reference),
  CONSTRAINT chk_payment_amount CHECK (amount > 0),
  CONSTRAINT chk_payment_currency CHECK (currency = 'TRY'),
  CONSTRAINT fk_payment_booking
    FOREIGN KEY (booking_id) REFERENCES Booking (booking_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE Review (
  review_id INT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  booking_id INT UNSIGNED NOT NULL,
  customer_id INT UNSIGNED NOT NULL,
  rating TINYINT UNSIGNED NOT NULL,
  comment TEXT NULL,
  source VARCHAR(30) NULL,
  media_url VARCHAR(2048) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_review_booking UNIQUE (booking_id),
  CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5),
  CONSTRAINT fk_review_booking_customer
    FOREIGN KEY (booking_id, customer_id)
    REFERENCES Booking (booking_id, customer_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;

CREATE TABLE AppUser (
  user_id INT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  username VARCHAR(50) NOT NULL,
  password_hash VARCHAR(255) NOT NULL COMMENT
    'Application-generated adaptive hash only; never store plaintext or call SHA2 here',
  role VARCHAR(20) NOT NULL,
  agent_id INT UNSIGNED NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_app_user_username UNIQUE (username),
  CONSTRAINT chk_app_user_role CHECK (role IN ('Admin', 'Agent')),
  CONSTRAINT chk_app_user_agent_mapping CHECK (
    (role = 'Admin' AND agent_id IS NULL)
    OR (role = 'Agent' AND agent_id IS NOT NULL)
  ),
  CONSTRAINT chk_app_user_active CHECK (is_active IN (0, 1)),
  CONSTRAINT fk_app_user_agent
    FOREIGN KEY (agent_id) REFERENCES Agent (agent_id)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE = InnoDB;
