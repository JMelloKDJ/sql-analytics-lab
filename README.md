# sql-analytics-lab

Laboratório prático de **SQL Analítico Avançado** em **PostgreSQL 16** com massa sintética determinística de **100.000 clientes** e **1.200.000 pedidos** (2023–2025), estruturado para exercitar retenção por coorte, séries temporais esparsas e otimização de planos de execução com `EXPLAIN (ANALYZE, BUFFERS)`.

## Estrutura do projeto

```text
sql-analytics-lab/
├── docker-compose.yml
├── init/
│   └── 01_schema_and_seed.sql
├── queries/
│   ├── 01_cohort_retention_m0_m12.sql
│   ├── 02_date_spine_moving_avg.sql
│   └── 03_explain_analyze_optimization.sql
└── README.md
```

## Desafios implementados

1. **[`queries/01_cohort_retention_m0_m12.sql`](queries/01_cohort_retention_m0_m12.sql) — Retenção por Coorte (M0–M12):** agrupa clientes por mês de cadastro e calcula a taxa de retenção ativa ao longo dos 12 meses subsequentes.
2. **[`queries/02_date_spine_moving_avg.sql`](queries/02_date_spine_moving_avg.sql) — Date Spine e Média Móvel:** gera calendário diário contínuo com `WITH RECURSIVE` para preencher dias zerados em fatias esparsas (`BA`, `livros`, `canceled` em 2025) e contrasta janelas `ROWS BETWEEN` vs `RANGE BETWEEN`.
3. **[`queries/03_explain_analyze_optimization.sql`](queries/03_explain_analyze_optimization.sql) — Otimização com `EXPLAIN (ANALYZE, BUFFERS)`:** compara o plano de execução antes e depois da criação de índice covering (`INCLUDE (amount)`) e da reescrita de predicado não-SARGable (`EXTRACT(YEAR ...)`) para intervalo SARGable (`>=` e `<`).

## Benchmark de `EXPLAIN (ANALYZE, BUFFERS)`

Medições coletadas em warm cache sobre 1.200.000 linhas em `orders` após `VACUUM ANALYZE orders`:

| Estágio | Tipo de Scan | Execution Time | Buffers (`shared hit`) | Heap Fetches | Redução vs Baseline (Tempo / Buffers) |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **1. Baseline** (sem índice + `EXTRACT`) | `Parallel Seq Scan` (2 workers) | 56,733 ms | 11.455 | N/A | — |
| **2. Índice + não-SARGable** (`EXTRACT`) | `Parallel Index Only Scan` (2 workers) | 32,593 ms | 1.587 | 0 | -42,5% / -86,1% |
| **3. Índice + SARGable** (`>=` e `<`) | `Index Only Scan` (single thread) | 19,050 ms | 531 | 0 | **-66,4% / -95,4%** |

## Como reproduzir

```bash
docker compose up -d
```

Conexão via `psql` dentro do container:

```bash
docker exec -it sql_analytics_lab psql -U jv -d analytics
```

URI de conexão para clientes SQL (VS Code, DBeaver, DataGrip):

```text
postgresql://jv:dev@localhost:5432/analytics
```
