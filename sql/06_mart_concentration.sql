-- Revenue concentration: cumulative share of revenue by customer rank (Pareto curve).
CREATE OR REPLACE TABLE mart_customer_pareto AS
WITH ranked AS (
    SELECT
        customer_id,
        monetary,
        row_number() OVER (ORDER BY monetary DESC, customer_id)     AS customer_rank,
        count(*) OVER ()                                            AS total_customers,
        sum(monetary) OVER (ORDER BY monetary DESC, customer_id)    AS cumulative_revenue,
        sum(monetary) OVER ()                                       AS total_revenue
    FROM mart_customer_rfm
)
SELECT
    customer_id,
    customer_rank,
    round(customer_rank / total_customers, 4)               AS share_of_customers,
    round(cumulative_revenue / total_revenue, 4)            AS cumulative_share_of_revenue
FROM ranked
ORDER BY customer_rank;

-- Country and product views for the dashboard.
CREATE OR REPLACE TABLE mart_country AS
SELECT
    country,
    round(sum(revenue), 2)                                  AS revenue,
    count(DISTINCT invoice)                                 AS orders,
    count(DISTINCT customer_id)                             AS customers,
    round(sum(revenue) / count(DISTINCT invoice), 2)        AS avg_order_value
FROM fct_sales
GROUP BY country
ORDER BY revenue DESC;

CREATE OR REPLACE TABLE mart_top_products AS
SELECT
    stock_code,
    any_value(description)                                  AS description,
    sum(quantity)                                           AS units,
    round(sum(revenue), 2)                                  AS revenue,
    count(DISTINCT invoice)                                 AS orders
FROM fct_sales
GROUP BY stock_code
ORDER BY revenue DESC
LIMIT 50;
