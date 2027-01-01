"""Skeletons, clusters, and template proposals in Postgres (018 T007).

Whoever needs a cluster to stay locks its row first and the rows below it afterwards, so
submissions, decisions, and the purge never wait for each other in a circle.
"""

import uuid
from collections.abc import Sequence
from datetime import datetime

from psycopg.types.json import Jsonb

from smartfinance_ai.induction.cluster import Member
from smartfinance_ai.induction.store import MAX_MEMBERS, MAX_PER_DEVICE, Proposal, Skeleton
from smartfinance_ai.storage.database import Database


class PostgresSkeletonStore:
    def __init__(self, database: Database) -> None:
        self._db = database

    def submit(self, skeletons: Sequence[Skeleton]) -> int:
        clusters = {skeleton.cluster_id: skeleton for skeleton in skeletons}
        new = 0
        with self._db.connection() as conn:
            for name, first in sorted(clusters.items()):
                # The update changes nothing. It takes the lock that DO NOTHING would not.
                conn.execute(
                    """INSERT INTO ai.skeleton_clusters
                           (cluster_id, bank_id, shape_key, created_at)
                       VALUES (%s, %s, %s, %s)
                       ON CONFLICT (cluster_id) DO UPDATE SET cluster_id = EXCLUDED.cluster_id""",
                    (name, first.bank_id, first.shape_key, first.at),
                )
            for skeleton in skeletons:
                new += conn.execute(
                    """INSERT INTO ai.template_skeletons
                           (cluster_id, sender_id, skeleton_text, skeleton_hash,
                            contributor_hmac, bundle_version, created_at)
                       VALUES (%s, %s, %s, %s, %s, %s, %s)
                       ON CONFLICT DO NOTHING""",
                    (
                        skeleton.cluster_id,
                        skeleton.sender_id,
                        skeleton.text,
                        skeleton.text_hash,
                        skeleton.contributor,
                        skeleton.bundle_version,
                        skeleton.at,
                    ),
                ).rowcount
        return new

    def members(self, cluster: str) -> list[Member]:
        with self._db.connection() as conn:
            rows = conn.execute(
                """SELECT skeleton_text, contributor_hmac FROM (
                       SELECT skeleton_text, contributor_hmac, created_at, row_number() OVER (
                           PARTITION BY contributor_hmac ORDER BY created_at DESC, id
                       ) AS place
                       FROM ai.template_skeletons WHERE cluster_id = %s
                   ) AS ranked
                   WHERE place <= %s ORDER BY place, created_at DESC LIMIT %s""",
                (cluster, MAX_PER_DEVICE, MAX_MEMBERS),
            ).fetchall()
        return [Member(*row) for row in rows]

    def ready(self, k: int, now: datetime) -> list[str]:
        with self._db.connection() as conn:
            rows = conn.execute(
                """SELECT cluster_id
                   FROM ai.skeleton_clusters c JOIN ai.template_skeletons s USING (cluster_id)
                   WHERE (c.muted_until IS NULL OR c.muted_until <= %s)
                     AND NOT EXISTS (SELECT 1 FROM ai.template_proposals_ai p
                                     WHERE p.cluster_id = c.cluster_id AND p.status = 'open')
                   GROUP BY cluster_id HAVING count(DISTINCT s.contributor_hmac) >= %s
                   ORDER BY cluster_id""",
                (now, k),
            ).fetchall()
        return [row[0] for row in rows]

    def add_proposal(self, proposal: Proposal) -> bool:
        with self._db.connection() as conn:
            return (
                conn.execute(
                    """INSERT INTO ai.template_proposals_ai
                           (id, cluster_id, proposed_pattern, proposed_yaml, provenance, created_at)
                       VALUES (%s, %s, %s, %s, %s, %s)
                       ON CONFLICT (cluster_id) WHERE status = 'open' DO NOTHING""",
                    (
                        proposal.proposal_id,
                        proposal.cluster_id,
                        proposal.pattern,
                        proposal.yaml,
                        Jsonb(dict(proposal.provenance)),
                        proposal.at,
                    ),
                ).rowcount
                == 1
            )

    def reject(
        self, proposal_id: uuid.UUID, reason: str, *, muted_until: datetime, at: datetime
    ) -> bool:
        with self._db.connection() as conn:
            row = conn.execute(
                """SELECT c.cluster_id
                   FROM ai.skeleton_clusters c JOIN ai.template_proposals_ai p USING (cluster_id)
                   WHERE p.id = %s FOR UPDATE OF c""",
                (proposal_id,),
            ).fetchone()
            if row is None:
                return False
            closed = conn.execute(
                """UPDATE ai.template_proposals_ai
                   SET status = 'rejected', reject_reason = %s, closed_at = %s
                   WHERE id = %s AND status = 'open'""",
                (reason, at, proposal_id),
            ).rowcount
            if closed:
                conn.execute(
                    "UPDATE ai.skeleton_clusters SET muted_until = %s WHERE cluster_id = %s",
                    (muted_until, row[0]),
                )
        return True

    def purge_before(self, cutoff: datetime) -> int:
        with self._db.connection() as conn:
            purged = conn.execute(
                "DELETE FROM ai.template_skeletons WHERE created_at < %s", (cutoff,)
            ).rowcount
            # Locked first and looked at again afterwards: a device may have sent something for
            # one of them in between. One that is locked already is being used.
            idle = conn.execute(
                """SELECT cluster_id FROM ai.skeleton_clusters c
                   WHERE NOT EXISTS (SELECT 1 FROM ai.template_skeletons s
                                     WHERE s.cluster_id = c.cluster_id)
                   FOR UPDATE SKIP LOCKED"""
            ).fetchall()
            conn.execute(
                """DELETE FROM ai.skeleton_clusters c
                   WHERE cluster_id = ANY(%s)
                     AND (muted_until IS NULL OR muted_until < %s)
                     AND NOT EXISTS (SELECT 1 FROM ai.template_skeletons s
                                     WHERE s.cluster_id = c.cluster_id)
                     AND NOT EXISTS (SELECT 1 FROM ai.template_proposals_ai p
                                     WHERE p.cluster_id = c.cluster_id AND p.status = 'open')""",
                ([row[0] for row in idle], cutoff),
            )
        return purged
