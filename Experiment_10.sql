-- EXPERIMENT 10: QUERY OPTIMIZATION
-- MySQL 8.x
-- Run in the Experiment 3 database.
-- Run table creation and data generation only once.

-- 1. Create sales orders table
CREATE TABLE sales_orders (
    order_id INT PRIMARY KEY,
    order_date DATE NOT NULL,
    customer_id INT NOT NULL,
    customer_name VARCHAR(60),
    region VARCHAR(20),
    status VARCHAR(15),
    category VARCHAR(30),
    amount DECIMAL(10,2)
);

-- 2. Generate a dataset with 10,000 rows
SET SESSION cte_max_recursion_depth = 11000;

INSERT INTO sales_orders
WITH RECURSIVE seq AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM seq WHERE n < 10000
)
SELECT n,
       DATE_ADD('2024-01-01', INTERVAL MOD(n,1096) DAY),
       MOD(n,800) + 1,
       CONCAT('Customer ',MOD(n,800)+1),
       ELT(MOD(n,4)+1,'North','South','East','West'),
       ELT(MOD(n,4)+1,'Pending','Shipped','Delivered','Cancelled'),
       ELT(MOD(n,5)+1,'Electronics','Books','Clothing','Home','Sports'),
       100 + MOD(n*29,9500) / 10
FROM seq;

SELECT COUNT(*) AS total_rows FROM sales_orders;

-- 3. Slow query 1: function on date (before optimization)
EXPLAIN
SELECT COUNT(*)
FROM sales_orders
WHERE YEAR(order_date) = 2026;

-- 4. Slow query 2: multiple filters (before optimization)
EXPLAIN
SELECT order_id, customer_name, amount
FROM sales_orders
WHERE status = 'Delivered'
  AND region = 'North';

-- 5. Slow query 3: grouping (before optimization)
EXPLAIN
SELECT customer_id, SUM(amount) AS total_sales
FROM sales_orders
GROUP BY customer_id
ORDER BY total_sales DESC
LIMIT 10;

-- 6. Slow query 4: function on region (before optimization)
EXPLAIN
SELECT COUNT(*)
FROM sales_orders
WHERE UPPER(region) = 'NORTH';

-- 7. Slow query 5: date extraction (before optimization)
EXPLAIN
SELECT order_id, customer_id, amount
FROM sales_orders
WHERE MONTH(order_date) = 6
  AND DAY(order_date) = 15;

-- 8. Create indexes and update statistics
CREATE INDEX idx_order_date
ON sales_orders(order_date);

CREATE INDEX idx_status_region
ON sales_orders(status, region);

CREATE INDEX idx_customer
ON sales_orders(customer_id);

CREATE INDEX idx_region
ON sales_orders(region);

ANALYZE TABLE sales_orders;

-- 9. Optimized query 1: date range
EXPLAIN
SELECT COUNT(*)
FROM sales_orders
WHERE order_date >= '2026-01-01'
  AND order_date <  '2027-01-01';

-- 10. Optimized query 2: composite index
EXPLAIN
SELECT order_id, customer_name, amount
FROM sales_orders
WHERE status = 'Delivered'
  AND region = 'North';

-- 11. Optimized query 3: grouping
EXPLAIN
SELECT customer_id, SUM(amount) AS total_sales
FROM sales_orders
GROUP BY customer_id
ORDER BY total_sales DESC
LIMIT 10;

-- 12. Optimized query 4: region index
EXPLAIN
SELECT COUNT(*)
FROM sales_orders
WHERE region = 'North';

-- 13. Optimized query 5: date range rewrite
EXPLAIN
SELECT order_id, customer_id, amount
FROM sales_orders
WHERE order_date >= '2026-06-15'
  AND order_date <  '2026-06-16';

-- 14. Measure actual execution details
-- The experiment shows this representative EXPLAIN ANALYZE query.
-- Capture before-index and after-index timings separately for a fair comparison.
EXPLAIN ANALYZE
SELECT order_id, customer_name, amount
FROM sales_orders
WHERE status = 'Delivered'
  AND region = 'North';
