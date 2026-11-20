# Contracts: Rubric Close-Out (021)

No REST/gRPC changes. Internal: `UnitOfWork.WithIsolation(level)` and `RunInTx(ctx, opts, fn)` with serialization retry (consumed by 013 settlement confirm and 016 sync push).
