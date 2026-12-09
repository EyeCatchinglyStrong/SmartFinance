"""Postgres implementations of the dictionary, learning, skeleton, and vector stores."""

import logging
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from datetime import datetime
from typing import Any

import numpy as np
from psycopg.types.json import Jsonb

from smartfinance_ai.knowledge import Taxonomy
from smartfinance_ai.knowledge.dictionary import (
    DictionaryDelta,
    DictionaryEntry,
    EntrySource,
    seed_pairs,
)
from smartfinance_ai.knowledge.taxonomy import TaxonomyError
from smartfinance_ai.learning.feedback import Conflict, PromotionRecord
from smartfinance_ai.normalization import MerchantKey, merchant_key
from smartfinance_ai.pipeline.call_log import CallLogEntry, LabelCandidate, Tally
from smartfinance_ai.retrieval import IndexEntry, Neighbour, Vectors
from smartfinance_ai.storage.database import Database, assert_dml_only

logger = logging.getLogger(__name__)

# Writers take this lock for their whole transaction, so versions commit in the order
# they were issued. Without it a reader could see v8 before v7 commits and, having
# recorded 8 as its position, never fetch v7 at all.
_DICTIONARY_WRITE_LOCK = 7_210_002


def _entry(row: Sequence[Any]) -> DictionaryEntry:
    return DictionaryEntry(MerchantKey(row[0]), row[1], row[2], row[3], EntrySource(row[4]))


_ENTRY_COLUMNS = "merchant_key, category_id, version, deleted, source"


class PostgresDictionary:
    """The authoritative dictionary. ``ai-api`` serves from an in-memory replica of it."""

    def __init__(self, database: Database, taxonomy: Taxonomy) -> None:
        self._db = database
        self._taxonomy = taxonomy

    @property
    def taxonomy(self) -> Taxonomy:
        return self._taxonomy

    @property
    def version(self) -> int:
        with self._db.connection() as conn:
            row = conn.execute(
                "SELECT coalesce(max(version), 0) FROM ai.dictionary_entries"
            ).fetchone()
        return int(row[0]) if row else 0

    def entry(self, key: MerchantKey) -> DictionaryEntry | None:
        with self._db.connection() as conn:
            row = conn.execute(
                "SELECT merchant_key, category_id, version, deleted, source "
                "FROM ai.dictionary_entries WHERE merchant_key = %s AND NOT deleted",
                (key,),
            ).fetchone()
        return _entry(row) if row else None

    def upsert(
        self, key: MerchantKey, category_id: str, source: EntrySource = EntrySource.CURATED
    ) -> DictionaryEntry | None:
        if not key:
            raise ValueError("empty merchant key")
        if category_id not in self._taxonomy:
            raise TaxonomyError(f"unknown category {category_id!r}")
        with self._db.connection() as conn:
            conn.execute("SELECT pg_advisory_xact_lock(%s)", (_DICTIONARY_WRITE_LOCK,))
            current = conn.execute(
                "SELECT category_id FROM ai.dictionary_entries "
                "WHERE merchant_key = %s AND NOT deleted",
                (key,),
            ).fetchone()
            if current is not None and current[0] == category_id:
                return None
            row = conn.execute(
                """INSERT INTO ai.dictionary_entries
                       (merchant_key, category_id, version, deleted, source)
                   VALUES (%s, %s, nextval('ai.dictionary_version'), false, %s)
                   ON CONFLICT (merchant_key) DO UPDATE SET
                       category_id = EXCLUDED.category_id,
                       version = EXCLUDED.version,
                       deleted = false,
                       source = EXCLUDED.source,
                       updated_at = now()
                   RETURNING merchant_key, category_id, version, deleted, source""",
                (key, category_id, source.value),
            ).fetchone()
        return _entry(row) if row else None

    def remove(self, key: MerchantKey) -> DictionaryEntry | None:
        with self._db.connection() as conn:
            conn.execute("SELECT pg_advisory_xact_lock(%s)", (_DICTIONARY_WRITE_LOCK,))
            row = conn.execute(
                """UPDATE ai.dictionary_entries
                   SET deleted = true, version = nextval('ai.dictionary_version'),
                       updated_at = now()
                   WHERE merchant_key = %s AND NOT deleted
                   RETURNING merchant_key, category_id, version, deleted, source""",
                (key,),
            ).fetchone()
        return _entry(row) if row else None

    def changes_since(self, version: int) -> DictionaryDelta:
        """Every row changed after ``version``, tombstones included."""
        with self._db.connection() as conn:
            rows = conn.execute(
                "SELECT merchant_key, category_id, version, deleted, source "
                "FROM ai.dictionary_entries WHERE version > %s ORDER BY version",
                (version,),
            ).fetchall()
        entries = tuple(_entry(row) for row in rows)
        current = entries[-1].version if entries else version
        return DictionaryDelta(entries, current, full_snapshot=False)

    def seed(self) -> int:
        """Load the bundled curated seed once. Returns entries written."""
        written = 0
        with self._db.connection() as conn:
            conn.execute("SELECT pg_advisory_xact_lock(%s)", (_DICTIONARY_WRITE_LOCK,))
            row = conn.execute("SELECT EXISTS (SELECT 1 FROM ai.dictionary_entries)").fetchone()
            if row and row[0]:
                return 0
            for name, category_id in seed_pairs(self._taxonomy.version):
                key = merchant_key(name)
                if key:
                    conn.execute(
                        """INSERT INTO ai.dictionary_entries
                               (merchant_key, category_id, version, source)
                           VALUES (%s, %s, nextval('ai.dictionary_version'), %s)
                           ON CONFLICT (merchant_key) DO UPDATE
                           SET category_id = EXCLUDED.category_id""",
                        (key, category_id, EntrySource.CURATED.value),
                    )
                    written += 1
        logger.info("dictionary seeded", extra={"entries": written})
        return written


