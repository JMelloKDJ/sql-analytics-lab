WITH dadosc AS (
    SELECT  
        customer_id,
        CAST(DATE_TRUNC('month', MIN(order_date)) AS DATE) AS cohort_date
    FROM orders
    WHERE order_status = 'delivered'
    GROUP BY customer_id
),
cohort_sizes AS (
    SELECT
        cohort_date,
        COUNT(*) AS cohort_size
    FROM dadosc
    GROUP BY cohort_date
),
month_consumidor AS (
    SELECT 
        o.customer_id,
        d.cohort_date,
        (
            (EXTRACT(YEAR FROM o.order_date) - EXTRACT(YEAR FROM d.cohort_date)) * 12
            + (EXTRACT(MONTH FROM o.order_date) - EXTRACT(MONTH FROM d.cohort_date))
        )::int AS month_number
    FROM orders AS o
    INNER JOIN dadosc AS d
        ON d.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
)
SELECT 
    mc.cohort_date,
    mc.month_number,
    cs.cohort_size,
    COUNT(DISTINCT mc.customer_id) AS active_customers,
    ROUND(COUNT(DISTINCT mc.customer_id) * 100.0 / cs.cohort_size, 2) AS retention_pct
FROM month_consumidor AS mc
INNER JOIN cohort_sizes AS cs
    ON mc.cohort_date = cs.cohort_date
WHERE mc.month_number BETWEEN 0 AND 12
GROUP BY mc.cohort_date, mc.month_number, cs.cohort_size
ORDER BY mc.cohort_date, mc.month_number;