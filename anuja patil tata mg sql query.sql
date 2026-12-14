USE tata1mg_db;

-- 1. Total orders, delivered orders, revenue and AOV for October 2026

SELECT
    COUNT(order_id) AS total_orders
FROM orders
WHERE order_datetime >= '2026-10-01'
  AND order_datetime < '2026-11-01';

SELECT
    COUNT(order_id) AS delivered_orders
FROM orders
WHERE order_status = 'Delivered'
  AND order_datetime >= '2026-10-01'
  AND order_datetime < '2026-11-01';

SELECT
    SUM(order_value) AS delivered_revenue
FROM orders
WHERE order_status = 'Delivered'
  AND order_datetime >= '2026-10-01'
  AND order_datetime < '2026-11-01';

-- AOV = delivered revenue / delivered orders
SELECT
    ROUND(
        SUM(order_value) / NULLIF(COUNT(order_id), 0),
        2
    ) AS AOV
FROM orders
WHERE order_status = 'Delivered'
  AND order_datetime >= '2026-10-01'
  AND order_datetime < '2026-11-01';


-- 2. Top 10 cities by total orders and percentage share of all orders

SELECT
    c.city_name,
    COUNT(o.order_id) AS total_orders,
    CONCAT(
        ROUND(
            COUNT(o.order_id) * 100.0 /
            NULLIF((SELECT COUNT(*) FROM orders), 0),
            2
        ),
        '%'
    ) AS percentage_of_total_orders
FROM cities AS c
JOIN customers AS cu
    ON c.city_id = cu.city_id
JOIN orders AS o
    ON cu.customer_id = o.customer_id
GROUP BY c.city_id, c.city_name
ORDER BY total_orders DESC
LIMIT 10;


-- 3. For each city, percentage of delivered Express orders taking more than 60 minutes
-- Undelivered orders are excluded because they have no delivered_datetime.

WITH express_orders AS (
    SELECT
        c.city_name,
        TIMESTAMPDIFF(
            MINUTE,
            o.order_datetime,
            o.delivered_datetime
        ) AS minutes_taken
    FROM cities AS c
    JOIN customers AS cu
        ON c.city_id = cu.city_id
    JOIN orders AS o
        ON cu.customer_id = o.customer_id
    WHERE o.delivery_type = 'Express'
      AND o.delivered_datetime IS NOT NULL
)
SELECT
    city_name,
    ROUND(
        SUM(CASE WHEN minutes_taken > 60 THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(COUNT(*), 0),
        2
    ) AS percent_of_late_express_orders
FROM express_orders
GROUP BY city_name
ORDER BY percent_of_late_express_orders DESC;


-- 4. Fever & Cold sales: September-October 2025 vs September-October 2026
-- YoY growth is calculated as (2026 sales - 2025 sales) / 2025 sales * 100.

WITH sales_by_city AS (
    SELECT
        c.city_id,
        c.city_name,
        SUM(
            CASE
                WHEN o.order_datetime >= '2025-09-01'
                 AND o.order_datetime < '2025-11-01'
                THEN oi.quantity * oi.unit_price
                ELSE 0
            END
        ) AS sales_2025,
        SUM(
            CASE
                WHEN o.order_datetime >= '2026-09-01'
                 AND o.order_datetime < '2026-11-01'
                THEN oi.quantity * oi.unit_price
                ELSE 0
            END
        ) AS sales_2026
    FROM cities AS c
    JOIN customers AS cu
        ON c.city_id = cu.city_id
    JOIN orders AS o
        ON cu.customer_id = o.customer_id
    JOIN order_items AS oi
        ON o.order_id = oi.order_id
    JOIN products AS p
        ON oi.product_id = p.product_id
    WHERE p.category = 'Fever &cold'
      AND oi.item_status = 'fulfilled'
      AND (
            (o.order_datetime >= '2025-09-01'
             AND o.order_datetime < '2025-11-01')
         OR (o.order_datetime >= '2026-09-01'
             AND o.order_datetime < '2026-11-01')
      )
    GROUP BY c.city_id, c.city_name
)
SELECT
    city_name,
    sales_2025,
    sales_2026,
    ROUND(
        (sales_2026 - sales_2025) * 100.0 /
        NULLIF(sales_2025, 0),
        2
    ) AS yoy_growth_percent
FROM sales_by_city
ORDER BY yoy_growth_percent DESC;
