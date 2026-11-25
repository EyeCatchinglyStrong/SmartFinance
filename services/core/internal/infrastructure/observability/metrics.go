package observability

import (
	"database/sql"
	"fmt"
	"net/http"
	"net/http/pprof"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"
)

// DefaultBuckets matches 020 research R1: [.005, .01, .025, .05, .1, .25, .5, 1, 2.5, 5, 10].
var DefaultBuckets = []float64{0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10}

type httpKey struct {
	method      string
	route       string
	statusClass string
}

type grpcKey struct {
	method string
	code   string
}

type redisKey struct {
	op     string
	status string
}

type histValue struct {
	buckets []uint64
	sum     float64
	count   uint64
}

func newHistValue(n int) *histValue {
	return &histValue{buckets: make([]uint64, n)}
}

func (h *histValue) observe(v float64, bounds []float64) {
	h.count++
	h.sum += v
	for i, b := range bounds {
		if v <= b {
			h.buckets[i]++
		}
	}
}

// Registry collects Prometheus-compatible metrics for core-api and core-worker
// without external dependencies and serves them in Prometheus text format 0.0.4.
type Registry struct {
	mu            sync.RWMutex
	httpTotal     map[httpKey]uint64
	httpDuration  map[httpKey]*histValue
	grpcTotal     map[grpcKey]uint64
	grpcDuration  map[grpcKey]*histValue
	redisTotal    map[redisKey]uint64
	outboxPending float64
	outboxLagSec  float64
	dbStatsFn     func() sql.DBStats

	// Classification (007 FR-026).
	classifyPredictions map[string]uint64
	classifyLatency     *histValue
	aiCircuitState      float64
	dlqDepth            map[string]float64
}

// NewRegistry creates an empty metrics Registry.
func NewRegistry() *Registry {
	return &Registry{
		httpTotal:    make(map[httpKey]uint64),
		httpDuration: make(map[httpKey]*histValue),
		grpcTotal:    make(map[grpcKey]uint64),
		grpcDuration: make(map[grpcKey]*histValue),
		redisTotal:   make(map[redisKey]uint64),

		classifyPredictions: make(map[string]uint64),
		classifyLatency:     newHistValue(len(DefaultBuckets)),
		dlqDepth:            make(map[string]float64),
	}
}

// classifyLevels are the only values of the classify_predictions_total level
// label. Anything else is counted as "none", so a bug upstream cannot grow the
// number of series.
var classifyLevels = []string{"cache", "dictionary", "retrieval", "llm", "none"}

// IncClassifyPredictions adds n predictions at the given cascade level to
// classify_predictions_total.
func (r *Registry) IncClassifyPredictions(level string, n int) {
	if n <= 0 {
		return
	}
	known := false
	for _, l := range classifyLevels {
		if l == level {
			known = true
			break
		}
	}
	if !known {
		level = "none"
	}
	r.mu.Lock()
	defer r.mu.Unlock()
	r.classifyPredictions[level] += uint64(n)
}

// ObserveClassifyLatency records the duration of one POST /v1/classify in
// classify_latency_seconds.
func (r *Registry) ObserveClassifyLatency(seconds float64) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.classifyLatency.observe(seconds, DefaultBuckets)
}

// SetAICircuitState sets the ai_circuit_state gauge: 0 closed, 1 half-open,
// 2 open (the values of grpc.State).
func (r *Registry) SetAICircuitState(state int) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.aiCircuitState = float64(state)
}

// SetDLQDepth sets the dlq_depth gauge for one dead-letter queue.
func (r *Registry) SetDLQDepth(queue string, depth int) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.dlqDepth[queue] = float64(depth)
}

// ObserveHTTP records a single HTTP request count and duration in seconds.
func (r *Registry) ObserveHTTP(method, route, statusClass string, durationSeconds float64) {
	k := httpKey{method: method, route: route, statusClass: statusClass}
	r.mu.Lock()
	defer r.mu.Unlock()
	r.httpTotal[k]++
	h, ok := r.httpDuration[k]
	if !ok {
		h = newHistValue(len(DefaultBuckets))
		r.httpDuration[k] = h
	}
	h.observe(durationSeconds, DefaultBuckets)
}

