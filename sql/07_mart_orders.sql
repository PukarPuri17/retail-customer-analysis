-- One row per order, small enough for Excel (about 39k rows).
CREATE OR REPLACE TABLE mart_orders AS
SELECT
    invoice,
    min(invoice_date)::DATE                             AS order_date,
    min(order_month)                                    AS order_month,
    any_value(customer_id)                              AS customer_id,
    any_value(country)                                  AS country,
    count(*)                                            AS lines,
    sum(quantity)                                       AS units,
    round(sum(revenue), 2)                              AS revenue
FROM fct_sales
GROUP BY invoice
ORDER BY order_date, invoice;

-- Cohort retention as a matrix: one row per cohort, one column per month since first order (0-12).
CREATE OR REPLACE TABLE mart_cohort_matrix AS
SELECT
    cohort_month,
    any_value(cohort_size)                              AS cohort_size,
    max(CASE WHEN months_since_first = 0 THEN retention_rate END)  AS m0,
    max(CASE WHEN months_since_first = 1 THEN retention_rate END)  AS m1,
    max(CASE WHEN months_since_first = 2 THEN retention_rate END)  AS m2,
    max(CASE WHEN months_since_first = 3 THEN retention_rate END)  AS m3,
    max(CASE WHEN months_since_first = 4 THEN retention_rate END)  AS m4,
    max(CASE WHEN months_since_first = 5 THEN retention_rate END)  AS m5,
    max(CASE WHEN months_since_first = 6 THEN retention_rate END)  AS m6,
    max(CASE WHEN months_since_first = 7 THEN retention_rate END)  AS m7,
    max(CASE WHEN months_since_first = 8 THEN retention_rate END)  AS m8,
    max(CASE WHEN months_since_first = 9 THEN retention_rate END)  AS m9,
    max(CASE WHEN months_since_first = 10 THEN retention_rate END) AS m10,
    max(CASE WHEN months_since_first = 11 THEN retention_rate END) AS m11,
    max(CASE WHEN months_since_first = 12 THEN retention_rate END) AS m12
FROM mart_cohort_retention
GROUP BY cohort_month
ORDER BY cohort_month;
