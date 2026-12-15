-- Monthly acquisition cohorts: share of each cohort that buys again N months after its first order.
-- Customers already active before the data starts all land in the first cohort, so it is not comparable.
CREATE OR REPLACE TABLE mart_cohort_retention AS
WITH customer_months AS (
    SELECT DISTINCT customer_id, order_month
    FROM fct_sales
    WHERE customer_id IS NOT NULL
      AND order_month < (SELECT max(order_month) FROM fct_sales)   -- drop the partial last month
),
cohorts AS (
    SELECT customer_id, min(order_month) AS cohort_month
    FROM customer_months
    GROUP BY customer_id
),
activity AS (
    SELECT
        c.cohort_month,
        datediff('month', c.cohort_month, m.order_month)    AS months_since_first,
        count(*)                                            AS active_customers
    FROM customer_months m
    JOIN cohorts c USING (customer_id)
    GROUP BY 1, 2
)
SELECT
    cohort_month,
    months_since_first,
    active_customers,
    first_value(active_customers) OVER (PARTITION BY cohort_month ORDER BY months_since_first) AS cohort_size,
    round(active_customers / first_value(active_customers)
          OVER (PARTITION BY cohort_month ORDER BY months_since_first), 4)               AS retention_rate
FROM activity
ORDER BY cohort_month, months_since_first;