class PostgresLearningStore:
    def __init__(self, database: Database) -> None:
        self._db = database

    def record_vote(self, key: MerchantKey, contributor: str, category: str, at: datetime) -> None:
        with self._db.connection() as conn:
            conn.execute(
                """INSERT INTO ai.votes (merchant_key, contributor, category_id, voted_at)
                   VALUES (%s, %s, %s, %s)
                   ON CONFLICT (merchant_key, contributor) DO UPDATE SET
                       category_id = EXCLUDED.category_id, voted_at = EXCLUDED.voted_at""",
                (key, contributor, category, at),
            )

    def tally(self, key: MerchantKey) -> Mapping[str, int]:
        with self._db.connection() as conn:
            rows = conn.execute(
                "SELECT category_id, count(*) FROM ai.votes WHERE merchant_key = %s "
                "GROUP BY category_id",
                (key,),
            ).fetchall()
        return {row[0]: int(row[1]) for row in rows}

    def clear_votes(self, key: MerchantKey) -> None:
        with self._db.connection() as conn:
            conn.execute("DELETE FROM ai.votes WHERE merchant_key = %s", (key,))

    def erase_contributor(self, contributor: str) -> int:
        with self._db.connection() as conn:
            return conn.execute(
                "DELETE FROM ai.votes WHERE contributor = %s", (contributor,)
            ).rowcount

    def purge_votes_before(self, cutoff: datetime) -> int:
        with self._db.connection() as conn:
            return conn.execute("DELETE FROM ai.votes WHERE voted_at < %s", (cutoff,)).rowcount

    def add_conflict(self, conflict: Conflict) -> None:
        with self._db.connection() as conn:
            conn.execute(
                """INSERT INTO ai.conflicts (merchant_key, tally, current_category, created_at)
                   VALUES (%s, %s, %s, %s)
                   ON CONFLICT (merchant_key) DO UPDATE SET
                       tally = EXCLUDED.tally, current_category = EXCLUDED.current_category""",
                (
                    conflict.merchant_key,
                    Jsonb(dict(conflict.tally)),
                    conflict.current_category,
                    conflict.at,
                ),
            )

    def resolve_conflict(self, key: MerchantKey) -> None:
        with self._db.connection() as conn:
            conn.execute("DELETE FROM ai.conflicts WHERE merchant_key = %s", (key,))

    def open_conflicts(self) -> Sequence[Conflict]:
        with self._db.connection() as conn:
            rows = conn.execute(
                "SELECT merchant_key, tally, current_category, created_at FROM ai.conflicts "
                "ORDER BY created_at"
            ).fetchall()
        return [Conflict(MerchantKey(r[0]), r[1], r[2], r[3]) for r in rows]

    def log_promotion(self, record: PromotionRecord) -> None:
        with self._db.connection() as conn:
            conn.execute(
                """INSERT INTO ai.promotion_log
                       (merchant_key, previous_category, new_category, version, at, reason)
                   VALUES (%s, %s, %s, %s, %s, %s)""",
                (
                    record.merchant_key,
                    record.previous_category,
                    record.new_category,
                    record.version,
                    record.at,
                    record.reason,
                ),
            )

    def last_promotion(self, key: MerchantKey) -> PromotionRecord | None:
        with self._db.connection() as conn:
            row = conn.execute(
                """SELECT merchant_key, previous_category, new_category, version, at, reason
                   FROM ai.promotion_log WHERE merchant_key = %s ORDER BY id DESC LIMIT 1""",
                (key,),
            ).fetchone()
        return PromotionRecord(MerchantKey(row[0]), *row[1:]) if row else None


