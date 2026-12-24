-- name: CreateCustomer :one
INSERT INTO customers (email, name, phone) 
VALUES (sqlc.arg('email'), sqlc.arg('name'), sqlc.arg('phone')) 
RETURNING id, email, name, phone, created_at, updated_at;

-- name: GetCustomer :one
SELECT id, email, name, phone, created_at, updated_at 
FROM customers 
WHERE id = $1;

-- name: ListCustomers :many
SELECT id, email, name, phone, created_at, updated_at 
FROM customers 
ORDER BY created_at DESC 
LIMIT sqlc.arg('limit') OFFSET sqlc.arg('offset');

-- name: UpdateCustomer :one
UPDATE customers 
SET 
    name = COALESCE(sqlc.narg('name'), name),
    phone = COALESCE(sqlc.narg('phone'), phone),
    updated_at = NOW() 
WHERE id = sqlc.arg('id') 
RETURNING id, email, name, phone, created_at, updated_at;

-- name: DeleteCustomer :execrows
DELETE FROM customers 
WHERE id = $1;