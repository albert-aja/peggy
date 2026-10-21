-- ============================================================================
-- Migration: 005_historical_balance_tracking.sql
-- Feature: Historical Balance Tracking, Daily Snapshots & Reconstruction
-- ============================================================================

-- 1. Pocket Opening Balances Table
-- Establishes auditable starting balances and effective dates for pockets
CREATE TABLE IF NOT EXISTS pocket_opening_balances (
    id BIGINT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    pocket_id BIGINT NOT NULL,
    amount NUMERIC(15, 2) NOT NULL,
    currency VARCHAR(10) NOT NULL DEFAULT 'IDR',
    effective_date DATE NOT NULL,
    notes TEXT,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_pocket_opening_date 
    ON pocket_opening_balances(pocket_id, effective_date) 
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_pob_user_pocket 
    ON pocket_opening_balances(user_id, pocket_id);

CREATE INDEX IF NOT EXISTS idx_pob_effective_date 
    ON pocket_opening_balances(pocket_id, effective_date);

-- 2. Pocket Balance Snapshots Table
-- Performance checkpoints storing end-of-day balances per pocket
CREATE TABLE IF NOT EXISTS pocket_balance_snapshots (
    id BIGINT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    pocket_id BIGINT NOT NULL,
    snapshot_date DATE NOT NULL,
    balance NUMERIC(15, 2) NOT NULL,
    currency VARCHAR(10) NOT NULL DEFAULT 'IDR',
    is_stale INT DEFAULT 0,
    reconstructed_at TIMESTAMP,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_pocket_snapshot_date 
    ON pocket_balance_snapshots(pocket_id, snapshot_date) 
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_pbs_pocket_date 
    ON pocket_balance_snapshots(pocket_id, snapshot_date);

CREATE INDEX IF NOT EXISTS idx_pbs_user_date 
    ON pocket_balance_snapshots(user_id, snapshot_date);

CREATE INDEX IF NOT EXISTS idx_pbs_stale 
    ON pocket_balance_snapshots(is_stale) 
    WHERE is_stale = 1 AND deleted = 0;

-- 3. Historical Balance Reconstruction & Snapshot Jobs Table
-- Provides operational visibility, auditability, and retryable tracking for snapshot builds
CREATE TABLE IF NOT EXISTS historical_balance_jobs (
    id BIGINT PRIMARY KEY,
    user_id BIGINT,
    pocket_id BIGINT,
    job_type VARCHAR(50) NOT NULL,
    from_date DATE,
    to_date DATE,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING',
    total_snapshots INT DEFAULT 0,
    processed_snapshots INT DEFAULT 0,
    execution_time_ms BIGINT DEFAULT 0,
    error_message TEXT,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_hbj_status 
    ON historical_balance_jobs(status, create_time DESC);

CREATE INDEX IF NOT EXISTS idx_hbj_pocket 
    ON historical_balance_jobs(pocket_id, create_time DESC);
