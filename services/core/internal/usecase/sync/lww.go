package sync

import (
	"time"
)

// LWWOutcome represents the result of comparing an incoming write against current state.
type LWWOutcome string

const (
	LWWApply LWWOutcome = "apply"
	LWWStale LWWOutcome = "stale"
	LWWNoop  LWWOutcome = "noop"
)

// LWWVersion captures the lexicographic LWW tuple (updated_at, version, device_id).
type LWWVersion struct {
	UpdatedAt time.Time `json:"updated_at"`
	Version   int64     `json:"version"`
	DeviceID  string    `json:"device_id"`
	Deleted   bool      `json:"deleted"`
}

// CompareLWW compares incoming against current using (updated_at, version, device_id) lexicographically (016 R1).
func CompareLWW(current, incoming LWWVersion) LWWOutcome {
	curTS := current.UpdatedAt.UTC()
	incTS := incoming.UpdatedAt.UTC()
	if incTS.After(curTS) {
		return LWWApply
	}
	if incTS.Before(curTS) {
		return LWWStale
	}
	if incoming.Version > current.Version {
		return LWWApply
	}
	if incoming.Version < current.Version {
		return LWWStale
	}
	if incoming.DeviceID > current.DeviceID {
		return LWWApply
	}
	if incoming.DeviceID < current.DeviceID {
		return LWWStale
	}
	return LWWNoop
}
