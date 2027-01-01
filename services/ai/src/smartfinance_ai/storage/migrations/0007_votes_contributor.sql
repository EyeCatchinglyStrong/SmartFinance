-- A contributor is an HMAC, never an id or a phone number (003 FR-041). The aggregator refuses
-- anything else before it gets here. This is for the day it does not.
ALTER TABLE ai.votes ADD CONSTRAINT votes_contributor_is_an_hmac
    CHECK (contributor ~ '^[0-9a-fA-F]{32,128}$');
