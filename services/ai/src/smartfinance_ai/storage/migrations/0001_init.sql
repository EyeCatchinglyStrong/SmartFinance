-- AI service schema (INV-5: this role owns "ai" and has no grants elsewhere).
-- CREATE EXTENSION needs a privileged role the first time; run it once as an admin
-- if the service role is not allowed to.
CREATE EXTENSION IF NOT EXISTS vector;

-- Global merchant dictionary. Authoritative here (architecture §9.1). Deleted entries
-- stay as tombstones so devices can be told about the removal in a delta.
CREATE SEQUENCE ai.dictionary_version;

CREATE TABLE ai.dictionary_entries (
    merchant_key text PRIMARY KEY,
    category_id  text NOT NULL,
    version      bigint NOT NULL,
    deleted      boolean NOT NULL DEFAULT false,
    source       text NOT NULL,
    updated_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX dictionary_entries_version ON ai.dictionary_entries (version);

-- Feedback votes (§7.4). Pseudonymous: contributor is an HMAC computed by core.
CREATE TABLE ai.votes (
    merchant_key text NOT NULL,
    contributor  text NOT NULL,
    category_id  text NOT NULL,
    voted_at     timestamptz NOT NULL,
    PRIMARY KEY (merchant_key, contributor)
);
CREATE INDEX votes_contributor ON ai.votes (contributor);
CREATE INDEX votes_voted_at ON ai.votes (voted_at);

-- Admin queue: merchants whose votes disagree, or disagree with a curated entry.
CREATE TABLE ai.conflicts (
    merchant_key     text PRIMARY KEY,
    tally            jsonb NOT NULL,
    current_category text,
    created_at       timestamptz NOT NULL
);

-- Every promotion, demotion, and revert; what makes them reversible.
CREATE TABLE ai.promotion_log (
    id                bigserial PRIMARY KEY,
    merchant_key      text NOT NULL,
    previous_category text,
    new_category      text,
    version           bigint NOT NULL,
    at                timestamptz NOT NULL,
    reason            text NOT NULL
);
CREATE INDEX promotion_log_merchant ON ai.promotion_log (merchant_key, id DESC);

-- Labeled merchants for retrieval (L4). One model at a time: rows of another model
-- are replaced at startup, so a search never compares vectors across models.
CREATE TABLE ai.merchant_embeddings (
    merchant_key text PRIMARY KEY,
    model_id     text NOT NULL,
    text         text NOT NULL,
    category_id  text NOT NULL,
    embedding    vector(384) NOT NULL
);
CREATE INDEX merchant_embeddings_hnsw
    ON ai.merchant_embeddings USING hnsw (embedding vector_cosine_ops);

-- Masked SMS skeletons for template induction (§7.5).
CREATE TABLE ai.skeleton_samples (
    id          bigserial PRIMARY KEY,
    sender_id   text NOT NULL,
    skeleton    text NOT NULL,
    received_at timestamptz NOT NULL
);
CREATE INDEX skeleton_samples_sender ON ai.skeleton_samples (sender_id, id);
CREATE INDEX skeleton_samples_received ON ai.skeleton_samples (received_at);

CREATE TABLE ai.induction_attempts (
    signature text PRIMARY KEY,
    size      integer NOT NULL,
    proposed  boolean NOT NULL
);
