-- ============================================================================
-- Migration: 008_financial_data_quality_center.sql
-- Feature: Financial Data Quality Center & Operational Integrity Monitoring
-- ============================================================================

-- Ensure uuid extension is available
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. Data Quality Issues Registry
-- Stores actionable findings, severity, deduplication, and lifecycle state
CREATE TABLE IF NOT EXISTS data_quality_issues (
    id BIGINT PRIMARY KEY,
    issue_code VARCHAR(100) NOT NULL,
    severity VARCHAR(20) NOT NULL CHECK (severity IN ('CRITICAL', 'HIGH', 'MEDIUM', 'LOW', 'INFO')),
    status VARCHAR(20) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'ACKNOWLEDGED', 'RESOLVED', 'DISMISSED')),
    scope_type VARCHAR(20) NOT NULL CHECK (scope_type IN ('USER', 'POCKET', 'SYSTEM')),
    scope_id BIGINT,
    user_id BIGINT,
    resource_type VARCHAR(50) CHECK (resource_type IN ('TRANSACTION', 'POCKET', 'JOB', 'DATA_FEED', 'SNAPSHOT', 'SYNC_OUTBOX', 'SYSTEM')),
    resource_id VARCHAR(100),
    deduplication_key VARCHAR(255) NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    details TEXT,
    first_detected_at TIMESTAMP NOT NULL DEFAULT NOW(),
    last_detected_at TIMESTAMP NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMP,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_dq_issue_dedup 
    ON data_quality_issues(deduplication_key) 
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_dq_issue_user_status 
    ON data_quality_issues(user_id, status) 
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_dq_issue_scope 
    ON data_quality_issues(scope_type, scope_id) 
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_dq_issue_severity_status 
    ON data_quality_issues(severity, status) 
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_dq_issue_resource 
    ON data_quality_issues(resource_type, resource_id) 
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_dq_issue_code 
    ON data_quality_issues(issue_code) 
    WHERE deleted = 0;

-- 2. Data Quality Check Runs Log
-- Records standalone check execution telemetry, run times, and outcome summary
CREATE TABLE IF NOT EXISTS data_quality_check_runs (
    id BIGINT PRIMARY KEY,
    check_code VARCHAR(100) NOT NULL,
    scope_type VARCHAR(20) NOT NULL CHECK (scope_type IN ('USER', 'POCKET', 'SYSTEM')),
    scope_id BIGINT,
    status VARCHAR(20) NOT NULL CHECK (status IN ('RUNNING', 'SUCCESS', 'FAILED')),
    started_at TIMESTAMP NOT NULL DEFAULT NOW(),
    finished_at TIMESTAMP,
    findings_count INT NOT NULL DEFAULT 0,
    error_summary TEXT,
    triggered_by VARCHAR(100),
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_dq_run_check_code 
    ON data_quality_check_runs(check_code, started_at DESC);

CREATE INDEX IF NOT EXISTS idx_dq_run_status 
    ON data_quality_check_runs(status, started_at DESC);

CREATE INDEX IF NOT EXISTS idx_dq_run_scope 
    ON data_quality_check_runs(scope_type, scope_id);

-- 3. Data Quality Issue Lifecycle Events (Audit Trail)
-- Immutable audit record for state transitions (OPEN -> ACKNOWLEDGED -> RESOLVED / DISMISSED)
CREATE TABLE IF NOT EXISTS data_quality_issue_events (
    id BIGINT PRIMARY KEY,
    issue_id BIGINT NOT NULL REFERENCES data_quality_issues(id) ON DELETE CASCADE,
    actor_id VARCHAR(100),
    action VARCHAR(50) NOT NULL CHECK (action IN ('DETECTED', 'ACKNOWLEDGED', 'RESOLVED', 'DISMISSED', 'REOPENED', 'RECHECKED')),
    previous_status VARCHAR(20),
    new_status VARCHAR(20),
    note TEXT,
    create_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_dq_events_issue 
    ON data_quality_issue_events(issue_id, create_time DESC);
