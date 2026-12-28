-- name: GetOrder :one
SELECT sqlc.embed(orders), sqlc.embed(customers) 
FROM orders 
JOIN customers ON customers.id = orders.customer_id 
WHERE orders.id = $1;

-- name: ListOrderLines :many
SELECT 
    sqlc.embed(order_items),
    products.sku,
    products.name AS product_name 
FROM order_items 
JOIN products ON products.id = order_items.product_id 
WHERE order_items.order_id = $1 
ORDER BY order_items.id;

-- name: GetOrderTotal :one
SELECT 
    orders.id,
    COALESCE(SUM(order_items.quantity::bigint * order_items.unit_price_kobo), 0)::bigint AS total_kobo 
FROM orders 
LEFT JOIN order_items ON order_items.order_id = orders.id 
WHERE orders.id = $1 
GROUP BY orders.id;

-- name: ListOrdersByStatus :many
SELECT id, customer_id, status, placed_at, paid_at, cancelled_at, updated_at 
FROM orders 
WHERE status = ANY(sqlc.slice('statuses')::order_status[]) 
ORDER BY placed_at DESC 
LIMIT sqlc.arg('limit') OFFSET sqlc.arg('offset');

-- name: CreateOrder :one
INSERT INTO orders (customer_id) 
VALUES (sqlc.arg('customer_id')) 
RETURNING id, customer_id, status, placed_at, paid_at, cancelled_at, updated_at;

-- name: CreateOrderItem :one
INSERT INTO order_items (order_id, product_id, quantity, unit_price_kobo) 
VALUES (
    sqlc.arg('order_id'), 
    sqlc.arg('product_id'), 
    sqlc.arg('quantity'), 
    sqlc.arg('unit_price_kobo') 
) 
RETURNING id, order_id, product_id, quantity, unit_price_kobo;

-- name: GetOrderForUpdate :one
SELECT id, customer_id, status, placed_at, paid_at, cancelled_at, updated_at 
FROM orders 
WHERE id = $1 
FOR UPDATE;

-- name: MarkOrderPaid :execrows
UPDATE orders 
SET 
    status = 'paid', 
    paid_at = NOW(), 
    updated_at = NOW() 
WHERE id = $1
 AND status = 'pending';

-- name: MarkOrderCancelled :execrows
UPDATE orders 
SET 
    status = 'cancelled', 
    cancelled_at = NOW(), 
    updated_at = NOW() 
WHERE id = $1 AND 
status IN ('pending', 'paid');