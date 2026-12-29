-- name: CreateProduct :one
INSERT INTO products (sku, name, price_kobo, stock, category) 
VALUES (
    sqlc.arg('sku'),
    sqlc.arg('name'),
    sqlc.arg('price_kobo'),
    sqlc.arg('stock'),
    sqlc.arg('category')
)
RETURNING id, sku, name, price_kobo, stock, category, archived_at, created_at, updated_at;

-- name: GetProduct :one
SELECT id, sku, name, price_kobo, stock, category, archived_at, created_at, updated_at 
FROM products 
WHERE id = $1;

-- name: ListProducts :many
SELECT id, sku, name, price_kobo, stock, category, archived_at, created_at, updated_at 
FROM products 
WHERE archived_at IS NULL 
ORDER BY created_at DESC 
LIMIT sqlc.arg('limit') OFFSET sqlc.arg('offset');

-- name: UpdateProduct :one
UPDATE products 
SET 
    name = COALESCE(sqlc.narg('name'), name),
    price_kobo = COALESCE(sqlc.narg('price_kobo'), price_kobo),
    category = COALESCE(sqlc.narg('category'), category),
    updated_at = NOW()
WHERE id = sqlc.arg('id') 
    AND archived_at IS NULL 
RETURNING id, sku, name, price_kobo, stock, category, archived_at, created_at, updated_at;

-- name: ArchiveProduct :execrows
UPDATE products 
SET 
    archived_at = NOW(), 
    updated_at = NOW() 
WHERE id = sqlc.arg('id') 
AND archived_at IS NULL;

-- name: ListProductsByCategory :many
SELECT id, sku, name, price_kobo, stock, category, archived_at, created_at, updated_at 
FROM products 
WHERE category = ANY(sqlc.slice('categories')) 
AND archived_at IS NULL 
ORDER by created_at;

-- name: GetProductForUpdate :one
SELECT id, sku, name, price_kobo, stock, category, archived_at, created_at, updated_at 
FROM products 
WHERE id = $1 
FOR UPDATE;

-- name: DecrementProductStock :execrows
UPDATE products 
SET 
    stock = stock - sqlc.arg('quantity'),
    updated_at = NOW()
WHERE id = sqlc.arg('id')
 AND archived_at IS NULL 
 AND stock >= sqlc.arg('quantity');

-- name: RestockProduct :execrows
UPDATE products 
SET 
    stock = stock + sqlc.arg('quantity'), 
    updated_at = NOW() 
WHERE id = sqlc.arg('id');