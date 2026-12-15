-- Monthly business KPIs with month-over-month change. The last month in the data is partial and flagged.
CREATE OR REPLACE TABLE mart_monthly_kpis AS
WITH first_order AS (
    SELECT customer_id, min(order_month) AS first_month
    FROM fct_sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
sales AS (
    SELECT
        s.order_month,
        sum(s.revenue)                                              AS revenue,
        count(DISTINCT s.invoice)                                   AS orders,
        count(DISTINCT s.customer_id)                               AS customers,
        count(DISTINCT CASE WHEN f.first_month = s.order_month THEN s.customer_id END) AS new_customers
    FROM fct_sales s
    LEFT JOIN first_order f USING (customer_id)
    GROUP BY s.order_month
),
returns AS (
    SELECT order_month, sum(revenue) AS returned_revenue
    FROM fct_returns
    GROUP BY order_month
)
SELECT
    s.order_month,
    round(s.revenue, 2)                                             AS revenue,
    s.orders,
    s.customers,
    s.new_customers,
    s.customers - s.new_customers                                   AS returning_customers,
    round(s.revenue / s.orders, 2)                                  AS avg_order_value,
    round(coalesce(r.returned_revenue, 0), 2)                       AS returned_revenue,
    round(coalesce(r.returned_revenue, 0) / s.revenue, 4)           AS return_rate,
    round(s.revenue / lag(s.revenue) OVER (ORDER BY s.order_month) - 1, 4) AS revenue_mom_change,
    s.order_month = (SELECT max(order_month) FROM fct_sales)        AS is_partial_month
FROM sales s
LEFT JOIN returns r USING (order_month)
ORDER BY s.order_month;
