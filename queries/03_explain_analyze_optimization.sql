-- Desafio 03: Diagnóstico e otimização de consultas analíticas com EXPLAIN (ANALYZE, BUFFERS).
-- Objetivo: Medir baseline em Seq Scan limpo e comparar ganhos após criação estratégica de índices.
-- Não SARGable
EXPLAIN (ANALYZE, BUFFERS)
    (SELECT 
            COUNT(*) AS qtd_pedidos,
            SUM(amount) AS receita_total
    FROM orders
    WHERE EXTRACT(YEAR FROM order_date) = 2025 
        AND order_status = 'delivered' 
            AND category = 'eletronicos')
    ;

-- Otimizar com índices
CREATE INDEX idx_orders_cat_status_date_inc
ON orders (category, order_status, order_date)
INCLUDE (amount);

VACUUM ANALYZE orders;

-- SARGable
EXPLAIN (ANALYZE, BUFFERS)
    SELECT 
            COUNT(*) AS qtd_pedidos,
            SUM(amount) AS receita_total
    FROM orders
    WHERE order_date >= '2025-01-01'
        AND order_date < '2026-01-01'
        AND order_status = 'delivered' 
            AND category = 'eletronicos'
    ;

/*
===============================================================================
BENCHMARK REAL — EXPLAIN (ANALYZE, BUFFERS) em warm cache (1.200.000 linhas)
===============================================================================

-- Estágio 1: Baseline (sem índice + não-SARGable com EXTRACT(YEAR ...))
Finalize Aggregate  (actual time=53.003..56.663 rows=1 loops=1)
  Buffers: shared hit=11455
  -> Gather (Workers Planned: 2, Workers Launched: 2)
       -> Parallel Seq Scan on orders (actual time=0.020..47.295 rows=24622 loops=3)
            Filter: (order_status = 'delivered' AND category = 'eletronicos' AND EXTRACT(year FROM order_date) = 2025)
            Rows Removed by Filter: 375378
Planning Time: 0.417 ms
Execution Time: 56.733 ms

-- Estágio 2: Com índice covering + não-SARGable (EXTRACT(YEAR ...))
Finalize Aggregate  (actual time=30.371..32.468 rows=1 loops=1)
  Buffers: shared hit=1587
  -> Gather (Workers Planned: 2, Workers Launched: 2)
       -> Parallel Index Only Scan using idx_orders_cat_status_date_inc on orders (actual time=14.429..24.331 rows=24622 loops=3)
            Index Cond: (category = 'eletronicos' AND order_status = 'delivered')
            Filter: (EXTRACT(year FROM order_date) = 2025)
            Rows Removed by Filter: 49127
            Heap Fetches: 0
Planning Time: 1.405 ms
Execution Time: 32.593 ms  (-42.5% tempo | -86.1% buffers vs Baseline)

-- Estágio 3: Com índice covering + SARGable (order_date >= '2025-01-01' AND < '2026-01-01')
Aggregate  (actual time=18.996..18.998 rows=1 loops=1)
  Buffers: shared hit=531
  -> Index Only Scan using idx_orders_cat_status_date_inc on orders (actual time=0.053..13.032 rows=73867 loops=1)
       Index Cond: (category = 'eletronicos' AND order_status = 'delivered' AND order_date >= '2025-01-01' AND order_date < '2026-01-01')
       Heap Fetches: 0
Planning Time: 0.165 ms
Execution Time: 19.050 ms  (-66.4% tempo | -95.4% buffers vs Baseline)
*/
