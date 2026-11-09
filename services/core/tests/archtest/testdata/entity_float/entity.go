// Package entity_float is a seeded bad fixture representing an entity storing money in a float64 (violating INV-7).
package entity_float

// BadWalletEntity violates INV-7 by storing monetary amount in a float64.
type BadWalletEntity struct {
	ID     string
	Amount float64
}
