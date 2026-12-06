CREATE DATABASE IF NOT EXISTS olist_analytics;

USE olist_analytics;

-- Q1. What are Olist's overall baseline KPIs (Total Delivered Orders, Total Revenue, and Average Order Value)?
SELECT 
    COUNT(DISTINCT o.order_id) AS total_delivered_orders,
    ROUND(SUM(oi.total_item_value), 2) AS total_revenue,
    ROUND(SUM(oi.total_item_value) / COUNT(DISTINCT o.order_id), 2) AS avg_order_value
FROM clean_orders AS o
JOIN clean_order_items AS oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered';
-- Q2. How have monthly order volume and gross revenue grown over time?
SELECT 
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.total_item_value), 2) AS monthly_revenue
FROM clean_orders AS o
JOIN clean_order_items AS oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY order_month
ORDER BY order_month;


-- Q3. How strongly do late deliveries hurt customer review scores?
SELECT 
    CASE 
        WHEN o.is_late = 1 THEN 'Late Delivery'
        ELSE 'On-Time Delivery'
    END AS delivery_status,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM clean_orders AS o
JOIN clean_reviews AS r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
GROUP BY delivery_status;


-- Q4. Which top 10 product categories lose the most revenue due to cancellations?
SELECT 
    p.category_english,
    COUNT(DISTINCT o.order_id) AS cancelled_orders,
    ROUND(SUM(oi.total_item_value), 2) AS lost_revenue
FROM clean_orders AS o
JOIN clean_order_items AS oi ON o.order_id = oi.order_id
JOIN clean_products AS p ON oi.product_id = p.product_id
WHERE o.order_status IN ('canceled', 'unavailable')
GROUP BY p.category_english
ORDER BY lost_revenue DESC
LIMIT 10;


-- Q5. Which top 10 states generate the most revenue, and what is their late delivery rate?
SELECT 
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.total_item_value), 2) AS total_revenue,
    ROUND(AVG(o.is_late) * 100, 2) AS late_delivery_pct
FROM clean_orders AS o
JOIN clean_customers AS c ON o.customer_id = c.customer_id
JOIN clean_order_items AS oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY total_revenue DESC
LIMIT 10;


-- Q6. Which payment methods do customers prefer, and how do installments affect transaction volume?
SELECT 
    pay.payment_type,
    COUNT(DISTINCT pay.order_id) AS total_orders,
    ROUND(AVG(pay.payment_installments), 1) AS avg_installments,
    ROUND(SUM(pay.payment_value), 2) AS total_payment_value
FROM clean_payments AS pay
WHERE pay.payment_type != 'not_defined'
GROUP BY pay.payment_type
ORDER BY total_payment_value DESC;


-- Q7. What are the top 10 best-selling product categories by delivered revenue?
SELECT 
    p.category_english,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.total_item_value), 2) AS total_revenue
FROM clean_orders AS o
JOIN clean_order_items AS oi ON o.order_id = oi.order_id
JOIN clean_products AS p ON oi.product_id = p.product_id
WHERE o.order_status = 'delivered'
GROUP BY p.category_english
ORDER BY total_revenue DESC
LIMIT 10;


-- Q8. What percentage of customers are One-Time Buyers vs. Repeat Buyers, and how much do they spend?
WITH customer_counts AS (
    SELECT 
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        SUM(oi.total_item_value) AS total_spend
    FROM clean_customers AS c
    JOIN clean_orders AS o ON c.customer_id = o.customer_id
    JOIN clean_order_items AS oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT 
    CASE 
        WHEN order_count = 1 THEN 'One-Time Buyer' 
        ELSE 'Repeat Buyer' 
    END AS buyer_type,
    COUNT(*) AS total_customers,
    ROUND(AVG(total_spend), 2) AS avg_spend
FROM customer_counts
GROUP BY buyer_type;
