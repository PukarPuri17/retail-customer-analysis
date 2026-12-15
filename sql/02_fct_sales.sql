-- Product sale and cancellation lines, before matching.
CREATE OR REPLACE TEMP TABLE product_lines AS
SELECT
    row_number() OVER ()                                AS line_id,
    *
FROM stg_transactions
WHERE NOT is_non_product
  AND price > 0
  AND quantity <> 0;

-- Pair each cancellation with the earlier sale line it fully reverses (same customer, product,
-- price and quantity), one to one, so cancelled orders count as neither revenue nor returns.
CREATE OR REPLACE TABLE reversed_lines AS
WITH sales AS (
    SELECT line_id, customer_id, stock_code, price, quantity, invoice_date,
           row_number() OVER (PARTITION BY customer_id, stock_code, price, quantity ORDER BY invoice_date, line_id) AS n
    FROM product_lines
    WHERE NOT is_cancellation AND quantity > 0 AND customer_id IS NOT NULL
),
cancels AS (
    SELECT line_id, customer_id, stock_code, price, -quantity AS quantity, invoice_date,
           row_number() OVER (PARTITION BY customer_id, stock_code, price, quantity ORDER BY invoice_date, line_id) AS n
    FROM product_lines
    WHERE is_cancellation AND quantity < 0 AND customer_id IS NOT NULL
)
SELECT s.line_id AS sale_line_id, c.line_id AS cancel_line_id, s.quantity * s.price AS revenue
FROM sales s
JOIN cancels c USING (customer_id, stock_code, price, quantity, n)
WHERE c.invoice_date >= s.invoice_date;

-- Completed product sales: no cancellations, no fees, positive quantity and price, not reversed later.
CREATE OR REPLACE TABLE fct_sales AS
SELECT
    invoice,
    stock_code,
    description,
    quantity,
    price,
    quantity * price                                    AS revenue,
    invoice_date,
    date_trunc('month', invoice_date)::DATE             AS order_month,
    customer_id,
    country
FROM product_lines
WHERE NOT is_cancellation
  AND quantity > 0
  AND line_id NOT IN (SELECT sale_line_id FROM reversed_lines);

-- Partial returns: cancellation lines that do not reverse a whole sale line, stored as positive amounts.
CREATE OR REPLACE TABLE fct_returns AS
SELECT
    invoice,
    stock_code,
    -quantity                                           AS quantity,
    -quantity * price                                   AS revenue,
    date_trunc('month', invoice_date)::DATE             AS order_month,
    customer_id,
    country
FROM product_lines
WHERE is_cancellation
  AND quantity < 0
  AND line_id NOT IN (SELECT cancel_line_id FROM reversed_lines);
