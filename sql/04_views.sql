USE tourism_crm;

CREATE VIEW v_agent_performance AS
SELECT
  a.agent_id,
  a.full_name AS agent_name,
  a.branch,
  a.role,
  COUNT(b.booking_id) AS total_bookings,
  SUM(CASE WHEN b.status <> 'Cancelled' THEN 1 ELSE 0 END) AS active_bookings,
  COALESCE(SUM(CASE
    WHEN b.status <> 'Cancelled' THEN b.total_price_try
    ELSE 0
  END), 0) AS active_booking_value_try
FROM Agent AS a
LEFT JOIN Booking AS b ON b.agent_id = a.agent_id
GROUP BY a.agent_id, a.full_name, a.branch, a.role;

CREATE VIEW v_booking_balance AS
SELECT
  b.booking_id,
  b.customer_id,
  c.full_name AS customer_name,
  b.agent_id,
  a.full_name AS agent_name,
  b.total_price_try,
  COALESCE(SUM(p.amount), 0) AS paid_amount_try,
  b.total_price_try - COALESCE(SUM(p.amount), 0) AS remaining_amount_try,
  b.status AS booking_status,
  b.payment_status
FROM Booking AS b
JOIN Customer AS c ON c.customer_id = b.customer_id
JOIN Agent AS a ON a.agent_id = b.agent_id
LEFT JOIN Payment AS p ON p.booking_id = b.booking_id
GROUP BY
  b.booking_id,
  b.customer_id,
  c.full_name,
  b.agent_id,
  a.full_name,
  b.total_price_try,
  b.status,
  b.payment_status;

-- Revenue is cash collected, grouped by payment month. The original project
-- grouped booking value but omitted the month from its SELECT list.
CREATE VIEW v_monthly_revenue AS
SELECT
  CAST(DATE_FORMAT(p.payment_date, '%Y-%m-01') AS DATE) AS revenue_month,
  COUNT(DISTINCT p.booking_id) AS paid_bookings_count,
  COUNT(*) AS payment_count,
  SUM(p.amount) AS revenue_try
FROM Payment AS p
GROUP BY CAST(DATE_FORMAT(p.payment_date, '%Y-%m-01') AS DATE);
