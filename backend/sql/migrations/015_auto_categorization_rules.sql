-- ============================================================================
-- Migration: 015_auto_categorization_rules.sql
-- Feature: User-Defined Custom Auto-Categorization Rules Engine
-- Scope: User-specific deterministic & regex rules for merchant/description
--        matching to auto-assign category, subcategory, essentiality, and tags.
-- ============================================================================

CREATE TABLE IF NOT EXISTS user_categorization_rules (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(80) NOT NULL,
    name VARCHAR(120) NOT NULL,
    pattern_type VARCHAR(30) NOT NULL DEFAULT 'contains', -- contains, regex, exact, startsWith, endsWith
    pattern TEXT NOT NULL,
    case_sensitive BOOLEAN NOT NULL DEFAULT false,
    target_category_id VARCHAR(60) NOT NULL,
    target_subcategory_id VARCHAR(60),
    target_essentiality VARCHAR(20) NOT NULL DEFAULT 'unspecified', -- needs, wants, unspecified
    target_tags TEXT NOT NULL DEFAULT '[]', -- JSON array string e.g. ["#utility", "#monthly"]
    min_amount NUMERIC(16, 2),
    max_amount NUMERIC(16, 2),
    priority INT NOT NULL DEFAULT 0,
    is_enabled BOOLEAN NOT NULL DEFAULT true,
    match_count INT NOT NULL DEFAULT 0,
    last_matched_at TIMESTAMP,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0
);

-- Compound index for rapid rule lookup and priority execution per user
CREATE INDEX IF NOT EXISTS idx_user_rules_user_priority 
    ON user_categorization_rules(user_id, priority ASC, is_enabled) 
    WHERE deleted = 0;

-- Index for pattern type analysis
CREATE INDEX IF NOT EXISTS idx_user_rules_pattern_type 
    ON user_categorization_rules(pattern_type) 
    WHERE deleted = 0;

-- Index for target category correlation
CREATE INDEX IF NOT EXISTS idx_user_rules_category 
    ON user_categorization_rules(target_category_id) 
    WHERE deleted = 0;