class PostgresSkeletonStore:
    def __init__(self, database: Database) -> None:
        self._db = database

    def add(self, sender_id: str, skeleton: str, at: datetime) -> None:
        with self._db.connection() as conn:
            conn.execute(
                "INSERT INTO ai.skeleton_samples (sender_id, skeleton, received_at) "
                "VALUES (%s, %s, %s)",
                (sender_id, skeleton, at),
            )

    def samples(self, sender_id: str, limit: int) -> Sequence[str]:
        with self._db.connection() as conn:
            rows = conn.execute(
                "SELECT skeleton FROM ai.skeleton_samples "
                "WHERE sender_id = %s ORDER BY id LIMIT %s",
                (sender_id, limit),
            ).fetchall()
        return [row[0] for row in rows]

    def attempted_size(self, signature: str) -> int:
        with self._db.connection() as conn:
            row = conn.execute(
                "SELECT size FROM ai.induction_attempts WHERE signature = %s", (signature,)
            ).fetchone()
        return int(row[0]) if row else 0

    def record_attempt(self, signature: str, size: int, *, proposed: bool) -> None:
        with self._db.connection() as conn:
            conn.execute(
                """INSERT INTO ai.induction_attempts (signature, size, proposed)
                   VALUES (%s, %s, %s)
                   ON CONFLICT (signature) DO UPDATE SET
                       size = EXCLUDED.size,
                       proposed = ai.induction_attempts.proposed OR EXCLUDED.proposed""",
                (signature, size, proposed),
            )

    def was_proposed(self, signature: str) -> bool:
        with self._db.connection() as conn:
            row = conn.execute(
                "SELECT proposed FROM ai.induction_attempts WHERE signature = %s", (signature,)
            ).fetchone()
        return bool(row and row[0])

    def purge_before(self, cutoff: datetime) -> int:
        with self._db.connection() as conn:
            return conn.execute(
                "DELETE FROM ai.skeleton_samples WHERE received_at < %s", (cutoff,)
            ).rowcount


