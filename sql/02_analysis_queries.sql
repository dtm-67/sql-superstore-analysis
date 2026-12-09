-- Business analysis queries on the Global Superstore sample
-- Each query starts with a "-- Q<n>:" line (used by scripts/run_queries.py).

-- Q1: Overall KPIs - revenue, profit, margin, orders, customers, average order value
SELECT
    ROUND(SUM(i.sales), 2)                                 AS total_sales,
    ROUND(SUM(i.profit), 2)                                AS total_profit,
    ROUND(100.0 * SUM(i.profit) / SUM(i.sales), 1)         AS profit_margin_pct,
    COUNT(DISTINCT o.order_id)                             AS orders,
    COUNT(DISTINCT o.customer_id)                          AS customers,
    ROUND(SUM(i.sales) / COUNT(DISTINCT o.order_id), 2)    AS avg_order_value
FROM order_items i
JOIN orders o ON o.order_id = i.order_id;

-- Q2: Sales and profit by year, with year-over-year growth (window function LAG)
WITH yearly AS (
    SELECT strftime('%Y', o.order_date) AS year,
           SUM(i.sales)  AS sales,
           SUM(i.profit) AS profit
    FROM order_items i
    JOIN orders o ON o.order_id = i.order_id
    GROUP BY year
)
SELECT year,
       ROUND(sales, 0)  AS sales,
       ROUND(profit, 0) AS profit,
       ROUND(100.0 * (sales - LAG(sales) OVER (ORDER BY year)) / LAG(sales) OVER (ORDER BY year), 1) AS sales_growth_pct
FROM yearly
ORDER BY year;

-- Q3: Performance by market
SELECT o.market,
       COUNT(DISTINCT o.order_id)                      AS orders,
       ROUND(SUM(i.sales), 0)                          AS sales,
       ROUND(SUM(i.profit), 0)                         AS profit,
       ROUND(100.0 * SUM(i.profit) / SUM(i.sales), 1)  AS margin_pct,
       ROUND(100.0 * SUM(i.sales) / (SELECT SUM(sales) FROM order_items), 1) AS share_of_sales_pct
FROM order_items i
JOIN orders o ON o.order_id = i.order_id
GROUP BY o.market
ORDER BY sales DESC;

-- Q4: Sub-categories ranked by profit - which product lines lose money?
SELECT p.category,
       p.sub_category,
       ROUND(SUM(i.sales), 0)                          AS sales,
       ROUND(SUM(i.profit), 0)                         AS profit,
       ROUND(100.0 * SUM(i.profit) / SUM(i.sales), 1)  AS margin_pct
FROM order_items i
JOIN products p ON p.product_id = i.product_id
GROUP BY p.category, p.sub_category
ORDER BY profit ASC;

-- Q5: How discount level affects profit (CASE bucketing)
SELECT CASE
           WHEN discount = 0     THEN '1. No discount'
           WHEN discount <= 0.2  THEN '2. 1-20%'
           WHEN discount <= 0.4  THEN '3. 21-40%'
           ELSE                       '4. Above 40%'
       END                                             AS discount_band,
       COUNT(*)                                        AS line_items,
       ROUND(SUM(sales), 0)                            AS sales,
       ROUND(SUM(profit), 0)                           AS profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 1)      AS margin_pct,
       ROUND(100.0 * SUM(CASE WHEN profit < 0 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_lines_loss_making
FROM order_items
GROUP BY discount_band
ORDER BY discount_band;

-- Q6: Shipping performance by ship mode - days to ship and shipping cost as % of sales
SELECT o.ship_mode,
       COUNT(DISTINCT o.order_id)                                           AS orders,
       ROUND(AVG(julianday(o.ship_date) - julianday(o.order_date)), 2)      AS avg_days_to_ship,
       MAX(julianday(o.ship_date) - julianday(o.order_date))                AS max_days_to_ship,
       ROUND(100.0 * SUM(i.shipping_cost) / SUM(i.sales), 1)               AS shipping_cost_pct_of_sales
FROM orders o
JOIN order_items i ON i.order_id = o.order_id
GROUP BY o.ship_mode
ORDER BY avg_days_to_ship;

-- Q7: Are urgent orders shipped fast enough? Priority vs ship mode (pivot with CASE)
SELECT order_priority,
       COUNT(*)                                                         AS orders,
       SUM(CASE WHEN ship_mode = 'Same Day'       THEN 1 ELSE 0 END)    AS same_day,
       SUM(CASE WHEN ship_mode = 'First Class'    THEN 1 ELSE 0 END)    AS first_class,
       SUM(CASE WHEN ship_mode = 'Second Class'   THEN 1 ELSE 0 END)    AS second_class,
       SUM(CASE WHEN ship_mode = 'Standard Class' THEN 1 ELSE 0 END)    AS standard_class,
       ROUND(AVG(julianday(ship_date) - julianday(order_date)), 2)      AS avg_days_to_ship
FROM orders
GROUP BY order_priority
ORDER BY CASE order_priority WHEN 'Critical' THEN 1 WHEN 'High' THEN 2 WHEN 'Medium' THEN 3 ELSE 4 END;

-- Q8: Top 3 products by sales in each category (window function ROW_NUMBER)
WITH product_sales AS (
    SELECT p.category,
           p.product_name,
           SUM(i.sales)  AS sales,
           SUM(i.profit) AS profit
    FROM order_items i
    JOIN products p ON p.product_id = i.product_id
    GROUP BY p.category, p.product_name
),
ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY category ORDER BY sales DESC) AS rnk
    FROM product_sales
)
SELECT category, rnk, product_name, ROUND(sales, 0) AS sales, ROUND(profit, 0) AS profit
FROM ranked
WHERE rnk <= 3
ORDER BY category, rnk;

