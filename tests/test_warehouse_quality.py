"""Data-quality checks on the real warehouse. Skipped when it has not been built (e.g. in CI)."""
from pathlib import Path

import duckdb
import pytest

WAREHOUSE = Path(__file__).resolve().parents[1] / "data" / "warehouse.duckdb"
pytestmark = pytest.mark.skipif(not WAREHOUSE.exists(), reason="warehouse not built")


@pytest.fixture(scope="module")
def con():
    c = duckdb.connect(str(WAREHOUSE), read_only=True)
    yield c
    c.close()


def test_sales_lines_are_valid(con):
    bad = con.execute("""SELECT count(*) FROM fct_sales
                         WHERE quantity <= 0 OR price <= 0 OR invoice LIKE 'C%' OR invoice_date IS NULL""").fetchone()[0]
    assert bad == 0


def test_monthly_revenue_matches_sales(con):
    mart, fact = con.execute("SELECT (SELECT sum(revenue) FROM mart_monthly_kpis), (SELECT sum(revenue) FROM fct_sales)").fetchone()
    assert mart == pytest.approx(fact, abs=1)


def test_every_customer_has_one_segment(con):
    rows, customers = con.execute("""SELECT count(*), count(DISTINCT customer_id) FROM mart_customer_rfm""").fetchone()
    assert rows == customers
    assert con.execute("SELECT count(*) FROM mart_customer_rfm WHERE segment IS NULL").fetchone()[0] == 0


def test_retention_rates_are_shares(con):
    assert con.execute("SELECT count(*) FROM mart_cohort_retention WHERE retention_rate NOT BETWEEN 0 AND 1").fetchone()[0] == 0
