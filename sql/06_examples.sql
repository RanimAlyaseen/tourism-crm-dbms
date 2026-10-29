USE tourism_crm;

-- 1. Booking balances and separate lifecycle/payment states.
SELECT
  booking_id,
  customer_name,
  total_price_try,
  paid_amount_try,
  remaining_amount_try,
  booking_status,
  payment_status
FROM v_booking_balance
ORDER BY booking_id;

-- 2. Monthly cash revenue. The month is explicit in the result.
SELECT
  revenue_month,
  paid_bookings_count,
  payment_count,
  revenue_try
FROM v_monthly_revenue
ORDER BY revenue_month;

-- 3. Agent workload and active booking value.
SELECT
  agent_id,
  agent_name,
  total_bookings,
  active_bookings,
  active_booking_value_try
FROM v_agent_performance
ORDER BY agent_id;

-- 4. Function demonstration.
SELECT
  booking_id,
  fn_total_paid(booking_id) AS paid_amount_try,
  fn_remaining_balance(booking_id) AS remaining_amount_try
FROM Booking
ORDER BY booking_id;
