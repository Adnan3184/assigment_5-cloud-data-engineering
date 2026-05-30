-- ============================================================
-- Q1. Non-Clustered Index on brand_id
-- ============================================================

CREATE NONCLUSTERED INDEX IX_products_brand_id
ON production.products (brand_id);

SELECT product_id,
       product_name,
       list_price
FROM production.products
WHERE brand_id = 3;



-- ============================================================
-- Q2. Index on order_date
-- ============================================================

CREATE NONCLUSTERED INDEX IX_orders_order_date
ON sales.orders (order_date);

SELECT order_id,
       customer_id,
       order_date
FROM sales.orders
WHERE order_date BETWEEN '2018-01-01' AND '2018-06-30';



-- ============================================================
-- Q3. View for Pending & Processing Orders
-- ============================================================

CREATE VIEW vw_pending_processing_orders
AS
SELECT
    o.order_id,
    c.first_name + ' ' + c.last_name AS customer_name,
    c.phone,
    c.email,
    o.order_date,
    CASE o.order_status
        WHEN 1 THEN 'Pending'
        WHEN 2 THEN 'Processing'
    END AS order_status
FROM sales.orders o
JOIN sales.customers c
    ON o.customer_id = c.customer_id
WHERE o.order_status IN (1,2);

GO

SELECT *
FROM vw_pending_processing_orders;



-- ============================================================
-- Q4. Stock Monitoring View
-- ============================================================

CREATE VIEW vw_store_inventory
AS
SELECT
    s.store_name,
    p.product_name,
    b.brand_name,
    c.category_name,
    st.quantity
FROM production.stocks st
JOIN sales.stores s
    ON st.store_id = s.store_id
JOIN production.products p
    ON st.product_id = p.product_id
JOIN production.brands b
    ON p.brand_id = b.brand_id
JOIN production.categories c
    ON p.category_id = c.category_id;

GO

SELECT *
FROM vw_store_inventory
WHERE quantity < 3;



-- ============================================================
-- Q5. Top 2 Best-Selling Products Per Store
-- ============================================================

WITH sales_cte AS
(
    SELECT
        o.store_id,
        oi.product_id,
        SUM(oi.quantity) AS total_quantity
    FROM sales.orders o
    JOIN sales.order_items oi
        ON o.order_id = oi.order_id
    GROUP BY
        o.store_id,
        oi.product_id
),
rank_cte AS
(
    SELECT *,
           RANK() OVER(
               PARTITION BY store_id
               ORDER BY total_quantity DESC
           ) AS product_rank
    FROM sales_cte
)

SELECT *
FROM rank_cte
WHERE product_rank <= 2
ORDER BY store_id, product_rank;



-- ============================================================
-- Q6. 2nd Most Expensive Product In Each Category
-- ============================================================

WITH cte_price AS
(
    SELECT
        category_id,
        product_name,
        list_price,
        DENSE_RANK() OVER(
            PARTITION BY category_id
            ORDER BY list_price DESC
        ) AS price_rank
    FROM production.products
)

SELECT *
FROM cte_price
WHERE price_rank = 2;



-- ============================================================
-- Q7. Find Duplicate Customers
-- ============================================================

WITH duplicate_cte AS
(
    SELECT *,
           ROW_NUMBER() OVER(
               PARTITION BY first_name,
                            last_name,
                            phone
               ORDER BY customer_id
           ) AS rn
    FROM test_customers
)

SELECT *
FROM duplicate_cte
WHERE rn > 1;



-- ============================================================
-- Q8. Monthly Revenue Growth Report (2017)
-- ============================================================

WITH monthly_sales AS
(
    SELECT
        MONTH(o.order_date) AS sales_month,
        SUM(
            oi.quantity *
            oi.list_price *
            (1 - oi.discount)
        ) AS net_sales
    FROM sales.orders o
    JOIN sales.order_items oi
        ON o.order_id = oi.order_id
    WHERE YEAR(o.order_date) = 2017
    GROUP BY MONTH(o.order_date)
)

SELECT
    sales_month,
    net_sales,
    LAG(net_sales) OVER(
        ORDER BY sales_month
    ) AS previous_month_sales,
    net_sales -
    LAG(net_sales) OVER(
        ORDER BY sales_month
    ) AS difference
FROM monthly_sales
ORDER BY sales_month;



-- ============================================================
-- Q9. Compare Product Price With Next Cheaper Product
-- ============================================================

SELECT
    category_id,
    product_name,
    list_price,
    LEAD(list_price) OVER(
        PARTITION BY category_id
        ORDER BY list_price DESC
    ) AS next_lower_price
FROM production.products
ORDER BY category_id,
         list_price DESC;



-- ============================================================
-- Q10. COALESCE Example
-- ============================================================

SELECT
    first_name + ' ' + last_name AS customer_name,
    COALESCE(phone,
             email,
             'No Contact Info') AS contact_info,
    email
FROM sales.customers
ORDER BY last_name,
         first_name;