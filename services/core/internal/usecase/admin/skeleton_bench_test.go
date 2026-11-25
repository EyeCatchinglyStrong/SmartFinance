package admin

import (
	"encoding/json"
	"testing"
)

func BenchmarkExtractSkeleton(b *testing.B) {
	msg := "بانک سامان: انتقال پایا به IR120560000000000000001234 مبلغ 5,000,000 ریال تاریخ 1405/08/10 ساعت 14:20"
	b.ReportAllocs()
	for i := 0; i < b.N; i++ {
		_ = extractSkeleton(msg)
	}
}

func BenchmarkLargeJSONEncode(b *testing.B) {
	type item struct {
		ID     string `json:"id"`
		Amount int64  `json:"amount_minor"`
		Note   string `json:"note"`
	}
	batch := make([]item, 500)
	for i := range batch {
		batch[i] = item{ID: "01900000-0000-7000-8000-000000000001", Amount: 2840000, Note: "اسنپ‌فود"}
	}
	b.ReportAllocs()
	for i := 0; i < b.N; i++ {
		if _, err := json.Marshal(batch); err != nil {
			b.Fatal(err)
		}
	}
}
