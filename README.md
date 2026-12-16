# corner-store-sqlc

A small Go shop API using sqlc and Postgres. It is a short proof of work for the sqlc features used in ordinary CRUD: typed queries, joins, aggregates, and transactions.

## Scope

The API is a corner shop with four tables: customers, products, orders, and order items.

- Customers have an email, a name, and an optional phone.
- Products have a sku, a price in kobo, a stock count, a category, and an archive time. Archiving hides a product from the lists and leaves the row in place so past orders still resolve.
- An order belongs to one customer. Its status is a Postgres enum: `pending`, `paid`, or `cancelled`. `paid_at` and `cancelled_at` stay consistent with that status.
- Each order item snapshots `unit_price_kobo` at sale time, so a later price change does not rewrite the order. A product appears at most once on an order.
- Placing an order inserts the order and its lines and decrements stock in one transaction. The sale fails when any line would drive stock below zero.
- Cancelling an order marks it cancelled and puts the stock back, also in one transaction.

Money is an integer number of kobo. Customer and order ids are UUIDs. Product and line ids are `BIGINT`.

### What this exercises in sqlc and Postgres

- A schema and annotated queries, generated with sqlc for `pgx/v5`.
- `:one`, `:many`, `:exec`, and `:execrows`, including `RETURNING`.
- Nullable columns, nullable arguments (`sqlc.narg`), and partial updates with `COALESCE`.
- Joins, `sqlc.embed`, and `sqlc.slice`.
- A `SUM` of line totals for an order.
- A Postgres enum generated as a Go type.
- Transactions through `pgxpool` and `Queries.WithTx`, locking the products being sold with `SELECT … FOR UPDATE`.
- A connection pool with explicit limits and a health check.
- List endpoints with limit/offset pagination.
- HTTP handlers that depend on the generated `Querier` interface.

HTTP is the Go standard library. Postgres runs in Docker Compose.

## Out of scope

A frontend, authentication, payment processing, and sqlc plugins or custom code generators.
