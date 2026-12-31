package main

import (
	"context"
	"log"

	"github.com/Promise111/corner-store-sqlc/internal/db"
	"github.com/jackc/pgx/v5/pgxpool"
)

func main() {
	ctx := context.Background()

	pool, err := pgxpool.New(ctx, "")
	if err != nil {
		log.Fatal(err)
	}
	defer pool.Close()
	if err := pool.Ping(ctx); err != nil {
		log.Fatal(err)
	}

	queries := db.New(pool)
	orders := db.New(pool)
}
