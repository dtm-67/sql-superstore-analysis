# Global Superstore Sales & Shipping Analysis (SQL)

SQL analysis of a global retailer's orders. It covers **sales performance, profitability, discount impact and shipping/logistics efficiency**. The flat CSV is normalised into a 4-table SQLite database, and 12 business questions are answered with SQL.

**SQL skills shown:** joins · aggregations · `CASE` · subqueries · CTEs (`WITH`) · window functions (`LAG`, `ROW_NUMBER`, `NTILE`, running totals) · `HAVING` · date functions · schema design with primary/foreign keys and indexes.

## Database design
```
customers (customer_id PK, customer_name, segment)
    │ 1
    │ ∞
orders (order_id PK, customer_id FK, order_date, ship_date, ship_mode,
        order_priority, city, state, country, region, market)
    │ 1
    │ ∞
order_items (row_id PK, order_id FK, product_id FK, sales, quantity,
             discount, profit, shipping_cost)
    │ ∞
    │ 1
products (product_id PK, product_name, category, sub_category)
```
Loaded: 800 customers · 529 products · 867 orders · 1,000 order lines (2012-2015).

## Key findings
| # | Question | Answer |
|---|---|---|
| Q1 | Overall performance | **$1.71M sales, $289K profit, 16.9% margin**, average order value $1,973 |
| Q2 | Growth | Sales grew every year: **+20% → +30% → +33%** (2013-2015) |
| Q3 | Biggest market | **Asia Pacific = 47% of sales**; Africa has the best margin (23.9%) |
| Q5 | Effect of discounts | **No discount: 25% margin. 21-40% discount: -16% margin. Above 40%: -69%**, and every line above 40% loses money |
| Q6 | Shipping cost | Same Day and First Class shipping cost **~22% of sales** vs **10.7%** for Standard Class |
| Q7 | Urgent orders | Critical orders ship in **1.8 days** on average; no Critical order went by Standard Class |
| Q10 | Customer concentration | **Top 10% of customers = 23% of sales**; top 30% = over half |
| Q11 | Loss-making countries | **Pakistan** lost $6.8K on $14K of sales with a 45% average discount |
| Q4 | Weak product lines | **Tables** make only a 7.3% margin despite $179K in sales |

## Recommendations
1. **Cap discounts at 20%.** Above that level most order lines lose money; review the pricing approval process.
2. **Review Pakistan and the Tables sub-category.** Both are driven by heavy discounts.
3. **Charge for premium shipping or set a minimum order value for it.** Same Day and First Class shipping costs more than a fifth of revenue.
4. **Protect the top-decile customers** with account management, since 80 customers bring in almost a quarter of sales.

## Project structure
```
sql-superstore-analysis/
├── data/global_superstore_sample.csv   # raw flat file (1,000 rows)
├── sql/01_schema.sql                   # table definitions
├── sql/02_analysis_queries.sql         # the 12 business queries
├── scripts/load_data.py                # CSV -> normalised SQLite DB
├── scripts/run_queries.py              # runs queries, writes results.md
└── results.md                          # every query with its output table
```

## How to run
Only the Python standard library is needed.
```bash
python scripts/load_data.py     # builds superstore.db
python scripts/run_queries.py   # runs all queries -> results.md
```
The queries are standard SQL and also run in DB Browser for SQLite. Only the date functions (`strftime`, `julianday`) are SQLite-specific.

👉 **See [results.md](results.md) for every query and its output.**

## Data source
A 1,000-row sample of the **Global Superstore** dataset (Tableau's sample retail data), via [yannie28/Global-Superstore](https://github.com/yannie28/Global-Superstore). Because this is a sample rather than the full ~51K rows, totals are lower than in the full dataset and lean towards larger orders.
