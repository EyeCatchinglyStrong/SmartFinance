package sync

import (
	"time"
)

var tehranLoc = time.FixedZone("Asia/Tehran", 3*3600+30*60)

// ToJalaliYM converts a Gregorian timestamp to a Jalali yyyymm integer in Asia/Tehran (016 R5).
func ToJalaliYM(t time.Time) int {
	tehran := t.In(tehranLoc)
	gy, gm, gd := tehran.Year(), int(tehran.Month()), tehran.Day()
	jy, jm, _ := gregorianToJalali(gy, gm, gd)
	return jy*100 + jm
}

func gregorianToJalali(gy, gm, gd int) (int, int, int) {
	gdm := [12]int{0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334}
	gy2 := gy
	if gm > 2 {
		gy2++
	}
	days := 355666 + 365*gy + ((gy2 + 3) / 4) - ((gy2 + 99) / 100) + ((gy2 + 399) / 400) + gd + gdm[gm-1]
	jy := -1595 + 33*(days/12053)
	days %= 12053
	jy += 4 * (days / 1461)
	days %= 1461
	if days > 365 {
		jy += (days - 1) / 365
		days = (days - 1) % 365
	}
	var jm, jd int
	if days < 186 {
		jm = 1 + days/31
		jd = 1 + (days % 31)
	} else {
		jm = 7 + (days-186)/30
		jd = 1 + ((days - 186) % 30)
	}
	return jy, jm, jd
}