// ObserveGRPC records a single gRPC client call count and duration in seconds.
func (r *Registry) ObserveGRPC(method, code string, durationSeconds float64) {
	k := grpcKey{method: method, code: code}
	r.mu.Lock()
	defer r.mu.Unlock()
	r.grpcTotal[k]++
	h, ok := r.grpcDuration[k]
	if !ok {
		h = newHistValue(len(DefaultBuckets))
		r.grpcDuration[k] = h
	}
	h.observe(durationSeconds, DefaultBuckets)
}

// IncRedis increments the redis_commands_total counter.
func (r *Registry) IncRedis(op, status string) {
	k := redisKey{op: op, status: status}
	r.mu.Lock()
	defer r.mu.Unlock()
	r.redisTotal[k]++
}

// SetOutboxStats updates outbox pending event count and lag gauges.
func (r *Registry) SetOutboxStats(pending int, lagSeconds float64) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.outboxPending = float64(pending)
	r.outboxLagSec = lagSeconds
}

// SetOutboxLag updates only outbox_lag_seconds. The relay knows the age of the
// oldest pending event but not how many are pending.
func (r *Registry) SetOutboxLag(lagSeconds float64) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.outboxLagSec = lagSeconds
}

// SetDBStatsProvider registers a callback to read sql.DBStats on scrape.
func (r *Registry) SetDBStatsProvider(fn func() sql.DBStats) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.dbStatsFn = fn
}

// RouteLabels returns the deduplicated sorted list of recorded HTTP route labels.
func (r *Registry) RouteLabels() []string {
	r.mu.RLock()
	defer r.mu.RUnlock()
	seen := make(map[string]struct{}, len(r.httpTotal))
	for k := range r.httpTotal {
		seen[k.route] = struct{}{}
	}
	out := make([]string, 0, len(seen))
	for route := range seen {
		out = append(out, route)
	}
	sort.Strings(out)
	return out
}

// Handler returns an http.Handler serving Prometheus text exposition format 0.0.4.
func (r *Registry) Handler() http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Content-Type", "text/plain; version=0.0.4; charset=utf-8")
		_, _ = w.Write([]byte(r.render()))
	})
}

