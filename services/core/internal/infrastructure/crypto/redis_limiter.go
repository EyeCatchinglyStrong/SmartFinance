package crypto

import (
	"context"
	"log/slog"
	"time"

	goredis "github.com/redis/go-redis/v9"
)

// deviceLimitScript is a token bucket in one key (GCRA). The key holds the time,
// in ms, at which the bucket will be full again. It returns 0 when the request
// is allowed, else the ms to wait. Redis supplies the clock, so replicas agree.
var deviceLimitScript = goredis.NewScript(`
local interval = tonumber(ARGV[1])
local burst = tonumber(ARGV[2])
local t = redis.call("TIME")
local now = t[1] * 1000 + math.floor(t[2] / 1000)
local full = math.max(tonumber(redis.call("GET", KEYS[1]) or now), now)
local next_full = full + interval
local wait = next_full - now - interval * burst
if wait > 0 then
  return wait
end
redis.call("SET", KEYS[1], next_full, "PX", next_full - now)
return 0`)

const redisLimiterTimeout = 500 * time.Millisecond

// RedisDeviceRateLimiter enforces the per-device limits of DeviceRateLimiter
// (30/h balances, 60/h prices) across replicas and restarts (TD-002). If Redis
// cannot answer, it falls back to the in-memory limiter of this process rather
// than dropping the limit or refusing every request.
type RedisDeviceRateLimiter struct {
	rdb      goredis.Scripter
	fallback *DeviceRateLimiter
}

// NewRedisDeviceRateLimiter creates a RedisDeviceRateLimiter.
func NewRedisDeviceRateLimiter(rdb goredis.Scripter) *RedisDeviceRateLimiter {
	return &RedisDeviceRateLimiter{rdb: rdb, fallback: NewDeviceRateLimiter()}
}

// AllowBalances checks if a device may request balances (30/h).
func (l *RedisDeviceRateLimiter) AllowBalances(deviceID string) (bool, time.Duration) {
	return l.allow("crypto:rl:balances:"+deviceID, 2*time.Minute, 30, deviceID, l.fallback.AllowBalances)
}

// AllowPrices checks if a device may request prices (60/h).
func (l *RedisDeviceRateLimiter) AllowPrices(deviceID string) (bool, time.Duration) {
	return l.allow("crypto:rl:prices:"+deviceID, time.Minute, 60, deviceID, l.fallback.AllowPrices)
}

func (l *RedisDeviceRateLimiter) allow(key string, interval time.Duration, burst int, deviceID string,
	fallback func(string) (bool, time.Duration),
) (bool, time.Duration) {
	ctx, cancel := context.WithTimeout(context.Background(), redisLimiterTimeout)
	defer cancel()
	waitMS, err := deviceLimitScript.Run(ctx, l.rdb, []string{key}, interval.Milliseconds(), burst).Int64()
	if err != nil {
		slog.Warn("redis rate limiter unavailable; limiting in memory", "error", err)
		return fallback(deviceID)
	}
	if waitMS == 0 {
		return true, 0
	}
	// Retry-After is sent in whole seconds, so round up.
	wait := time.Duration(waitMS) * time.Millisecond
	return false, (wait + time.Second - 1).Truncate(time.Second)
}
