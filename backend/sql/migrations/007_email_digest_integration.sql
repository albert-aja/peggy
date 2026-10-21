-- ============================================================================
-- Migration: 007_email_digest_integration.sql
-- Feature: Enterprise Email Integration & Scheduled Monthly Financial Digest
-- ============================================================================

CREATE TABLE IF NOT EXISTS user_email_preferences (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    email VARCHAR(255) NOT NULL,
    monthly_digest_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    budget_alerts_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    bill_reminders_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    preferred_currency VARCHAR(10) NOT NULL DEFAULT 'IDR',
    last_digest_sent_at TIMESTAMP,
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted INT DEFAULT 0,
    CONSTRAINT uq_user_email_pref UNIQUE (user_id)
);

CREATE INDEX IF NOT EXISTS idx_user_email_pref_user ON user_email_preferences(user_id);
CREATE INDEX IF NOT EXISTS idx_user_email_pref_enabled ON user_email_preferences(monthly_digest_enabled) WHERE deleted = 0;

-- Relax execution_logs constraint if present
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_constraint 
        WHERE conname = 'execution_logs_execution_type_check'
    ) THEN
        ALTER TABLE execution_logs DROP CONSTRAINT execution_logs_execution_type_check;
        ALTER TABLE execution_logs ADD CONSTRAINT execution_logs_execution_type_check 
            CHECK (execution_type IN ('recurring', 'interest', 'market_feed', 'snapshot', 'monthly_digest', 'email_digest'));
    END IF;
END $$;
