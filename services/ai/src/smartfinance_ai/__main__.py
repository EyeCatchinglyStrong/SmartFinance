"""Command-line entrypoint.

One image, several roles: each deployable (``ai-api``, ``ai-worker``) and each
offline job (eval runs) is a subcommand. Server and worker commands land with
their feature branches.
"""

import argparse
import asyncio
import json
import logging
import sys
from collections.abc import Sequence
from dataclasses import asdict
from datetime import UTC, datetime, timedelta
from pathlib import Path

from smartfinance_ai import __version__
from smartfinance_ai.config import get_settings
from smartfinance_ai.log import configure_logging

logger = logging.getLogger("smartfinance_ai")


def _cmd_version(_: argparse.Namespace) -> int:
    print(__version__)
    return 0


def _cmd_check_config(_: argparse.Namespace) -> int:
    from smartfinance_ai.runtime_config import RuntimeConfigError, read_effective_settings

    settings = get_settings()
    configure_logging(settings)
    try:
        effective, _raw = read_effective_settings(settings)
    except RuntimeConfigError as exc:
        print(f"{settings.runtime_config_file}: {exc}", file=sys.stderr)
        return 1
    logger.info("configuration loaded", extra={"version": __version__})
    print(json.dumps(effective.model_dump(mode="json"), indent=2))
    return 0


def _cmd_serve(_: argparse.Namespace) -> int:
    from smartfinance_ai.server.app import serve  # heavy imports only for this role

    settings = get_settings()
    configure_logging(settings, "ai-api")
    asyncio.run(serve(settings))
    return 0


def _cmd_worker(_: argparse.Namespace) -> int:
    from smartfinance_ai.workers.app import run_worker  # heavy imports only for this role

    settings = get_settings()
    configure_logging(settings, "ai-worker")
    asyncio.run(run_worker(settings))
    return 0


def _cmd_healthcheck(args: argparse.Namespace) -> int:
    """Container probe. Prints nothing when healthy, like core's healthcheck subcommands."""
    from smartfinance_ai.healthcheck import check_liveness, liveness_path, probe_grpc

    if args.worker:
        return 0 if check_liveness(liveness_path()) else 1
    # Loopback, not grpc_host: that one is the bind address, and is usually 0.0.0.0.
    return 0 if probe_grpc("127.0.0.1", get_settings().grpc_port) else 1


def _cmd_migrate(args: argparse.Namespace) -> int:
    from smartfinance_ai.storage import Database, drop_all, migrate

    settings = get_settings()
    configure_logging(settings, "ai-migrate")
    if args.down_all and settings.environment not in ("local", "ci"):
        print(f"--down-all deletes all data: refused in {settings.environment}", file=sys.stderr)
        return 1
    dsn = settings.migrate_postgres_dsn
    if dsn is None and settings.postgres_dsn is not None:
        # One login for everything still works, for a throwaway database. With the
        # split in place the runtime role cannot migrate, so say which login was used.
        print(
            "SF_AI_MIGRATE_POSTGRES_DSN is not set: migrating with SF_AI_POSTGRES_DSN",
            file=sys.stderr,
        )
        dsn = settings.postgres_dsn
    if dsn is None:
        print("set SF_AI_MIGRATE_POSTGRES_DSN (the schema owner login)", file=sys.stderr)
        return 1
    database = Database(dsn.get_secret_value())
    database.open()
    try:
        if args.down_all:
            print(f"dropped: {', '.join(drop_all(database)) or 'nothing, already empty'}")
            return 0
        applied = migrate(database)
    finally:
        database.close()
    print(f"applied: {', '.join(applied) or 'nothing, already up to date'}")
    return 0


