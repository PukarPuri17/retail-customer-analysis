"""Build the DuckDB warehouse from the staged Parquet file and export every mart to CSV."""
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parents[1]
STAGED = ROOT / "data" / "staging" / "transactions.parquet"
WAREHOUSE = ROOT / "data" / "warehouse.duckdb"
SQL_DIR = ROOT / "sql"
OUTPUTS = ROOT / "outputs"


def build(con: duckdb.DuckDBPyConnection) -> None:
    """Run every SQL model in order against a connection that has a raw_transactions view."""
    for sql_file in sorted(SQL_DIR.glob("*.sql")):
        con.execute(sql_file.read_text(encoding="utf-8"))


def main() -> None:
    con = duckdb.connect(str(WAREHOUSE))
    con.execute(f"CREATE OR REPLACE VIEW raw_transactions AS SELECT * FROM read_parquet('{STAGED.as_posix()}')")
    build(con)
    OUTPUTS.mkdir(exist_ok=True)
    marts = [r[0] for r in con.execute(
        "SELECT table_name FROM information_schema.tables WHERE table_name LIKE 'mart_%' ORDER BY 1").fetchall()]
    for mart in marts:
        con.execute(f"COPY {mart} TO '{(OUTPUTS / mart).as_posix()}.csv' (HEADER)")
    # Clean sales lines for Excel and Power BI (customer-level rows only, one per invoice line).
    con.execute(f"COPY (SELECT * FROM fct_sales ORDER BY invoice_date) TO '{(OUTPUTS / 'fct_sales').as_posix()}.csv' (HEADER)")
    print("built:", ", ".join(marts))


if __name__ == "__main__":
    main()
