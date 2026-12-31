package store

import (
	"bytes"
	"context"
	"fmt"
	"slices"

	"github.com/Promise111/corner-store-sqlc/internal/db"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Line struct {
	ProductID pgtype.UUID
	Quantity  int32
}

type Store struct {
	pool *pgxpool.Pool
	q    *db.Queries
}

func New(pool *pgxpool.Pool) *Store {
	return &Store{pool: pool, q: db.New(pool)}
}

func (s *Store) PlaceOrder(ctx context.Context, customerID pgtype.UUID, lines []Line) (db.Order, error) {
	if len(lines) == 0 {
		return db.Order{}, fmt.Errorf("order has no lines")
	}

	for _, line := range lines {
		if line.Quantity <= 0 {
			return db.Order{}, fmt.Errorf("line quantity must be positive")
		}
	}

	slices.SortFunc(lines, func(a, b Line) int {
		return bytes.Compare(a.ProductID.Bytes[:], b.ProductID.Bytes[:])
	})

	for i := 1; i < len(lines); i++ {
		if lines[i].ProductID == lines[i-1].ProductID {
			return db.Order{}, fmt.Errorf("product listed twice")
		}
	}

	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return db.Order{}, err
	}

	defer tx.Rollback(ctx)

	qtx := s.q.WithTx(tx)

	order, err := qtx.CreateOrder(ctx, customerID)
	if err != nil {
		return order, err
	}

	for _, line := range lines {
		product, err := qtx.GetProductForUpdate(ctx, line.ProductID)
		if err != nil {
			return db.Order{}, err
		}
		if product.ArchivedAt.Valid {
			return db.Order{}, fmt.Errorf("product %s is archived", product.Sku)
		}

		n, err := qtx.DecrementProductStock(ctx, db.DecrementProductStockParams{
			ID:       line.ProductID,
			Quantity: line.Quantity,
		})

		if err != nil {
			return db.Order{}, err
		}

		if n == 0 {
			return db.Order{}, fmt.Errorf("insufficient stock for %s", product.Sku)
		}

		_, err = qtx.CreateOrderItem(ctx, db.CreateOrderItemParams{
			OrderID:       order.ID,
			ProductID:     line.ProductID,
			Quantity:      line.Quantity,
			UnitPriceKobo: product.PriceKobo,
		})

		if err != nil {
			return db.Order{}, err
		}
	}

	return order, tx.Commit(ctx)

}

func (s *Store) CancelOrder(ctx context.Context, orderID pgtype.UUID) error {
	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return err
	}

	defer tx.Rollback(ctx)

	qtx := s.q.WithTx(tx)

	order, err := qtx.GetOrderForUpdate(ctx, orderID)
	if err != nil {
		return err
	}

	if order.CancelledAt.Valid || order.Status == db.OrderStatusCancelled {
		return fmt.Errorf("order %s is cancelled", order.ID)
	}

	lines, err := qtx.ListOrderLines(ctx, orderID)
	if err != nil {
		return err
	}

	slices.SortFunc(lines, func(a, b db.ListOrderLinesRow) int {
		return bytes.Compare(a.OrderItem.ProductID.Bytes[:], b.OrderItem.ProductID.Bytes[:])
	})

	for _, line := range lines {
		_, err = qtx.RestockProduct(ctx, db.RestockProductParams{
			ID:       line.OrderItem.ProductID,
			Quantity: line.OrderItem.Quantity,
		})
		if err != nil {
			return err
		}
	}

	n, err := qtx.MarkOrderCancelled(ctx, orderID)
	if err != nil {
		return err
	}

	if n == 0 {
		return fmt.Errorf("order could not be cancelled")
	}

	return tx.Commit(ctx)
}
