-- ============================================================================
-- Migration: 011_behavioral_fraud_review_center.sql
-- Feature: Behavioral Fraud Review Center
-- Scope: Server-side review queue for behavioural alerts raised ON DEVICE by the
--        mobile FraudDetectionService. Devices upload minimal alert metadata
--        (score, level, signal breakdown, amount, transaction ref) - never the
--        user's raw transaction history. Admin verdicts are advisory only: they
--        never move money, block a user, or modify any ledger entry.
-- ============================================================================

-- 1. Fraud Alerts (review queue)
CREATE TABLE IF NOT EXISTS fraud_alerts (
    id BIGINT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    client_alert_id VARCHAR(64) NOT NULL,          -- UUID generated on device (idempotency key)
    transaction_ref VARCHAR(100),                  -- device-side transaction id (opaque reference)
    title VARCHAR(255) NOT NULL,                   -- merchant / description of the flagged expense
    amount NUMERIC(20, 2) NOT NULL DEFAULT 0,
    risk_level VARCHAR(10) NOT NULL CHECK (risk_level IN ('LOW', 'MEDIUM', 'HIGH')),
    risk_score INT NOT NULL CHECK (risk_score BETWEEN 0 AND 100),
    signals TEXT,                                  -- JSON array: [{code, points, message}]
    reasons TEXT,                                  -- JSON array of human readable reasons
    detected_at TIMESTAMP NOT NULL DEFAULT NOW(),  -- device detection time
    review_status VARCHAR(20) NOT NULL DEFAULT 'PENDING'
        CHECK (review_status IN ('PENDING', 'CONFIRMED_FRAUD', 'FALSE_POSITIVE', 'ESCALATED')),
    reviewed_by VARCHAR(100),
    reviewed_at TIMESTAMP,
    review_note TEXT,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

-- Idempotent device uploads: one row per (user, client alert)
CREATE UNIQUE INDEX IF NOT EXISTS uq_fraud_alert_client
    ON fraud_alerts(user_id, client_alert_id)
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_fraud_alert_status_score
    ON fraud_alerts(review_status, risk_score DESC)
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_fraud_alert_level_status
    ON fraud_alerts(risk_level, review_status)
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_fraud_alert_user
    ON fraud_alerts(user_id, detected_at DESC)
    WHERE deleted = 0;

CREATE INDEX IF NOT EXISTS idx_fraud_alert_reviewed_at
    ON fraud_alerts(user_id, reviewed_at)
    WHERE deleted = 0 AND reviewed_at IS NOT NULL;

-- 2. Fraud Alert Review Events (immutable audit trail)
CREATE TABLE IF NOT EXISTS fraud_alert_events (
    id BIGINT PRIMARY KEY,
    alert_id BIGINT NOT NULL REFERENCES fraud_alerts(id) ON DELETE CASCADE,
    actor_id VARCHAR(100),
    action VARCHAR(30) NOT NULL
        CHECK (action IN ('RECEIVED', 'CONFIRM_FRAUD', 'MARK_FALSE_POSITIVE', 'ESCALATE', 'REOPEN')),
    previous_status VARCHAR(20),
    new_status VARCHAR(20),
    note TEXT,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_fraud_events_alert
    ON fraud_alert_events(alert_id, create_time DESC);

-- 3. RBAC capabilities
INSERT INTO auth_capabilities (code, resource, action, description) VALUES
    ('fraud:read', 'fraud', 'read', 'Inspect Behavioral Fraud Review Center alerts, score breakdowns, and review history'),
    ('fraud:review', 'fraud', 'review', 'Record fraud review verdicts (confirm, false positive, escalate, reopen)')
ON CONFLICT DO NOTHING;

-- Default grants: SUPER_ADMIN (all), FINANCE_AUDITOR (read + review), READ_ONLY_VIEWER (read)
INSERT INTO auth_role_template_capabilities (role_template_id, capability_id)
SELECT r.id, c.id
FROM auth_role_templates r
JOIN auth_capabilities c ON c.code IN ('fraud:read', 'fraud:review') AND c.deleted = 0
WHERE r.deleted = 0 AND r.name IN ('SUPER_ADMIN', 'FINANCE_AUDITOR')
ON CONFLICT DO NOTHING;

INSERT INTO auth_role_template_capabilities (role_template_id, capability_id)
SELECT r.id, c.id
FROM auth_role_templates r
JOIN auth_capabilities c ON c.code = 'fraud:read' AND c.deleted = 0
WHERE r.deleted = 0 AND r.name = 'READ_ONLY_VIEWER'
ON CONFLICT DO NOTHING;
