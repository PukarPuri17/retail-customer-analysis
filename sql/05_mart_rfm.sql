-- RFM segmentation: recency, frequency and monetary value scored 1-5 by quintile, then grouped into segments.
CREATE OR REPLACE TABLE mart_customer_rfm AS
WITH snapshot AS (
    SELECT max(invoice_date)::DATE + 1 AS as_of FROM fct_sales
),
customers AS (
    SELECT
        customer_id,
        any_value(country)                                  AS country,
        min(invoice_date)::DATE                             AS first_order_date,
        max(invoice_date)::DATE                             AS last_order_date,
        count(DISTINCT invoice)                             AS frequency,
        round(sum(revenue), 2)                              AS monetary
    FROM fct_sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
scored AS (
    SELECT
        c.*,
        datediff('day', c.last_order_date, s.as_of)         AS recency_days,
        6 - ntile(5) OVER (ORDER BY datediff('day', c.last_order_date, s.as_of)) AS r_score,
        ntile(5) OVER (ORDER BY c.frequency, c.monetary)    AS f_score,
        ntile(5) OVER (ORDER BY c.monetary)                 AS m_score
    FROM customers c, snapshot s
)
SELECT
    *,
    CASE
        WHEN r_score >= 4 AND f_score >= 4                  THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3                  THEN 'Loyal'
        WHEN r_score >= 4 AND f_score <= 2                  THEN 'New / Promising'
        WHEN r_score <= 2 AND f_score >= 3                  THEN 'At Risk'
        WHEN r_score = 3                                    THEN 'Needs Attention'
        ELSE 'Hibernating'
    END                                                     AS segment
FROM scored;

CREATE OR REPLACE TABLE mart_segment_summary AS
SELECT
    segment,
    count(*)                                                AS customers,
    round(count(*) / sum(count(*)) OVER (), 4)              AS share_of_customers,
    round(sum(monetary), 2)                                 AS revenue,
    round(sum(monetary) / sum(sum(monetary)) OVER (), 4)    AS share_of_revenue,
    round(median(recency_days), 1)                          AS median_recency_days,
    round(avg(frequency), 1)                                AS avg_orders
FROM mart_customer_rfm
GROUP BY segment
ORDER BY revenue DESC;
