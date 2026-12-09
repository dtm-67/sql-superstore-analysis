"""Load the flat Global Superstore CSV into a normalised SQLite database.

Usage:  python scripts/load_data.py
Creates superstore.db in the project root.
"""
import csv
import sqlite3
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CSV_PATH = ROOT / "data" / "global_superstore_sample.csv"
DB_PATH = ROOT / "superstore.db"
SCHEMA = ROOT / "sql" / "01_schema.sql"


def iso(d: str) -> str:
    """Convert M/D/YYYY to YYYY-MM-DD so SQLite date functions work."""
    return datetime.strptime(d, "%m/%d/%Y").strftime("%Y-%m-%d")


def main():
    con = sqlite3.connect(DB_PATH)
    con.executescript(SCHEMA.read_text())

    customers, products, orders, items = {}, {}, {}, []
    with open(CSV_PATH, encoding="latin-1", newline="") as f:
        reader = csv.DictReader(f)
        reader.fieldnames = [c.replace("ï»¿", "").strip() for c in reader.fieldnames]
        for r in reader:
            customers[r["Customer ID"]] = (r["Customer ID"], r["Customer Name"], r["Segment"])
            products[r["Product ID"]] = (r["Product ID"], r["Product Name"], r["Category"], r["Sub-Category"])
            orders[r["Order ID"]] = (
                r["Order ID"], r["Customer ID"], iso(r["Order Date"]), iso(r["Ship Date"]),
                r["Ship Mode"], r["Order Priority"], r["City"], r["State"], r["Country"],
                r["Region"], r["Market"],
            )
            items.append((
                int(r["Row ID"]), r["Order ID"], r["Product ID"], float(r["Sales"]),
                int(r["Quantity"]), float(r["Discount"]), float(r["Profit"]), float(r["Shipping Cost"]),
            ))

    con.executemany("INSERT INTO customers VALUES (?,?,?)", customers.values())
    con.executemany("INSERT INTO products VALUES (?,?,?,?)", products.values())
    con.executemany("INSERT INTO orders VALUES (?,?,?,?,?,?,?,?,?,?,?)", orders.values())
    con.executemany("INSERT INTO order_items VALUES (?,?,?,?,?,?,?,?)", items)
    con.commit()

    for t in ["customers", "products", "orders", "order_items"]:
        n = con.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0]
        print(f"{t:<12} {n:>5} rows")
    con.close()


if __name__ == "__main__":
    main()
