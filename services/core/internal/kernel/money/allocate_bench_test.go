package money

import "testing"

func BenchmarkAllocate_Equal3(b *testing.B) {
	total := FromRials(1000001)
	weights := []int64{1, 1, 1}
	b.ReportAllocs()
	for i := 0; i < b.N; i++ {
		if _, err := Allocate(total, weights); err != nil {
			b.Fatal(err)
		}
	}
}

func BenchmarkAllocate_Weighted20(b *testing.B) {
	total := FromRials(987654321)
	weights := make([]int64, 20)
	for i := range weights {
		weights[i] = int64((i + 1) * 100)
	}
	b.ReportAllocs()
	for i := 0; i < b.N; i++ {
		if _, err := Allocate(total, weights); err != nil {
			b.Fatal(err)
		}
	}
}
