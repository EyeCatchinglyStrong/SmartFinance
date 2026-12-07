package admin

import (
	"context"
	"time"
)

// AdminStats matches openapi AdminStats (aggregates only, zero per-user data, INV-9).
type AdminStats struct {
	UsersTotal    int64     `json:"users_total"`
	DevicesGuest  int64     `json:"devices_guest"`
	DevicesLinked int64     `json:"devices_linked"`
	OTPSent24h    int64     `json:"otp_sent_24h"`
	OTPFailed24h  int64     `json:"otp_failed_24h"`
	GeneratedAt   time.Time `json:"generated_at"`
}

// StatsRepository reads aggregate system counts from persistence (INV-9).
type StatsRepository interface {
	AggregateCounts(ctx context.Context) (usersTotal, devicesGuest, devicesLinked int64, err error)
}

// StatsService computes aggregate system metrics (005/T021, INV-9).
type StatsService struct {
	repo StatsRepository
	now  func() time.Time
}

// NewStatsService constructs a StatsService. repo may be nil in DB-less test runs.
func NewStatsService(repo StatsRepository) *StatsService {
	return &StatsService{
		repo: repo,
		now:  time.Now,
	}
}

// GetStats returns aggregate user/device/OTP counts without any per-user records (INV-9).
func (s *StatsService) GetStats(ctx context.Context) (*AdminStats, error) {
	out := &AdminStats{
		GeneratedAt: s.now().UTC(),
	}
	if s.repo == nil {
		return out, nil
	}
	u, g, l, err := s.repo.AggregateCounts(ctx)
	if err != nil {
		return nil, err
	}
	out.UsersTotal = u
	out.DevicesGuest = g
	out.DevicesLinked = l
	return out, nil
}
