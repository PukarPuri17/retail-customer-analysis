# Retail Customer Retention & Sales Analysis

[![Tests](https://github.com/PukarPuri17/retail-customer-analysis/actions/workflows/tests.yml/badge.svg)](https://github.com/PukarPuri17/retail-customer-analysis/actions/workflows/tests.yml)

An end-to-end analysis of **1.07 million real transactions** from a UK online gift retailer
(Dec 2009 to Dec 2011). The question: **is the business growing, who are its best customers,
and where is it losing them?**

- **SQL (DuckDB):** cleaning, cohort retention, RFM segmentation, revenue concentration and monthly KPIs
- **Excel:** a KPI dashboard with live formulas, XLOOKUP, pivot tables, a cohort heatmap and conditional formatting
- **Power BI:** a two-page interactive report with a star-schema model, a date table and DAX measures ([powerbi/](powerbi/))
- **Business memo:** findings and recommendations for management in [REPORT.md](REPORT.md)

![Monthly revenue](docs/monthly_revenue.png)

## Key findings

| | |
|---|---|
| Year-over-year revenue | **+2.2%**: orders down 3.8%, average order value up 6.2% |
| First-time buyers | **−54%** (Jan–Nov 2011 vs 2010) |
| Revenue concentration | top 20% of customers bring in **76.7%** of revenue |
| At Risk customers | **814** former repeat buyers, £1.55M lifetime value, silent for a median of 374 days |
| Seasonality | Sep–Nov = **37.5%** of annual revenue |

Full write-up and recommendations: **[REPORT.md](REPORT.md)**

## Data

[Online Retail II](https://doi.org/10.24432/C5CG6D), UCI Machine Learning Repository
(Chen, 2012), licensed CC BY 4.0. One Excel workbook, two yearly sheets, 1,067,371 rows:
invoice, stock code, description, quantity, date, unit price, customer ID and country.

## Cleaning rules

| Issue in the raw data | Rows | What the pipeline does |
|---|---|---|
| Exact duplicate lines (the two yearly sheets overlap) | 34,335 | dropped (`SELECT DISTINCT`) |
| Postage, fees, manual adjustments, vouchers, test items | 5,819 | flagged `is_non_product`, excluded from sales |
| Sales cancelled in full later (incl. one 80,995-unit order) | 5,990 lines, £546K | matched one-to-one to their cancellation with window functions, removed from both sales and returns |
| Partial returns | 11,924 lines, £170K | kept in `fct_returns`, reported as the return rate |
| Zero or negative price, zero quantity | 5,963 | excluded |
| No customer ID (guest checkout) | 13.5% of revenue | kept in revenue KPIs, excluded from customer analyses |

## Models

```
data/raw/online_retail_II.xlsx ─extract─▶ staging Parquet ─▶ DuckDB
  sql/01_stg_transactions.sql      de-duplicate, flag cancellations and non-product rows
  sql/02_fct_sales.sql             completed sales, fully reversed orders matched and removed, partial returns
  sql/03_mart_monthly_kpis.sql     revenue, orders, new vs returning customers, AOV, return rate, MoM change (LAG)
  sql/04_mart_cohort_retention.sql monthly acquisition cohorts and retention by month since first order
  sql/05_mart_rfm.sql              recency / frequency / monetary quintiles (NTILE) and customer segments
  sql/06_mart_concentration.sql    Pareto curve of revenue by customer, country and top-product views
  sql/07_mart_orders.sql           one row per order, and the cohort matrix, for Excel and Power BI
```

Every mart is exported to `outputs/*.csv`. SQL used: CTEs, window functions (`ROW_NUMBER`,
`LAG`, `NTILE`, `FIRST_VALUE`, running `SUM`), `QUALIFY`-style one-to-one matching, conditional
aggregation and medians.

## Excel workbook

[`excel/retail_sales_analysis.xlsx`](excel/retail_sales_analysis.xlsx), built by
[`excel/build_workbook.ps1`](excel/build_workbook.ps1):

- **Dashboard:** nine KPIs as live formulas (`SUMIFS`, `COUNTIFS`, `XLOOKUP`, `LARGE` + `SEQUENCE`) and a monthly revenue chart
- **Pivots:** revenue and order count by customer segment, and the top 10 countries
- **Orders:** 39,336 orders as an Excel table, with each order's RFM segment pulled in by `XLOOKUP`
- **Customers / Monthly / Cohorts:** source tables, return rates above 2% flagged, retention heatmap with a colour scale

## Power BI report

[`powerbi/retail_dashboard.pbip`](powerbi/) is a Power BI project (text format, so it diffs in Git):

- **Model:** `Orders` (fact) related to `Customers` (RFM dimension) and a `Calendar` date table, plus a `Cohorts` table; data loads from `outputs/*.csv` through a `DataFolder` parameter
- **DAX measures** ([`Orders.tmdl`](powerbi/retail_dashboard.SemanticModel/definition/tables/Orders.tmdl)): revenue, orders, AOV, month-over-month and year-over-year change with `DATEADD` / `SAMEPERIODLASTYEAR`, YTD, repeat rate, top-20% revenue share with `TOPN`, and At Risk revenue
- **Sales Overview:** KPI cards, monthly revenue trend, a year slicer, revenue by RFM segment and by country
- **Customers & Retention:** segment table and a cohort retention heatmap (matrix with conditional formatting)

![Power BI sales overview](docs/powerbi_overview.jpg)
![Power BI customers and retention](docs/powerbi_customers.jpg)

To open it: install Power BI Desktop, open `powerbi/retail_dashboard.pbip`, set the `DataFolder`
parameter to your `outputs\` folder if it differs, and click Refresh.

## Tests

`pytest` runs every SQL model against a 10-row hand-built dataset where the right answers are
known: duplicates, a postage line, an order cancelled in full, a partial return, a guest
checkout and a zero-quantity line. A second suite checks the real warehouse when it exists:
valid sales lines, monthly totals that reconcile to the fact table, one segment per customer,
and retention rates between 0 and 1. GitHub Actions runs the tests on every push.

## Run it

```bash
python -m venv .venv
.venv\Scripts\activate                      # Windows
pip install -r requirements.txt
# download online_retail_II.xlsx from the UCI link above into data/raw/
python -m pipeline.extract                  # Excel -> Parquet
python -m pipeline.run                      # build DuckDB warehouse, export marts to outputs/
pytest
powershell -File excel/build_workbook.ps1   # optional: rebuild the Excel workbook (needs Excel)
```

## Tech

SQL, DuckDB, Python (pandas), Excel, Power BI (DAX), pytest, GitHub Actions