-- Q9: Customer segment comparison
SELECT c.segment,
       COUNT(DISTINCT c.customer_id)                                   AS customers,
       ROUND(SUM(i.sales), 0)                                          AS sales,
       ROUND(SUM(i.sales) / COUNT(DISTINCT o.order_id), 0)             AS avg_order_value,
       ROUND(100.0 * SUM(i.profit) / SUM(i.sales), 1)                  AS margin_pct
FROM customers c
JOIN orders o      ON o.customer_id = c.customer_id
JOIN order_items i ON i.order_id    = o.order_id
GROUP BY c.segment
ORDER BY sales DESC;

-- Q10: Revenue concentration - what share of sales comes from the top 10% of customers? (NTILE)
WITH cust AS (
    SELECT o.customer_id, SUM(i.sales) AS sales
    FROM orders o
    JOIN order_items i ON i.order_id = o.order_id
    GROUP BY o.customer_id
),
tiers AS (
    SELECT customer_id, sales, NTILE(10) OVER (ORDER BY sales DESC) AS decile
    FROM cust
)
SELECT decile,
       COUNT(*)                                                         AS customers,
       ROUND(SUM(sales), 0)                                             AS sales,
       ROUND(100.0 * SUM(sales) / (SELECT SUM(sales) FROM cust), 1)     AS share_pct,
       ROUND(SUM(100.0 * SUM(sales) / (SELECT SUM(sales) FROM cust)) OVER (ORDER BY decile), 1) AS cumulative_share_pct
FROM tiers
GROUP BY decile
ORDER BY decile;

-- Q11: Countries that lose money (HAVING) - at least 5 line items
SELECT o.country,
       o.market,
       COUNT(*)                                          AS line_items,
       ROUND(SUM(i.sales), 0)                            AS sales,
       ROUND(SUM(i.profit), 0)                           AS profit,
       ROUND(AVG(i.discount) * 100, 1)                   AS avg_discount_pct
FROM orders o
JOIN order_items i ON i.order_id = o.order_id
GROUP BY o.country, o.market
HAVING COUNT(*) >= 5 AND SUM(i.profit) < 0
ORDER BY profit ASC;

-- Q12: Quarterly sales trend with a running total for the latest year
WITH q AS (
    SELECT strftime('%Y', o.order_date) AS year,
           (CAST(strftime('%m', o.order_date) AS INTEGER) + 2) / 3 AS quarter,
           SUM(i.sales) AS sales
    FROM orders o
    JOIN order_items i ON i.order_id = o.order_id
    GROUP BY year, quarter
)
SELECT year,
       'Q' || quarter                                                     AS quarter,
       ROUND(sales, 0)                                                     AS sales,
       ROUND(SUM(sales) OVER (PARTITION BY year ORDER BY quarter), 0)      AS running_total_ytd
FROM q
WHERE year = (SELECT MAX(strftime('%Y', order_date)) FROM orders)
ORDER BY quarter;
