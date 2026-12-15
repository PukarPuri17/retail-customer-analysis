"""Run every SQL model on a tiny hand-made dataset where the right answers are known."""
from datetime import datetime

import duckdb
import pandas as pd
import pytest

from pipeline.run import build

ROWS = [
    # invoice, stock_code, description, quantity, invoice_date, price, customer_id, country
    ("1001", "22423", "CAKESTAND", 2, "2010-01-05 10:00", 10.0, 1.0, "United Kingdom"),
    ("1001", "22423", "CAKESTAND", 2, "2010-01-05 10:00", 10.0, 1.0, "United Kingdom"),   # exact duplicate
    ("1001", "POST", "POSTAGE", 1, "2010-01-05 10:00", 18.0, 1.0, "United Kingdom"),       # fee, not a product
    ("1002", "85123A", "HEART", 100, "2010-01-20 11:00", 2.0, 2.0, "France"),
    ("C1003", "85123A", "HEART", -100, "2010-01-21 09:00", 2.0, 2.0, "France"),          # reverses 1002 in full
    ("1004", "22423", "CAKESTAND", 5, "2010-02-10 12:00", 10.0, 1.0, "United Kingdom"),
    ("C1005", "22423", "CAKESTAND", -1, "2010-02-11 12:00", 10.0, 1.0, "United Kingdom"),  # partial return
    ("1006", "47566", "BUNTING", 3, "2010-02-15 13:00", 4.0, None, "United Kingdom"),     # guest checkout
    ("1007", "47566", "BUNTING", 1, "2010-03-01 14:00", 4.0, 3.0, "Germany"),
    ("1008", "47566", "BUNTING", 0, "2010-03-02 14:00", 4.0, 3.0, "Germany"),             # zero quantity
]


@pytest.fixture(scope="module")
def con():
    df = pd.DataFrame(ROWS, columns=["invoice", "stock_code", "description", "quantity",
                                     "invoice_date", "price", "customer_id", "country"])
    df["invoice_date"] = df["invoice_date"].map(lambda s: datetime.strptime(s, "%Y-%m-%d %H:%M"))
    c = duckdb.connect()
    c.register("fixture", df)
    c.execute("CREATE VIEW raw_transactions AS SELECT * FROM fixture")
    build(c)
    yield c
    c.close()


def one(con, sql):
    return con.execute(sql).fetchone()


def test_duplicates_fees_and_full_reversals_are_removed(con):
    # 1001 once (20), 1004 (50), 1006 (12), 1007 (4); 1002 was cancelled in full
    assert one(con, "SELECT count(*), sum(revenue) FROM fct_sales") == (4, 86.0)
    assert one(con, "SELECT count(*) FROM fct_sales WHERE stock_code = 'POST'") == (0,)
    assert one(con, "SELECT count(*) FROM reversed_lines") == (1,)


def test_partial_return_is_kept_as_a_return(con):
    assert one(con, "SELECT count(*), sum(revenue) FROM fct_returns") == (1, 10.0)


def test_monthly_kpis(con):
    rows = con.execute("""SELECT order_month::VARCHAR, revenue, orders, customers, new_customers, return_rate
                          FROM mart_monthly_kpis ORDER BY order_month""").fetchall()
    assert rows == [
        ("2010-01-01", 20.0, 1, 1, 1, 0.0),
        ("2010-02-01", 62.0, 2, 1, 0, round(10 / 62, 4)),
        ("2010-03-01", 4.0, 1, 1, 1, 0.0),
    ]
    assert one(con, "SELECT revenue_mom_change FROM mart_monthly_kpis WHERE order_month = '2010-02-01'") == (2.1,)
    assert one(con, "SELECT is_partial_month FROM mart_monthly_kpis WHERE order_month = '2010-03-01'") == (True,)


def test_cohort_retention(con):
    # partial last month (March) is excluded; customer 1 buys in Jan and Feb
    rows = con.execute("""SELECT cohort_month::VARCHAR, months_since_first, cohort_size, retention_rate
                          FROM mart_cohort_retention ORDER BY 1, 2""").fetchall()
    assert rows == [("2010-01-01", 0, 1, 1.0), ("2010-01-01", 1, 1, 1.0)]


def test_rfm_covers_known_customers_only(con):
    assert one(con, "SELECT count(*), sum(monetary) FROM mart_customer_rfm") == (2, 74.0)
    assert one(con, "SELECT frequency FROM mart_customer_rfm WHERE customer_id = 1") == (2,)
    assert one(con, "SELECT round(sum(share_of_revenue), 4) FROM mart_segment_summary") == (1.0,)


def test_pareto_ends_at_full_revenue(con):
    assert one(con, "SELECT max(cumulative_share_of_revenue), max(share_of_customers) FROM mart_customer_pareto") == (1.0, 1.0)
