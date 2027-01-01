-- Template induction (018 T007, architecture §7.5). A skeleton is a bank message whose values
-- the device replaced with placeholders. Only what passed the PII gate gets here (FR-021).

-- One message format of one bank. The devices in it are counted when asked, not kept as a
-- number, because they leave again when their skeletons expire.
CREATE TABLE ai.skeleton_clusters (
    cluster_id        text PRIMARY KEY,
    bank_id           text NOT NULL,
    shape_key         text NOT NULL,
    muted_until       timestamptz,
    -- For the worker that proposes templates: the devices there were when the LLM was last
    -- asked about this format, and until when one worker has it to itself.
    attempted_devices int NOT NULL DEFAULT 0,
    leased_until      timestamptz,
    created_at        timestamptz NOT NULL,
    UNIQUE (bank_id, shape_key)
);

-- Pseudonymous: the contributor is an HMAC of the device id, computed by core. The same text
-- from two devices is two rows, since k counts devices.
CREATE TABLE ai.template_skeletons (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    cluster_id       text NOT NULL REFERENCES ai.skeleton_clusters,
    sender_id        text NOT NULL,
    -- The gate refuses digits. This is for the day it has a hole.
    skeleton_text    text NOT NULL CHECK (skeleton_text !~ '[0-9٠-٩۰-۹]'),
    skeleton_hash    text NOT NULL CHECK (skeleton_hash ~ '^[0-9a-f]{64}$'),
    contributor_hmac text NOT NULL CHECK (contributor_hmac ~ '^([0-9a-f]{2}){16,64}$'),
    bundle_version   int NOT NULL,
    created_at       timestamptz NOT NULL,
    UNIQUE (cluster_id, contributor_hmac, skeleton_hash)
);
CREATE INDEX template_skeletons_created ON ai.template_skeletons (created_at);

CREATE TABLE ai.template_proposals_ai (
    id               uuid PRIMARY KEY,
    cluster_id       text NOT NULL REFERENCES ai.skeleton_clusters ON DELETE CASCADE,
    proposed_pattern text NOT NULL,
    proposed_yaml    text NOT NULL,
    provenance       jsonb NOT NULL,
    status           text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'rejected')),
    reject_reason    text,
    created_at       timestamptz NOT NULL,
    closed_at        timestamptz
);
CREATE INDEX template_proposals_ai_cluster ON ai.template_proposals_ai (cluster_id);
CREATE UNIQUE INDEX template_proposals_ai_open ON ai.template_proposals_ai (cluster_id)
    WHERE status = 'open';

-- Filled by an event that core never published. Without a contributor their rows, if there
-- are any, could not count toward k.
DROP TABLE ai.skeleton_samples;
DROP TABLE ai.induction_attempts;