class PostgresProcessedEvents:
    def __init__(self, database: Database) -> None:
        self._db = database

    def seen(self, event_id: str) -> bool:
        with self._db.connection() as conn:
            row = conn.execute(
                "SELECT 1 FROM ai.processed_events WHERE event_id = %s", (event_id,)
            ).fetchone()
        return row is not None

    def mark(self, event_id: str) -> None:
        with self._db.connection() as conn:
            conn.execute(
                "INSERT INTO ai.processed_events (event_id) VALUES (%s) "
                "ON CONFLICT (event_id) DO NOTHING",
                (event_id,),
            )

    def purge_before(self, cutoff: datetime) -> int:
        with self._db.connection() as conn:
            return conn.execute(
                "DELETE FROM ai.processed_events WHERE processed_at < %s", (cutoff,)
            ).rowcount


class PostgresCallLog:
    def __init__(self, database: Database) -> None:
        self._db = database

    def write(self, entries: Sequence[CallLogEntry]) -> None:
        rows = [
            (
                e.logged_at,
                e.merchant_text,
                e.merchant_key,
                e.direction,
                e.amount_bucket,
                e.bank_id,
                e.transaction_type,
                e.channel,
                e.locale,
                e.decision,
                e.level,
                e.category_id,
                e.confidence,
                e.model_id,
                e.prompt_version,
            )
            for e in entries
        ]
        with self._db.connection() as conn, conn.cursor() as cur:
            cur.executemany(
                """INSERT INTO ai.classification_log
                       (logged_at, merchant_text, merchant_key, direction, amount_bucket, bank_id,
                        transaction_type, channel, locale, decision, level, category_id,
                        confidence, model_id, prompt_version)
                   VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)""",
                rows,
            )

    def purge_before(self, cutoff: datetime) -> int:
        with self._db.connection() as conn:
            return conn.execute(
                "DELETE FROM ai.classification_log WHERE logged_at < %s", (cutoff,)
            ).rowcount

    def tally(self, since: datetime, until: datetime) -> list[Tally]:
        with self._db.connection() as conn:
            rows = conn.execute(
                # confidence is real: summed as float4 a million rows of ~0.9 would
                # reach the precision limit of the accumulator and skew the mean.
                """SELECT level, decision, count(*),
                          coalesce(sum(confidence::double precision), 0)
                   FROM ai.classification_log
                   WHERE logged_at >= %s AND logged_at < %s
                   GROUP BY level, decision""",
                (since, until),
            ).fetchall()
        return [Tally(r[0], r[1], int(r[2]), float(r[3])) for r in rows]

    def label_candidates(
        self, since: datetime, until: datetime, *, min_occurrences: int, limit: int
    ) -> list[LabelCandidate]:
        with self._db.connection() as conn:
            rows = conn.execute(
                # The CASE is pipeline.call_log.REASONS in SQL: the most valuable reason
                # that applies to any row of the key, so a merchant that was sometimes
                # uncategorized stays a coverage gap even once the LLM started guessing it.
                """SELECT merchant_key,
                          mode() WITHIN GROUP (ORDER BY merchant_text),
                          count(*),
                          CASE WHEN bool_or(decision = 'uncategorized') THEN 'uncategorized'
                               WHEN bool_or(level = 'llm') THEN 'llm'
                               ELSE 'suggest' END,
                          mode() WITHIN GROUP (ORDER BY direction),
                          mode() WITHIN GROUP (ORDER BY transaction_type),
                          mode() WITHIN GROUP (ORDER BY category_id),
                          avg(confidence::double precision)
                   FROM ai.classification_log
                   WHERE logged_at >= %s AND logged_at < %s
                     AND (decision <> 'auto_accept' OR level = 'llm')
                   GROUP BY merchant_key
                   HAVING count(*) >= %s
                   ORDER BY count(*) DESC, merchant_key
                   LIMIT %s""",
                (since, until, min_occurrences, limit),
            ).fetchall()
        return [
            LabelCandidate(
                merchant_key=r[0],
                merchant_text=r[1],
                occurrences=int(r[2]),
                reason=r[3],
                direction=r[4],
                transaction_type=r[5],
                category_id=r[6],
                mean_confidence=float(r[7]),
            )
            for r in rows
        ]