def _cmd_seed(args: argparse.Namespace) -> int:
    """Load the curated merchant dictionary, and its embeddings, into Postgres.

    Both stores come from the same bundled file, so a deployment that runs this
    once has the L2 dictionary level and the L3 retrieval level answering from
    the same merchants.
    """
    from smartfinance_ai.knowledge.dictionary import seed_pairs
    from smartfinance_ai.knowledge.taxonomy import load_taxonomy
    from smartfinance_ai.normalization.merchant import merchant_key
    from smartfinance_ai.retrieval import (
        MULTILINGUAL_E5_SMALL,
        OnnxEmbedder,
        index_pairs,
        missing_files,
    )
    from smartfinance_ai.storage import PgVectorIndex, open_storage

    settings = get_settings()
    configure_logging(settings)
    if settings.postgres_dsn is None:
        print("SF_AI_POSTGRES_DSN is not set", file=sys.stderr)
        return 1

    taxonomy = load_taxonomy()
    pairs = seed_pairs(taxonomy.version)
    storage = open_storage(settings.postgres_dsn.get_secret_value(), taxonomy)
    try:
        if args.force:
            # Re-apply name by name: upsert returns None when the row already says
            # the same thing, so an unchanged seed reports nothing written.
            written = 0
            for name, category_id in pairs:
                key = merchant_key(name)
                if key and storage.dictionary.upsert(key, category_id) is not None:
                    written += 1
        else:
            written = storage.dictionary.seed()
        print(f"ai.dictionary_entries: {written} written of {len(pairs)} seed names")
        if written == 0 and not args.force:
            print("  (the table already had rows; --force re-applies the seed)")

        if args.skip_embeddings:
            return 0

        spec, directory = MULTILINGUAL_E5_SMALL, settings.embedding_model_dir
        if missing_files(spec, directory):
            print(
                f"embedding model missing in {directory}: run download-model, "
                "or pass --skip-embeddings to seed the dictionary alone",
                file=sys.stderr,
            )
            return 1
        embedder = OnnxEmbedder(spec, directory, threads=settings.embedding_threads)
        index = PgVectorIndex(storage.database, embedder.model_id, embedder.dim)
        dropped = index.drop_other_models()
        indexed = index_pairs(index, embedder, pairs)
    finally:
        storage.close()

    print(f"ai.merchant_embeddings: {indexed} indexed with {embedder.model_id}")
    if dropped:
        print(f"  removed {dropped} row(s) left by another embedding model")
    return 0


def _cmd_eval(args: argparse.Namespace) -> int:
    from smartfinance_ai.evals import Gates, load_dataset, run_eval
    from smartfinance_ai.server.app import build_components

    settings = get_settings()
    configure_logging(settings)
    components = build_components(settings)
    cases = load_dataset(args.dataset, components.cascade.taxonomy)
    report = asyncio.run(run_eval(components.cascade, cases))

    print(report.to_markdown())
    if report.misses:
        print("\nmisses:")
        for miss in report.misses:
            print(f"  {miss.id}: expected {miss.expected}, got {miss.got or '-'} ({miss.level})")
    if args.report:
        args.report.write_text(json.dumps(report.to_dict(), indent=2, ensure_ascii=False))

    if args.gates is None:
        return 0
    gates = Gates(**json.loads(args.gates.read_text()))
    failures = gates.failures(report)
    for failure in failures:
        print(f"GATE FAILED: {failure}", file=sys.stderr)
    return 1 if failures else 0


def _cmd_eval_search(args: argparse.Namespace) -> int:
    from smartfinance_ai.evals.search import evaluate_search, load_search_cases
    from smartfinance_ai.server.app import build_components

    settings = get_settings()
    configure_logging(settings)
    components = build_components(settings)
    if components.search is None:
        print("semantic search needs the embedding model: run download-model", file=sys.stderr)
        return 1
    taxonomy = components.cascade.taxonomy
    cases = [c for c in load_search_cases(args.dataset, taxonomy) if c.split == args.split]
    report = evaluate_search(components.search, cases, taxonomy)
    print(report.to_markdown())
    if report.misses:
        print(f"\nmisses: {', '.join(report.misses)}")
    if report.semantic_hit_at_3 < args.min_hit_at_3:
        print(f"GATE FAILED: hit@3 {report.semantic_hit_at_3:.3f}", file=sys.stderr)
        return 1
    return 0


