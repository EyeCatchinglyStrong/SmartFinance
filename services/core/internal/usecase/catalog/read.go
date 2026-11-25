package catalog

import (
	"context"
	"errors"
	"strings"
)

// ErrNoCatalog means nothing has been published yet, for example a database
// that has not been seeded. The controller answers 404.
var ErrNoCatalog = errors.New("catalog: nothing published yet")

// Cache holds serialized responses per (kind, version). The load function runs
// on a miss and concurrent misses share one load. The infrastructure
// CatalogCache implements it; the ETag it returns identifies the bytes.
type Cache interface {
	Load(ctx context.Context, kind string, version int, load func(context.Context) ([]byte, error)) (body []byte, etag string, err error)
}

// Payload is a catalog response. When NotModified is true the device already
// has this version and the body is empty.
type Payload struct {
	Body        []byte
	ETag        string
	NotModified bool
}

// etagMatches implements If-None-Match for GET: a list of tags, weak
// validators compare equal to strong ones, "*" matches anything.
func etagMatches(header, etag string) bool {
	if etag == "" {
		return false
	}
	for _, t := range strings.Split(header, ",") {
		t = strings.TrimPrefix(strings.TrimSpace(t), "W/")
		if t == "*" || t == etag {
			return true
		}
	}
	return false
}
