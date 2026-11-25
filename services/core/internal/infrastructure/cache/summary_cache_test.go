package cache

import (
	"context"
	"sync/atomic"
	"testing"
	"time"

	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestSummaryCache_TTLAndInvalidation(t *testing.T) {
	sc := NewSummaryCache(NewInMemoryKVStore(), 50*time.Millisecond)
	uid := uuidv7.New()
	var loads atomic.Int32
	loader := func(context.Context) ([]byte, error) {
		loads.Add(1)
		return []byte(`{"expense_rials":1000}`), nil
	}

	_, err := sc.GetOrLoad(context.Background(), uid, "1405-08", loader)
	require.NoError(t, err)
	_, err = sc.GetOrLoad(context.Background(), uid, "1405-08", loader)
	require.NoError(t, err)
	require.Equal(t, int32(1), loads.Load())

	// Invalidate hook forces reload
	require.NoError(t, sc.InvalidateMonth(context.Background(), uid, "1405-08"))
	_, err = sc.GetOrLoad(context.Background(), uid, "1405-08", loader)
	require.NoError(t, err)
	require.Equal(t, int32(2), loads.Load())

	// TTL expiry forces reload
	time.Sleep(60 * time.Millisecond)
	_, err = sc.GetOrLoad(context.Background(), uid, "1405-08", loader)
	require.NoError(t, err)
	require.Equal(t, int32(3), loads.Load())
}