def _vector(row: Sequence[float]) -> str:
    return "[" + ",".join(f"{float(x):.7f}" for x in row) + "]"


class PgVectorIndex:
    """HNSW over cosine distance. Approximate, so evals keep using the exact index."""

    def __init__(self, database: Database, model_id: str, dim: int) -> None:
        self._db = database
        self._model_id = model_id
        self._dim = dim

    def __len__(self) -> int:
        with self._db.connection() as conn:
            row = conn.execute("SELECT count(*) FROM ai.merchant_embeddings").fetchone()
        return int(row[0]) if row else 0

    def drop_other_models(self) -> int:
        with self._db.connection() as conn:
            return conn.execute(
                "DELETE FROM ai.merchant_embeddings WHERE model_id <> %s", (self._model_id,)
            ).rowcount

    def upsert(self, entries: Sequence[IndexEntry], vectors: Vectors) -> None:
        if vectors.shape != (len(entries), self._dim):
            raise ValueError(f"expected vectors of shape ({len(entries)}, {self._dim})")
        rows = [
            (e.merchant_key, self._model_id, e.text, e.category_id, _vector(v))
            for e, v in zip(entries, vectors, strict=True)
        ]
        with self._db.connection() as conn, conn.cursor() as cur:
            cur.executemany(
                """INSERT INTO ai.merchant_embeddings
                       (merchant_key, model_id, text, category_id, embedding)
                   VALUES (%s, %s, %s, %s, %s::vector)
                   ON CONFLICT (merchant_key) DO UPDATE SET
                       model_id = EXCLUDED.model_id, text = EXCLUDED.text,
                       category_id = EXCLUDED.category_id, embedding = EXCLUDED.embedding""",
                rows,
            )

    def remove(self, keys: Sequence[MerchantKey]) -> None:
        with self._db.connection() as conn:
            conn.execute(
                "DELETE FROM ai.merchant_embeddings WHERE merchant_key = ANY(%s)", (list(keys),)
            )

    def search(self, queries: Vectors, k: int) -> list[list[Neighbour]]:
        if k <= 0:
            return [[] for _ in range(len(queries))]
        results: list[list[Neighbour]] = []
        with self._db.connection() as conn:
            for query in np.asarray(queries):
                vector = _vector(query)
                rows = conn.execute(
                    """SELECT merchant_key, text, category_id, 1 - (embedding <=> %s::vector)
                       FROM ai.merchant_embeddings
                       ORDER BY embedding <=> %s::vector LIMIT %s""",
                    (vector, vector, k),
                ).fetchall()
                results.append(
                    [
                        Neighbour(IndexEntry(MerchantKey(r[0]), r[1], r[2]), float(r[3]))
                        for r in rows
                    ]
                )
        return results


@dataclass(frozen=True)
class Storage:
    database: Database
    dictionary: PostgresDictionary
    learning: PostgresLearningStore
    skeletons: PostgresSkeletonStore
    call_log: PostgresCallLog

    def close(self) -> None:
        self.database.close()


def open_storage(dsn: str, taxonomy: Taxonomy, *, require_dml_only: bool = False) -> Storage:
    """Open the pool. ``require_dml_only`` refuses a login that could change the schema:
    the service asks for it, tools that run as the owner do not."""
    database = Database(dsn)
    database.open()
    if require_dml_only:
        try:
            assert_dml_only(database)
        except Exception:
            database.close()
            raise
    return Storage(
        database,
        PostgresDictionary(database, taxonomy),
        PostgresLearningStore(database),
        PostgresSkeletonStore(database),
        PostgresCallLog(database),
    )
