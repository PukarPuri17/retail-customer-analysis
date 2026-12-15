-- One row per distinct transaction line, with flags used by every model downstream.
-- The source workbook's two sheets overlap (1-9 Dec 2010) and repeat some lines, so exact duplicates are dropped.
CREATE OR REPLACE TABLE stg_transactions AS
SELECT DISTINCT
    invoice,
    stock_code,
    trim(description)                                   AS description,
    quantity,
    invoice_date,
    price,
    CAST(customer_id AS INTEGER)                        AS customer_id,
    country,
    invoice LIKE 'C%'                                   AS is_cancellation,
    -- postage, fees, manual adjustments, vouchers and test rows are not products
    (upper(stock_code) IN ('POST', 'DOT', 'M', 'C2', 'D', 'S', 'B', 'BANK CHARGES',
                           'ADJUST', 'ADJUST2', 'AMAZONFEE', 'CRUK', 'PADS')
     OR stock_code ILIKE 'gift%' OR stock_code ILIKE 'TEST%')     AS is_non_product
FROM raw_transactions;