def _cmd_eval_ledger_search(args: argparse.Namespace) -> int:
    import asyncio

    from smartfinance_ai.evals.ledger_search import evaluate_ledger_search, load_ledger_queries
    from smartfinance_ai.server.app import build_components

    settings = get_settings()
    configure_logging(settings)
    components = build_components(settings)
    if components.interpreter is None:
        print("ledger search needs the embedding model: run download-model", file=sys.stderr)
        return 1
    taxonomy = components.cascade.taxonomy
    cases = [c for c in load_ledger_queries(args.dataset, taxonomy) if c.split == args.split]
    report = asyncio.run(
        evaluate_ledger_search(
            components.interpreter, cases, taxonomy, allow_llm=components.gateway.enabled
        )
    )
    print(report.to_markdown())
    for case_id, parts in report.misses.items():
        print(f"miss {case_id}: {', '.join(parts)}")
    failed = [
        f"{name} {value:.3f} is below {minimum}"
        for name, value, minimum in (
            ("categories", report.categories, args.min_categories),
            ("dates", report.dates, args.min_dates),
        )
        if value < minimum
    ]
    for failure in failed:
        print(f"GATE FAILED: {failure}", file=sys.stderr)
    return 1 if failed else 0


def _cmd_eval_voice(args: argparse.Namespace) -> int:
    """Voice labelling on loose Persian phrases. Transcripts, not audio: this measures
    which row gets picked, not speech recognition."""
    import asyncio

    from smartfinance_ai.evals.voice import (
        evaluate_voice,
        load_voice_cases,
        load_voice_ledger,
    )
    from smartfinance_ai.server.app import build_components

    settings = get_settings()
    configure_logging(settings)
    components = build_components(settings)
    if components.voice is None:
        print(
            "voice labelling is not configured: set SF_AI_STT_* or the LLM gateway", file=sys.stderr
        )
        return 1
    cases = [c for c in load_voice_cases(args.dataset) if c.split == args.split]
    candidates, now = load_voice_ledger(args.ledger)
    report = asyncio.run(evaluate_voice(components.voice, cases, candidates, now))
    print(report.to_markdown())
    if report.misses:
        print(f"\nmisses: {', '.join(report.misses)}")
    if report.picked_right_row < args.min_accuracy:
        print(f"GATE FAILED: right row first {report.picked_right_row:.3f}", file=sys.stderr)
        return 1
    return 0


def _cmd_eval_rag(args: argparse.Namespace) -> int:
    from smartfinance_ai.evals.rag import evaluate_retrieval, load_help_cases
    from smartfinance_ai.rag import load_articles
    from smartfinance_ai.server.app import build_components

    settings = get_settings()
    configure_logging(settings)
    components = build_components(settings)
    if components.assistant is None:
        print("the assistant needs the embedding model: run download-model", file=sys.stderr)
        return 1
    ids = [a.id for a in load_articles()]
    cases = [c for c in load_help_cases(args.dataset, ids) if c.split == args.split]
    report = evaluate_retrieval(components.assistant, cases)
    print(report.to_markdown())
    if report.misses:
        print(f"\nmisses: {', '.join(report.misses)}")
    if report.hit_at_3 < args.min_hit_at_3:
        print(f"GATE FAILED: hit@3 {report.hit_at_3:.3f}", file=sys.stderr)
        return 1
    return 0


def _cmd_ask(args: argparse.Namespace) -> int:
    from smartfinance_ai.server.app import build_components

    settings = get_settings()
    configure_logging(settings)
    components = build_components(settings)
    if components.assistant is None:
        print("the assistant needs the embedding model: run download-model", file=sys.stderr)
        return 1
    answer = asyncio.run(components.assistant.answer(args.question))
    print(json.dumps(asdict(answer), ensure_ascii=False, indent=2))
    return 0


def _cmd_calibrate(args: argparse.Namespace) -> int:
    from smartfinance_ai.evals import fit_levels, load_dataset
    from smartfinance_ai.pipeline.calibration import CalibrationError, save_calibration
    from smartfinance_ai.server.app import build_components

    settings = get_settings()
    configure_logging(settings)
    components = build_components(settings)
    cases = load_dataset(args.dataset, components.cascade.taxonomy)
    try:
        fitted = asyncio.run(fit_levels(components.cascade, cases, min_samples=args.min_samples))
    except CalibrationError as exc:
        print(f"calibration not written: {exc}", file=sys.stderr)
        return 1
    save_calibration(args.out, fitted)
    print(f"wrote {args.out}: {', '.join(sorted(fitted)) or 'no level reported raw scores'}")
    return 0


