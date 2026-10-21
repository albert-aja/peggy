-- ============================================================================
-- Migration: 002_api_discovery.sql
-- Feature: SP2KP API Endpoint Discovery Crawler & Endpoint Catalog
-- ============================================================================

-- Ensure uuid extension is available
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. API Discovery Runs Table
CREATE TABLE IF NOT EXISTS api_discovery_runs (
    id VARCHAR(64) PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    started_at TIMESTAMP NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMP,
    status VARCHAR(30) NOT NULL DEFAULT 'RUNNING' CHECK (status IN ('RUNNING', 'COMPLETED', 'FAILED', 'PARTIALLY_COMPLETED')),
    assets_scanned INT NOT NULL DEFAULT 0,
    candidates_found INT NOT NULL DEFAULT 0,
    endpoints_verified INT NOT NULL DEFAULT 0,
    error_count INT NOT NULL DEFAULT 0,
    summary TEXT,
    metadata JSONB,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_discovery_runs_status ON api_discovery_runs(status, started_at DESC);
CREATE INDEX IF NOT EXISTS idx_discovery_runs_created ON api_discovery_runs(create_time DESC);

-- 2. API Discovery Frontend Assets Table
CREATE TABLE IF NOT EXISTS api_discovery_assets (
    id VARCHAR(64) PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    asset_url TEXT NOT NULL UNIQUE,
    content_hash VARCHAR(64),
    last_fetched_at TIMESTAMP,
    http_status INT,
    file_size_bytes BIGINT,
    scan_status VARCHAR(30) NOT NULL DEFAULT 'PENDING' CHECK (scan_status IN ('PENDING', 'SCANNED', 'FAILED', 'UNCHANGED')),
    error_message TEXT,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_discovery_assets_hash ON api_discovery_assets(content_hash);
CREATE INDEX IF NOT EXISTS idx_discovery_assets_status ON api_discovery_assets(scan_status);

-- 3. API Endpoint Catalog Table
CREATE TABLE IF NOT EXISTS api_endpoint_catalog (
    id VARCHAR(64) PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    host VARCHAR(255) NOT NULL,
    path TEXT NOT NULL,
    http_method VARCHAR(20) NOT NULL,
    discovery_source VARCHAR(50) NOT NULL CHECK (discovery_source IN ('FRONTEND_ASSET', 'HAR_IMPORT', 'CANDIDATE_GENERATION', 'MANUAL')),
    verification_status VARCHAR(50) NOT NULL DEFAULT 'UNVERIFIED' CHECK (verification_status IN (
        'UNVERIFIED',
        'VERIFIED_SUCCESS',
        'VERIFIED_EMPTY',
        'METHOD_MISMATCH',
        'VALIDATION_ERROR',
        'AUTH_REQUIRED',
        'FORBIDDEN',
        'NOT_FOUND',
        'RATE_LIMITED',
        'SERVER_ERROR',
        'UNKNOWN'
    )),
    confidence VARCHAR(20) NOT NULL DEFAULT 'MEDIUM' CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
    first_discovered_at TIMESTAMP DEFAULT NOW(),
    last_observed_at TIMESTAMP DEFAULT NOW(),
    last_verified_at TIMESTAMP,
    last_http_status INT,
    request_content_type VARCHAR(100),
    request_fields JSONB,
    query_parameters JSONB,
    response_content_type VARCHAR(100),
    response_schema_summary TEXT,
    consecutive_missing_count INT DEFAULT 0,
    lifecycle_status VARCHAR(30) NOT NULL DEFAULT 'ACTIVE' CHECK (lifecycle_status IN ('ACTIVE', 'MISSING', 'DEPRECATED', 'REMOVED')),
    notes TEXT,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0,
    CONSTRAINT uq_endpoint_catalog_host_path_method UNIQUE (host, path, http_method)
);

CREATE INDEX IF NOT EXISTS idx_endpoint_catalog_host_path ON api_endpoint_catalog(host, path);
CREATE INDEX IF NOT EXISTS idx_endpoint_catalog_status ON api_endpoint_catalog(verification_status);
CREATE INDEX IF NOT EXISTS idx_endpoint_catalog_lifecycle ON api_endpoint_catalog(lifecycle_status);
CREATE INDEX IF NOT EXISTS idx_endpoint_catalog_observed ON api_endpoint_catalog(last_observed_at DESC);

-- 4. API Endpoint Observations Table
CREATE TABLE IF NOT EXISTS api_endpoint_observations (
    id VARCHAR(64) PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    endpoint_id VARCHAR(64) NOT NULL REFERENCES api_endpoint_catalog(id) ON DELETE CASCADE,
    discovery_run_id VARCHAR(64) REFERENCES api_discovery_runs(id) ON DELETE SET NULL,
    observation_type VARCHAR(50) NOT NULL CHECK (observation_type IN ('ASSET_SCAN', 'HAR_IMPORT', 'ACTIVE_PROBE', 'CANDIDATE_GEN')),
    observed_at TIMESTAMP DEFAULT NOW(),
    http_status INT,
    response_content_type VARCHAR(100),
    response_size_bytes BIGINT,
    evidence_summary TEXT,
    sanitized_error TEXT,
    metadata JSONB,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_endpoint_obs_endpoint ON api_endpoint_observations(endpoint_id, observed_at DESC);
CREATE INDEX IF NOT EXISTS idx_endpoint_obs_run ON api_endpoint_observations(discovery_run_id);
CREATE INDEX IF NOT EXISTS idx_endpoint_obs_type ON api_endpoint_observations(observation_type);

-- 5. API Endpoint Change Events Table
CREATE TABLE IF NOT EXISTS api_endpoint_change_events (
    id VARCHAR(64) PRIMARY KEY DEFAULT uuid_generate_v4()::text,
    endpoint_id VARCHAR(64) NOT NULL REFERENCES api_endpoint_catalog(id) ON DELETE CASCADE,
    discovery_run_id VARCHAR(64) REFERENCES api_discovery_runs(id) ON DELETE SET NULL,
    change_type VARCHAR(50) NOT NULL CHECK (change_type IN (
        'NEW_ENDPOINT',
        'REMOVED_ENDPOINT',
        'HTTP_METHOD_CHANGE',
        'PARAMETER_CHANGE',
        'CONTENT_TYPE_CHANGE',
        'STATUS_CHANGE',
        'SCHEMA_CHANGE',
        'LIFECYCLE_CHANGE'
    )),
    previous_value TEXT,
    new_value TEXT,
    description TEXT,
    created_at TIMESTAMP DEFAULT NOW(),
    create_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_change_events_endpoint ON api_endpoint_change_events(endpoint_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_change_events_run ON api_endpoint_change_events(discovery_run_id);
CREATE INDEX IF NOT EXISTS idx_change_events_type ON api_endpoint_change_events(change_type);
