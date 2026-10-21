-- ============================================================================
-- Migration: 003_commodity_daily_prices.sql
-- Feature: Multi-Country Daily Item Price Intelligence (Fuel, LPG Gas, Staples)
-- ============================================================================

-- Ensure uuid extension is available
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. Commodity Categories (e.g. Fuel, LPG Gas, Staple Food, Utilities)
CREATE TABLE IF NOT EXISTS commodity_categories (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(50) UNIQUE NOT NULL,      -- 'FUEL', 'LPG_GAS', 'STAPLE_FOOD', 'UTILITIES'
    name VARCHAR(100) NOT NULL,
    icon VARCHAR(50),                      -- 'local_gas_station', 'propane_tank', 'shopping_basket'
    display_order INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- 2. Standardized Commodity Items (Multi-Country catalog)
CREATE TABLE IF NOT EXISTS commodity_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    category_id UUID NOT NULL REFERENCES commodity_categories(id) ON DELETE RESTRICT,
    code VARCHAR(100) UNIQUE NOT NULL,     -- e.g. 'ID_PERTALITE_90', 'ID_PERTAMAX_92', 'US_GAS_REGULAR_87'
    name VARCHAR(150) NOT NULL,            -- e.g. 'Pertalite (RON 90)', 'Pertamax (RON 92)'
    standard_unit VARCHAR(30) NOT NULL,    -- 'LITER', 'GALLON', 'KG', 'CYLINDER_5_5KG', 'CYLINDER_12KG'
    description TEXT,
    is_subsidized BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- 3. Administrative Regions / States / Provinces (Scoped per Country)
CREATE TABLE IF NOT EXISTS commodity_regions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    country_id UUID NOT NULL REFERENCES countries(id) ON DELETE CASCADE,
    region_code VARCHAR(50) NOT NULL,      -- e.g. 'ID-JK' (DKI Jakarta), 'US-CA' (California), 'GB-ENG' (England)
    name VARCHAR(150) NOT NULL,            -- 'DKI Jakarta', 'California', 'Greater London'
    type VARCHAR(50) DEFAULT 'PROVINCE',   -- 'PROVINCE', 'STATE', 'PREFECTURE', 'SPECIAL_ZONE'
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    CONSTRAINT uq_region_country UNIQUE(country_id, region_code)
);

-- 4. Latest Price Snapshot (Fast querying with fallback indicator)
CREATE TABLE IF NOT EXISTS commodity_price_snapshots (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    item_id UUID NOT NULL REFERENCES commodity_items(id) ON DELETE CASCADE,
    region_id UUID NOT NULL REFERENCES commodity_regions(id) ON DELETE CASCADE,
    country_id UUID NOT NULL REFERENCES countries(id) ON DELETE CASCADE,
    currency_code VARCHAR(10) NOT NULL,    -- 'IDR', 'USD', 'GBP', 'JPY'
    price_original NUMERIC(15, 4) NOT NULL,-- e.g. 12300.00 (IDR), 3.49 (USD)
    price_unit VARCHAR(30) NOT NULL,       -- 'LITER', 'GALLON', 'KG'
    normalized_price_per_liter NUMERIC(15, 4), -- Normalized for cross-border comparison ($/gal -> $/L)
    price_change_24h NUMERIC(8, 4) DEFAULT 0.0, -- % change from previous day
    effective_date DATE NOT NULL,
    source_provider VARCHAR(50) NOT NULL,  -- 'MYPERTAMINA', 'PATRANIAGA_CMS', 'SP2KP', 'US_EIA'
    is_fallback BOOLEAN DEFAULT FALSE,     -- true if fetched from emergency fallback source
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    CONSTRAINT uq_item_region_snapshot UNIQUE(item_id, region_id)
);

-- 5. Time-Series Historical Prices (For trend charts & volatility alerts)
CREATE TABLE IF NOT EXISTS commodity_price_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    item_id UUID NOT NULL REFERENCES commodity_items(id) ON DELETE CASCADE,
    region_id UUID NOT NULL REFERENCES commodity_regions(id) ON DELETE CASCADE,
    price NUMERIC(15, 4) NOT NULL,
    currency_code VARCHAR(10) NOT NULL,
    recorded_date DATE NOT NULL,
    source_provider VARCHAR(50) NOT NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    CONSTRAINT uq_item_region_date UNIQUE(item_id, region_id, recorded_date)
);

-- 6. User Watchlist & Price Spike Alerts
CREATE TABLE IF NOT EXISTS user_commodity_watchlist (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    item_id UUID NOT NULL REFERENCES commodity_items(id) ON DELETE CASCADE,
    region_id UUID NOT NULL REFERENCES commodity_regions(id) ON DELETE CASCADE,
    alert_threshold_percent NUMERIC(5, 2) DEFAULT 5.00, -- notify if price changes >= 5%
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW(),
    CONSTRAINT uq_user_watched_item UNIQUE(user_id, item_id, region_id)
);

-- Indexes for lightning fast lookups
CREATE INDEX IF NOT EXISTS idx_snapshot_country_cat ON commodity_price_snapshots(country_id, item_id);
CREATE INDEX IF NOT EXISTS idx_snapshot_region ON commodity_price_snapshots(region_id);
CREATE INDEX IF NOT EXISTS idx_history_item_date ON commodity_price_history(item_id, region_id, recorded_date DESC);
CREATE INDEX IF NOT EXISTS idx_regions_country ON commodity_regions(country_id);

-- ----------------------------------------------------------------------------
-- Initial Seeds
-- ----------------------------------------------------------------------------

-- Categories
INSERT INTO commodity_categories (code, name, icon, display_order)
VALUES 
    ('FUEL', 'Automotive Fuel (BBM)', 'local_gas_station', 1),
    ('LPG_GAS', 'Household Gas (LPG)', 'propane_tank', 2),
    ('STAPLE_FOOD', 'Staple Groceries (Sembako)', 'shopping_basket', 3),
    ('UTILITIES', 'Electricity & Water', 'bolt', 4)
ON CONFLICT (code) DO NOTHING;