def _cmd_report(args: argparse.Namespace) -> int:
    from smartfinance_ai.quality import Targets, compute_operating_report
    from smartfinance_ai.storage import Database, PostgresCallLog

    settings = get_settings()
    configure_logging(settings)
    if settings.postgres_dsn is None:
        print("SF_AI_POSTGRES_DSN is not set", file=sys.stderr)
        return 1
    # Whole hours only: logged_at is cut to the hour, and the current one is still
    # being written, so counting it would make every window end on a partial hour.
    until = datetime.now(UTC).replace(minute=0, second=0, microsecond=0)
    since = until - timedelta(days=args.days)

    database = Database(settings.postgres_dsn.get_secret_value())
    database.open()
    try:
        tallies = PostgresCallLog(database).tally(since, until)
    finally:
        database.close()

    report = compute_operating_report(tallies, since, until)
    print(report.to_markdown())
    if args.report:
        args.report.write_text(json.dumps(report.to_dict(), indent=2))

    if report.n == 0:
        # Nothing to judge. A fresh deployment and a writer that stopped look the same
        # from here; that one has its own metric (classification_log_entries_total).
        print("no items in the window: targets not checked", file=sys.stderr)
        return 0
    failures = Targets(args.max_llm_share, args.max_uncategorized_rate).failures(report)
    for failure in failures:
        print(f"TARGET MISSED: {failure}", file=sys.stderr)
    return 1 if failures else 0


def _cmd_drift(args: argparse.Namespace) -> int:
    from smartfinance_ai.quality import (
        DriftLimits,
        compute_drift,
        compute_operating_report,
        windows,
    )
    from smartfinance_ai.storage import Database, PostgresCallLog

    settings = get_settings()
    configure_logging(settings)
    if settings.postgres_dsn is None:
        print("SF_AI_POSTGRES_DSN is not set", file=sys.stderr)
        return 1
    until = datetime.now(UTC).replace(minute=0, second=0, microsecond=0)
    start, split = windows(until, args.days, args.baseline_days)

    database = Database(settings.postgres_dsn.get_secret_value())
    database.open()
    try:
        log = PostgresCallLog(database)
        baseline = compute_operating_report(log.tally(start, split), start, split)
        recent = compute_operating_report(log.tally(split, until), split, until)
    finally:
        database.close()

    report = compute_drift(baseline, recent, min_items=args.min_items)
    print(report.to_markdown())
    if args.report:
        args.report.write_text(json.dumps(report.to_dict(), indent=2))

    if not report.comparable:
        print(f"fewer than {args.min_items} items in a window: limits not checked", file=sys.stderr)
        return 0
    failures = DriftLimits(
        args.max_psi, args.max_llm_share_increase, args.max_uncategorized_increase
    ).failures(report)
    for failure in failures:
        print(f"DRIFT: {failure}", file=sys.stderr)
    return 1 if failures else 0


def _cmd_label_queue(args: argparse.Namespace) -> int:
    from collections import Counter

    from smartfinance_ai.quality import build_queue, labeled_keys, write_queue
    from smartfinance_ai.storage import Database, PostgresCallLog

    settings = get_settings()
    configure_logging(settings)
    if settings.postgres_dsn is None:
        print("SF_AI_POSTGRES_DSN is not set", file=sys.stderr)
        return 1
    until = datetime.now(UTC).replace(minute=0, second=0, microsecond=0)
    since = until - timedelta(days=args.days)

    missing = [path for path in args.exclude if not path.exists()]
    if missing:
        print(f"no such dataset: {', '.join(str(p) for p in missing)}", file=sys.stderr)
        return 1
    known = labeled_keys(args.exclude)

    database = Database(settings.postgres_dsn.get_secret_value())
    database.open()
    try:
        candidates = PostgresCallLog(database).label_candidates(
            since, until, min_occurrences=args.min_occurrences, limit=args.limit
        )
    finally:
        database.close()

    rows = build_queue(candidates, exclude=known)
    write_queue(args.out, rows)

    by_reason = Counter(str(row["tags"][1]) for row in rows)
    items = sum(int(row["occurrences"]) for row in rows)
    print(f"{args.out}: {len(rows)} merchants to label, covering {items} logged items")
    for reason, count in by_reason.most_common():
        print(f"  {reason}: {count}")
    if skipped := len(candidates) - len(rows):
        print(f"  already labeled, skipped: {skipped}")
    # No silent truncation: say so when the window held more than the limit allowed.
    if len(candidates) == args.limit:
        print(
            f"the window filled --limit {args.limit}; there are more candidates behind it",
            file=sys.stderr,
        )
    return 0


