BEGIN;

CREATE TABLE character_progress (
    realm_id text NOT NULL CHECK (length(realm_id) > 0),
    slot_hash bytea NOT NULL CHECK (octet_length(slot_hash) = 32),
    revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
    payload jsonb NOT NULL CHECK (
        jsonb_typeof(payload) = 'object'
        AND payload ? 'schema'
        AND payload ? 'progress'
        AND jsonb_typeof(payload -> 'schema') = 'number'
        AND jsonb_typeof(payload -> 'progress') = 'object'
    ),
    updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (realm_id, slot_hash)
);

COMMIT;
