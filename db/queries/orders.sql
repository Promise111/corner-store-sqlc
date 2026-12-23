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
    COALESCE(SUM(order_items.quantity::bigint * order_items.unit_price_kobo), 0) AS total_kobo 
FROM orders 
LEFT JOIN order_items ON order_items.order_id = orders.id 
WHERE orders.id = $1 
GROUP BY orders.id;

-- name: ListOrdersByStatus :many
SELECT id, customer_id, status, placed_at, paid_at, cancelled_at, updated_at, created_at 
FROM orders 
WHERE status::text = ANY(sqlc.slice('statuses')::order_status[]) 
ORDER BY created_at DESC 
LIMIT sqlc.arg('limit') OFFSET sqlc.arg('offset');