-- ============================================================================
-- Migration: 001_master_data_requests.sql
-- Feature: Master Data Request System (Institutions & Merchants)
-- ============================================================================

-- Ensure uuid extension is available
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. PostgreSQL Sequence for request ticket codes
-- Concurrency-safe global running number
CREATE SEQUENCE IF NOT EXISTS request_ticket_seq
    AS BIGINT
    START WITH 1
    INCREMENT BY 1
    NO CYCLE;

-- 2. Merchant Aliases Table
-- Allows alternative names/aliases to map to known merchants
CREATE TABLE IF NOT EXISTS merchant_aliases (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    merchant_id UUID NOT NULL REFERENCES merchants(id) ON DELETE CASCADE,
    alias TEXT NOT NULL,
    normalized_alias TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    deleted_at TIMESTAMP,
    CONSTRAINT uq_merchant_normalized_alias UNIQUE (merchant_id, normalized_alias)
);

CREATE INDEX IF NOT EXISTS idx_merchant_aliases_norm ON merchant_aliases(normalized_alias)
    WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_merchant_aliases_merchant ON merchant_aliases(merchant_id);

-- 3. Master Data Requests Table
CREATE TABLE IF NOT EXISTS master_data_requests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    ticket_code VARCHAR(32) NOT NULL,
    category VARCHAR(10) NOT NULL CHECK (category IN ('INS', 'MRC')),
    scope VARCHAR(10) NOT NULL DEFAULT 'LOCAL' CHECK (scope IN ('LOCAL', 'GLB')),
    country_code VARCHAR(10),
    country_id UUID REFERENCES countries(id) ON DELETE SET NULL,
    requested_name TEXT NOT NULL,
    normalized_name TEXT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'PROCESSING', 'DONE', 'REJECTED')),
    requester_id VARCHAR(64) NOT NULL,
    reviewer_id VARCHAR(64),
    review_notes TEXT,
    rejection_reason TEXT,
    possible_duplicate_id UUID REFERENCES merchants(id) ON DELETE SET NULL,
    result_entity_type VARCHAR(10),
    result_entity_id UUID,
    payload JSONB,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    deleted_at TIMESTAMP,
    CONSTRAINT uq_master_data_requests_ticket UNIQUE (ticket_code)
);

CREATE INDEX IF NOT EXISTS idx_md_requests_requester ON master_data_requests(requester_id, created_at);
CREATE INDEX IF NOT EXISTS idx_md_requests_status_category ON master_data_requests(status, category);
CREATE INDEX IF NOT EXISTS idx_md_requests_norm_country ON master_data_requests(normalized_name, country_code);
CREATE INDEX IF NOT EXISTS idx_md_requests_created ON master_data_requests(created_at DESC);

-- 4. Pending Pocket Intents Table
-- Preserves incomplete pocket creations while requested institution is pending approval
CREATE TABLE IF NOT EXISTS pending_pocket_intents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    request_id UUID NOT NULL REFERENCES master_data_requests(id) ON DELETE CASCADE,
    requester_id VARCHAR(64) NOT NULL,
    pocket_payload JSONB NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'WAITING' CHECK (status IN ('WAITING', 'PROCESSING', 'COMPLETED', 'FAILED', 'CANCELLED')),
    created_pocket_id VARCHAR(64),
    idempotency_key VARCHAR(64) NOT NULL,
    error_message TEXT,
    retry_count INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    deleted_at TIMESTAMP,
    CONSTRAINT uq_pending_intents_idempotency UNIQUE (idempotency_key)
);

CREATE INDEX IF NOT EXISTS idx_pending_intents_request ON pending_pocket_intents(request_id, status);
CREATE INDEX IF NOT EXISTS idx_pending_intents_requester ON pending_pocket_intents(requester_id, created_at);

-- 5. Extend pockets table with institution_id reference if not present
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'pockets' AND column_name = 'institution_id'
    ) THEN
        ALTER TABLE pockets ADD COLUMN institution_id UUID REFERENCES institutions(id) ON DELETE SET NULL;
        CREATE INDEX IF NOT EXISTS idx_pockets_institution_id ON pockets(institution_id);
    END IF;
END $$;
