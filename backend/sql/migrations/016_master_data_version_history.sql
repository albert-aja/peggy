-- ============================================================================
-- Migration: 016_master_data_version_history.sql
-- Feature: Master Data Version History & 1-Tap Rollback
-- Scope: Immutable per-entity revision log for merchants, categories and
--        institutions. Every create/update/delete/rollback stores a full
--        business-field snapshot so any revision can be restored in one tap.
-- ============================================================================

CREATE TABLE IF NOT EXISTS master_data_revisions (
    id VARCHAR(64) PRIMARY KEY,
    entity_type VARCHAR(20) NOT NULL,            -- MERCHANT, CATEGORY, INSTITUTION
    entity_id BIGINT NOT NULL,
    revision_no INT NOT NULL,
    action VARCHAR(20) NOT NULL,                 -- BASELINE, CREATE, UPDATE, DELETE, ROLLBACK
    snapshot TEXT NOT NULL,                      -- JSON of business fields (no id/audit columns)
    changed_fields TEXT NOT NULL DEFAULT '[]',   -- JSON array of field names differing from previous revision
    actor_id VARCHAR(80),
    reason VARCHAR(255),
    rolled_back_from_revision INT,               -- set on ROLLBACK: revision_no that was restored
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0,
    CONSTRAINT uq_md_revisions_entity_rev UNIQUE (entity_type, entity_id, revision_no)
);

CREATE INDEX IF NOT EXISTS idx_md_revisions_entity
    ON master_data_revisions(entity_type, entity_id, revision_no DESC);

CREATE INDEX IF NOT EXISTS idx_md_revisions_recent
    ON master_data_revisions(create_time DESC);
