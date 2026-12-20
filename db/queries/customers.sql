-- name: CreateCustomer :one
INSERT INTO customers (email, name, phone) 
VALUES (sqlc.arg('email'), sqlc.arg('name'), sqlc.arg('phone')) 
RETURNING id, email, name, phone, created_at, updated_at;

-- name: GetCustomer :one
SELECT id, email, name, phone, created_at, updated_at 
FROM customers 
WHERE id = $1;