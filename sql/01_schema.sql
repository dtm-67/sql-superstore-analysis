-- Normalised schema for the Global Superstore sample
-- The raw CSV is one flat table; it is split into 4 tables to remove repetition.

DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    customer_id   TEXT PRIMARY KEY,
    customer_name TEXT NOT NULL,
    segment       TEXT NOT NULL            -- Consumer / Corporate / Home Office
);

CREATE TABLE products (
    product_id    TEXT PRIMARY KEY,
    product_name  TEXT NOT NULL,
    category      TEXT NOT NULL,
    sub_category  TEXT NOT NULL
);

CREATE TABLE orders (
    order_id       TEXT PRIMARY KEY,
    customer_id    TEXT NOT NULL REFERENCES customers(customer_id),
    order_date     DATE NOT NULL,          -- stored as YYYY-MM-DD
    ship_date      DATE NOT NULL,
    ship_mode      TEXT NOT NULL,
    order_priority TEXT NOT NULL,
    city           TEXT,
    state          TEXT,
    country        TEXT NOT NULL,
    region         TEXT NOT NULL,
    market         TEXT NOT NULL
);

CREATE TABLE order_items (
    row_id         INTEGER PRIMARY KEY,
    order_id       TEXT NOT NULL REFERENCES orders(order_id),
    product_id     TEXT NOT NULL REFERENCES products(product_id),
    sales          REAL NOT NULL,
    quantity       INTEGER NOT NULL,
    discount       REAL NOT NULL,
    profit         REAL NOT NULL,
    shipping_cost  REAL NOT NULL
);

CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_items_order     ON order_items(order_id);
CREATE INDEX idx_items_product   ON order_items(product_id);
