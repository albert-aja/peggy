-- ============================================================================
-- Migration: 006_market_feed_scheduler.sql
-- Feature: Background Pull for External Market Feeds & Scheduled Currency Rates
-- ============================================================================

-- Ensure uuid extension is available
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. Persistent Market Exchange Rates Table (Snapshots and fallback store)
CREATE TABLE IF NOT EXISTS market_exchange_rates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    base_currency VARCHAR(10) NOT NULL,
    target_currency VARCHAR(10) NOT NULL,
    rate NUMERIC(20, 8) NOT NULL,
    provider VARCHAR(100) NOT NULL DEFAULT 'Peggy Market Engine',
    is_fallback BOOLEAN DEFAULT FALSE,
    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    CONSTRAINT uq_base_target_date UNIQUE(base_currency, target_currency, effective_date)
);

CREATE INDEX IF NOT EXISTS idx_market_rates_base_date ON market_exchange_rates(base_currency, effective_date DESC);
CREATE INDEX IF NOT EXISTS idx_market_rates_target ON market_exchange_rates(target_currency);

-- 2. Relax execution_logs execution_type check constraint if present to permit 'market_feed'
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_constraint 
        WHERE conname = 'execution_logs_execution_type_check'
    ) THEN
        ALTER TABLE execution_logs DROP CONSTRAINT execution_logs_execution_type_check;
        ALTER TABLE execution_logs ADD CONSTRAINT execution_logs_execution_type_check 
            CHECK (execution_type IN ('recurring', 'interest', 'market_feed', 'snapshot'));
    END IF;
END $$;
