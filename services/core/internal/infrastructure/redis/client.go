// Package redis provides the shared Redis client used by readiness checks
// (005/T003).
package redis

import (
	"context"
	"errors"
	"strings"

	goredis "github.com/redis/go-redis/v9"
)

// Client wraps a go-redis client and exposes a Ping for readiness checks.
type Client struct {
	rdb *goredis.Client
}

// NewClient parses rawURL (for example redis://redis:6379/0) and returns a Client.
func NewClient(rawURL string) (*Client, error) {
	if strings.TrimSpace(rawURL) == "" {
		return nil, errors.New("redis: empty URL")
	}
	opts, err := goredis.ParseURL(rawURL)
	if err != nil {
		return nil, err
	}
	return &Client{rdb: goredis.NewClient(opts)}, nil
}

// Ping checks Redis connectivity for /readyz.
func (c *Client) Ping(ctx context.Context) error {
	return c.rdb.Ping(ctx).Err()
}

// Raw returns the underlying go-redis client for shared infrastructure stores.
func (c *Client) Raw() *goredis.Client {
	return c.rdb
}

// Close releases the underlying connection pool.
func (c *Client) Close() error {
	return c.rdb.Close()
}
