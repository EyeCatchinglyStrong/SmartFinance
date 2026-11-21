package sync

import (
	"testing"
	"time"
)

func BenchmarkCompareLWW(b *testing.B) {
	t0 := time.Date(2026, 11, 20, 10, 0, 0, 0, time.UTC)
	cur := LWWVersion{UpdatedAt: t0, Version: 2, DeviceID: "01900000-0000-7000-8000-000000000001"}
	inc := LWWVersion{UpdatedAt: t0, Version: 2, DeviceID: "01900000-0000-7000-8000-000000000002"}
	b.ReportAllocs()
	for i := 0; i < b.N; i++ {
		_ = CompareLWW(cur, inc)
	}
}
