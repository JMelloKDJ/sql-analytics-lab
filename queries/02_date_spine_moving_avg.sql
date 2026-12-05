-- Desafio 02: Série temporal contínua (date spine) com preenchimento de dias zerados e média móvel.
-- Objetivo: Usar WITH RECURSIVE para gerar calendário diário e calcular média móvel sobre fatias esparsas.

WITH RECURSIVE calendar AS (
        SELECT CAST('2025-01-01' AS DATE) AS data 
        UNION ALL
        SELECT CAST((data + INTERVAL '1 day') AS DATE) AS data
        FROM calendar
        WHERE data < CAST('2025-12-31' AS DATE) 
),

 livros_cancelados AS (
        SELECT 
                c.customer_id,
                order_id,
                order_status,
                cast(order_date AS date) AS order_date,
                amount,
                category,
                signup_date,
                state
        FROM orders AS o
        INNER JOIN customers AS c
        ON o.customer_id = c.customer_id
        WHERE o.order_date >= '2025-01-01' 
                AND o.order_date < '2026-01-01'
                 AND order_status = 'canceled'
                  AND category = 'livros'
                   AND state = 'BA'
 )

SELECT 
        data,
        sum(coalesce(amount,0)) AS vendasnodia,
        avg(coalesce(sum(amount),0)) OVER (ORDER by data ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) as avgmrw,
        avg(coalesce(sum(amount),0)) OVER (ORDER by data RANGE BETWEEN INTERVAL '6 days' PRECEDING AND CURRENT ROW) as avgmrb
FROM calendar AS c

LEFT JOIN livros_cancelados AS lc
ON data = cast(order_date AS date)

GROUP BY data
ORDER BY data
;