def _cmd_download_model(args: argparse.Namespace) -> int:
    import httpx

    from smartfinance_ai.retrieval import MULTILINGUAL_E5_SMALL, download_model

    settings = get_settings()
    configure_logging(settings)
    directory: Path = args.dir or settings.embedding_model_dir
    # No overall deadline: on a slow link a 118 MB file legitimately takes an hour.
    timeout = httpx.Timeout(60.0, connect=30.0)
    with httpx.Client(base_url=settings.embedding_hub_url, timeout=timeout) as client:
        fetched = download_model(MULTILINGUAL_E5_SMALL, directory, client)
    print(f"{MULTILINGUAL_E5_SMALL.model_id} in {directory}: {len(fetched)} file(s) fetched")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="smartfinance-ai")
    sub = parser.add_subparsers(dest="command", required=True)

    sub.add_parser("version", help="print the service version").set_defaults(func=_cmd_version)
    sub.add_parser("check-config", help="load and print effective configuration").set_defaults(
        func=_cmd_check_config
    )
    sub.add_parser("serve", help="run the gRPC API (ai-api)").set_defaults(func=_cmd_serve)

    sub.add_parser("worker", help="consume events from RabbitMQ (ai-worker)").set_defaults(
        func=_cmd_worker
    )
    migrate = sub.add_parser("migrate", help="apply pending schema migrations")
    migrate.add_argument(
        "--down-all",
        action="store_true",
        help="drop every table of schema ai instead, with its data (local and ci only)",
    )
    migrate.set_defaults(func=_cmd_migrate)

    hc = sub.add_parser("healthcheck", help="container probe; exit 0 when healthy, silent")
    hc.add_argument(
        "--worker",
        action="store_true",
        help="probe the worker's liveness file instead of the gRPC server",
    )
    hc.set_defaults(func=_cmd_healthcheck)

    sd = sub.add_parser(
        "seed", help="load the curated merchant dictionary and its embeddings into Postgres"
    )
    sd.add_argument(
        "--force", action="store_true", help="re-apply the seed even when the table has rows"
    )
    sd.add_argument(
        "--skip-embeddings",
        action="store_true",
        help="dictionary only, so no embedding model is needed",
    )
    sd.set_defaults(func=_cmd_seed)

    ev = sub.add_parser("eval", help="score the cascade on a labeled dataset")
    ev.add_argument("--dataset", type=Path, default=Path("evals/datasets/golden_v1.jsonl"))
    ev.add_argument("--gates", type=Path, default=None, help="JSON thresholds; exit 1 if missed")
    ev.add_argument("--report", type=Path, default=None, help="write the full report as JSON")
    ev.set_defaults(func=_cmd_eval)

    es = sub.add_parser("eval-search", help="semantic search vs keyword search on labeled queries")
    es.add_argument("--dataset", type=Path, default=Path("evals/datasets/search_v1.jsonl"))
    es.add_argument("--split", choices=("tune", "holdout"), default="holdout")
    es.add_argument("--min-hit-at-3", type=float, default=0.0, help="exit 1 if below")
    es.set_defaults(func=_cmd_eval_search)

    el = sub.add_parser("eval-ledger-search", help="queries about the ledger to filters")
    el.add_argument("--dataset", type=Path, default=Path("evals/datasets/search_golden_v1.jsonl"))
    el.add_argument("--split", choices=("tune", "holdout"), default="holdout")
    el.add_argument("--min-categories", type=float, default=0.0, help="exit 1 if below")
    el.add_argument("--min-dates", type=float, default=0.0, help="exit 1 if below")
    el.set_defaults(func=_cmd_eval_ledger_search)

    er = sub.add_parser("eval-rag", help="help assistant retrieval on labeled questions")
    er.add_argument("--dataset", type=Path, default=Path("evals/datasets/help_questions_v1.jsonl"))
    er.add_argument("--split", choices=("tune", "holdout"), default="holdout")
    er.add_argument("--min-hit-at-3", type=float, default=0.0, help="exit 1 if below")
    er.set_defaults(func=_cmd_eval_rag)

    ev = sub.add_parser("eval-voice", help="voice labelling on loose Persian phrases")
    ev.add_argument("--dataset", type=Path, default=Path("evals/datasets/voice_v1.jsonl"))
    ev.add_argument("--ledger", type=Path, default=Path("evals/datasets/voice_ledger_v1.json"))
    ev.add_argument("--split", choices=("tune", "holdout"), default="holdout")
    ev.add_argument("--min-accuracy", type=float, default=0.0, help="exit 1 if below")
    ev.set_defaults(func=_cmd_eval_voice)

    ask = sub.add_parser("ask", help="ask the help assistant a question (demo, debugging)")
    ask.add_argument("question")
    ask.set_defaults(func=_cmd_ask)

    cal = sub.add_parser("calibrate", help="fit per-level confidence calibrators")
    cal.add_argument("--dataset", type=Path, required=True, help="split the gates do not read")
    cal.add_argument("--out", type=Path, required=True, help="use via SF_AI_CALIBRATION_FILE")
    cal.add_argument("--min-samples", type=int, default=30)
    cal.set_defaults(func=_cmd_calibrate)

    rep = sub.add_parser("report", help="level mix and decision rates from the call log")
    rep.add_argument("--days", type=int, default=7, help="window ending at the last whole hour")
    rep.add_argument("--report", type=Path, default=None, help="write the full report as JSON")
    rep.add_argument("--max-llm-share", type=float, default=None, help="exit 1 if above")
    rep.add_argument("--max-uncategorized-rate", type=float, default=None, help="exit 1 if above")
    rep.set_defaults(func=_cmd_report)

    dr = sub.add_parser("drift", help="compare two call-log windows for a change in behaviour")
    dr.add_argument("--days", type=int, default=7, help="length of the recent window")
    dr.add_argument("--baseline-days", type=int, default=7, help="window just before it")
    dr.add_argument("--min-items", type=int, default=500, help="per window, or nothing is checked")
    dr.add_argument("--report", type=Path, default=None, help="write the full report as JSON")
    dr.add_argument("--max-psi", type=float, default=None, help="level mix; exit 1 if above")
    dr.add_argument("--max-llm-share-increase", type=float, default=None, help="exit 1 if above")
    dr.add_argument(
        "--max-uncategorized-increase", type=float, default=None, help="exit 1 if above"
    )
    dr.set_defaults(func=_cmd_drift)

    lq = sub.add_parser("label-queue", help="merchants from the call log worth labeling next")
    lq.add_argument("--out", type=Path, required=True, help="JSON Lines, expected left empty")
    lq.add_argument("--days", type=int, default=30, help="window ending at the last whole hour")
    lq.add_argument("--limit", type=int, default=200, help="merchants to queue")
    lq.add_argument(
        "--min-occurrences", type=int, default=2, help="skip merchants seen fewer times"
    )
    lq.add_argument(
        "--exclude",
        type=Path,
        nargs="*",
        default=[Path("evals/datasets/golden_v1.jsonl")],
        help="datasets whose merchants are already labeled",
    )
    lq.set_defaults(func=_cmd_label_queue)

    dm = sub.add_parser("download-model", help="fetch and verify the pinned embedding model")
    dm.add_argument("--dir", type=Path, default=None, help="default: SF_AI_EMBEDDING_MODEL_DIR")
    dm.set_defaults(func=_cmd_download_model)

    return parser


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    code: int = args.func(args)
    return code


if __name__ == "__main__":
    sys.exit(main())