func (r *Registry) render() string {
	r.mu.RLock()
	defer r.mu.RUnlock()

	var b strings.Builder

	// 1. http_requests_total
	b.WriteString("# HELP http_requests_total Total number of HTTP requests handled by core-api.\n")
	b.WriteString("# TYPE http_requests_total counter\n")
	hKeys := make([]httpKey, 0, len(r.httpTotal))
	for k := range r.httpTotal {
		hKeys = append(hKeys, k)
	}
	sort.Slice(hKeys, func(i, j int) bool {
		if hKeys[i].method != hKeys[j].method {
			return hKeys[i].method < hKeys[j].method
		}
		if hKeys[i].route != hKeys[j].route {
			return hKeys[i].route < hKeys[j].route
		}
		return hKeys[i].statusClass < hKeys[j].statusClass
	})
	for _, k := range hKeys {
		fmt.Fprintf(&b, "http_requests_total{method=%q,route=%q,status_class=%q} %d\n",
			k.method, k.route, k.statusClass, r.httpTotal[k])
	}

	// 2. http_request_duration_seconds
	b.WriteString("# HELP http_request_duration_seconds HTTP request latency in seconds.\n")
	b.WriteString("# TYPE http_request_duration_seconds histogram\n")
	for _, k := range hKeys {
		h := r.httpDuration[k]
		if h == nil {
			continue
		}
		for i, bound := range DefaultBuckets {
			fmt.Fprintf(&b, "http_request_duration_seconds_bucket{method=%q,route=%q,status_class=%q,le=%q} %d\n",
				k.method, k.route, k.statusClass, strconv.FormatFloat(bound, 'g', -1, 64), h.buckets[i])
		}
		fmt.Fprintf(&b, "http_request_duration_seconds_bucket{method=%q,route=%q,status_class=%q,le=\"+Inf\"} %d\n",
			k.method, k.route, k.statusClass, h.count)
		fmt.Fprintf(&b, "http_request_duration_seconds_sum{method=%q,route=%q,status_class=%q} %s\n",
			k.method, k.route, k.statusClass, strconv.FormatFloat(h.sum, 'g', -1, 64))
		fmt.Fprintf(&b, "http_request_duration_seconds_count{method=%q,route=%q,status_class=%q} %d\n",
			k.method, k.route, k.statusClass, h.count)
	}

	// 3. DB pool gauges
	if r.dbStatsFn != nil {
		st := r.dbStatsFn()
		b.WriteString("# HELP db_pool_open_connections Current number of open database connections.\n")
		b.WriteString("# TYPE db_pool_open_connections gauge\n")
		fmt.Fprintf(&b, "db_pool_open_connections %d\n", st.OpenConnections)
		b.WriteString("# HELP db_pool_in_use_connections Current number of in-use database connections.\n")
		b.WriteString("# TYPE db_pool_in_use_connections gauge\n")
		fmt.Fprintf(&b, "db_pool_in_use_connections %d\n", st.InUse)
		b.WriteString("# HELP db_pool_idle_connections Current number of idle database connections.\n")
		b.WriteString("# TYPE db_pool_idle_connections gauge\n")
		fmt.Fprintf(&b, "db_pool_idle_connections %d\n", st.Idle)
	}

	// 4. redis_commands_total
	b.WriteString("# HELP redis_commands_total Total number of Redis commands executed.\n")
	b.WriteString("# TYPE redis_commands_total counter\n")
	rKeys := make([]redisKey, 0, len(r.redisTotal))
	for k := range r.redisTotal {
		rKeys = append(rKeys, k)
	}
	sort.Slice(rKeys, func(i, j int) bool {
		if rKeys[i].op != rKeys[j].op {
			return rKeys[i].op < rKeys[j].op
		}
		return rKeys[i].status < rKeys[j].status
	})
	for _, k := range rKeys {
		fmt.Fprintf(&b, "redis_commands_total{op=%q,status=%q} %d\n", k.op, k.status, r.redisTotal[k])
	}

	// 5. Outbox gauges
	b.WriteString("# HELP outbox_pending_events Number of pending outbox events.\n")
	b.WriteString("# TYPE outbox_pending_events gauge\n")
	fmt.Fprintf(&b, "outbox_pending_events %s\n", strconv.FormatFloat(r.outboxPending, 'g', -1, 64))
	b.WriteString("# HELP outbox_lag_seconds Age of oldest pending outbox event in seconds.\n")
	b.WriteString("# TYPE outbox_lag_seconds gauge\n")
	fmt.Fprintf(&b, "outbox_lag_seconds %s\n", strconv.FormatFloat(r.outboxLagSec, 'g', -1, 64))

	// 6. grpc_client_requests_total & grpc_client_duration_seconds
	b.WriteString("# HELP grpc_client_requests_total Total number of gRPC client calls.\n")
	b.WriteString("# TYPE grpc_client_requests_total counter\n")
	gKeys := make([]grpcKey, 0, len(r.grpcTotal))
	for k := range r.grpcTotal {
		gKeys = append(gKeys, k)
	}
	sort.Slice(gKeys, func(i, j int) bool {
		if gKeys[i].code != gKeys[j].code {
			return gKeys[i].code < gKeys[j].code
		}
		return gKeys[i].method < gKeys[j].method
	})
	for _, k := range gKeys {
		fmt.Fprintf(&b, "grpc_client_requests_total{code=%q,method=%q} %d\n", k.code, k.method, r.grpcTotal[k])
	}

	b.WriteString("# HELP grpc_client_duration_seconds gRPC client call latency in seconds.\n")
	b.WriteString("# TYPE grpc_client_duration_seconds histogram\n")
	for _, k := range gKeys {
		h := r.grpcDuration[k]
		if h == nil {
			continue
		}
		for i, bound := range DefaultBuckets {
			fmt.Fprintf(&b, "grpc_client_duration_seconds_bucket{code=%q,method=%q,le=%q} %d\n",
				k.code, k.method, strconv.FormatFloat(bound, 'g', -1, 64), h.buckets[i])
		}
		fmt.Fprintf(&b, "grpc_client_duration_seconds_bucket{code=%q,method=%q,le=\"+Inf\"} %d\n",
			k.code, k.method, h.count)
		fmt.Fprintf(&b, "grpc_client_duration_seconds_sum{code=%q,method=%q} %s\n",
			k.code, k.method, strconv.FormatFloat(h.sum, 'g', -1, 64))
		fmt.Fprintf(&b, "grpc_client_duration_seconds_count{code=%q,method=%q} %d\n",
			k.code, k.method, h.count)
	}

	// 7. Classification (007 FR-026). outbox_lag_seconds is above.
	b.WriteString("# HELP classify_predictions_total Predictions returned by POST /v1/classify, by cascade level.\n")
	b.WriteString("# TYPE classify_predictions_total counter\n")
	for _, level := range classifyLevels {
		if n, ok := r.classifyPredictions[level]; ok {
			fmt.Fprintf(&b, "classify_predictions_total{level=%q} %d\n", level, n)
		}
	}
	b.WriteString("# HELP classify_latency_seconds POST /v1/classify latency in seconds.\n")
	b.WriteString("# TYPE classify_latency_seconds histogram\n")
	for i, bound := range DefaultBuckets {
		fmt.Fprintf(&b, "classify_latency_seconds_bucket{le=%q} %d\n", strconv.FormatFloat(bound, 'g', -1, 64), r.classifyLatency.buckets[i])
	}
	fmt.Fprintf(&b, "classify_latency_seconds_bucket{le=\"+Inf\"} %d\n", r.classifyLatency.count)
	fmt.Fprintf(&b, "classify_latency_seconds_sum %s\n", strconv.FormatFloat(r.classifyLatency.sum, 'g', -1, 64))
	fmt.Fprintf(&b, "classify_latency_seconds_count %d\n", r.classifyLatency.count)
	b.WriteString("# HELP ai_circuit_state Circuit breaker state for the AI service: 0 closed, 1 half-open, 2 open.\n")
	b.WriteString("# TYPE ai_circuit_state gauge\n")
	fmt.Fprintf(&b, "ai_circuit_state %s\n", strconv.FormatFloat(r.aiCircuitState, 'g', -1, 64))
	b.WriteString("# HELP dlq_depth Messages waiting in a dead-letter queue.\n")
	b.WriteString("# TYPE dlq_depth gauge\n")
	queues := make([]string, 0, len(r.dlqDepth))
	for q := range r.dlqDepth {
		queues = append(queues, q)
	}
	sort.Strings(queues)
	for _, q := range queues {
		fmt.Fprintf(&b, "dlq_depth{queue=%q} %s\n", q, strconv.FormatFloat(r.dlqDepth[q], 'g', -1, 64))
	}

	return b.String()
}

// NewInternalServer builds the internal observability HTTP server (default :9090)
// serving /metrics and, when pprofEnabled is true, /debug/pprof/*.
func NewInternalServer(addr string, reg *Registry, pprofEnabled bool) *http.Server {
	mux := http.NewServeMux()
	mux.Handle("/metrics", reg.Handler())
	if pprofEnabled {
		mux.HandleFunc("/debug/pprof/", pprof.Index)
		mux.HandleFunc("/debug/pprof/cmdline", pprof.Cmdline)
		mux.HandleFunc("/debug/pprof/profile", pprof.Profile)
		mux.HandleFunc("/debug/pprof/symbol", pprof.Symbol)
		mux.HandleFunc("/debug/pprof/trace", pprof.Trace)
	}
	return &http.Server{
		Addr:              addr,
		Handler:           mux,
		ReadHeaderTimeout: 5 * time.Second,
	}
}
