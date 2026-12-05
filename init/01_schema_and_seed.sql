-- Schema e seed determinístico para o laboratório SQL Analítico Avançado
-- 100.000 clientes (2023-2024, 10 UFs) e 1.200.000 pedidos (2023-2025)
-- Sem índices secundários em orders para benchmark limpo de Seq Scan

SELECT setseed(0.42);

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    signup_date DATE NOT NULL,
    state CHAR(2) NOT NULL
);

CREATE TABLE orders (
    order_id BIGSERIAL PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id),
    order_status VARCHAR(20) NOT NULL,
    order_date TIMESTAMP NOT NULL,
    amount NUMERIC(10,2) NOT NULL,
    category VARCHAR(30) NOT NULL
);

INSERT INTO customers (customer_id, signup_date, state)
SELECT
    g AS customer_id,
    DATE '2023-01-01' + FLOOR(random() * 731)::int AS signup_date,
    (ARRAY['BA', 'SP', 'RJ', 'MG', 'PR', 'SC', 'RS', 'PE', 'CE', 'DF'])[1 + FLOOR(random() * 10)::int] AS state
FROM generate_series(1, 100000) AS g;

INSERT INTO orders (customer_id, order_status, order_date, amount, category)
SELECT
    1 + FLOOR(random() * 100000)::int AS customer_id,
    CASE
        WHEN r_status < 0.92 THEN 'delivered'
        WHEN r_status < 0.97 THEN 'shipped'
        ELSE 'canceled'
    END AS order_status,
    TIMESTAMP '2023-01-01 00:00:00' + (random() * (EXTRACT(EPOCH FROM TIMESTAMP '2025-12-31 23:59:59' - TIMESTAMP '2023-01-01 00:00:00')))::bigint * INTERVAL '1 second' AS order_date,
    ROUND((15 + random() * 985)::numeric, 2) AS amount,
    (ARRAY['eletronicos', 'livros', 'casa', 'moda', 'esportes'])[1 + FLOOR(random() * 5)::int] AS category
FROM (
    SELECT random() AS r_status
    FROM generate_series(1, 1200000)
) AS s;

ANALYZE customers;
ANALYZE orders;
