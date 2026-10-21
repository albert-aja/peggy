-- Database Schema (SQL-formatted)
-- Generated summary: CREATE statements and RLS/policy snippets
-- Keep `markdown/database-schema.md` as-is; this file mirrors schema in SQL form.

-- =========================================
-- EXTENSIONS
-- =========================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =========================================
-- USERS
-- =========================================
CREATE TABLE IF NOT EXISTS users (
id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
email TEXT,
pin_hash TEXT,
biometric_enabled BOOLEAN DEFAULT FALSE,
last_login_at TIMESTAMP,
created_at TIMESTAMP DEFAULT NOW(),
updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);

-- Trigger to auto-create a `users` row when a new auth user is created
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
INSERT INTO users (id, email)
VALUES (NEW.id, NEW.email);
RETURN NEW;
END;

$$
LANGUAGE plpgsql;

CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION handle_new_user();

-- =========================================
-- POCKETS
-- =========================================
CREATE TABLE IF NOT EXISTS pockets (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  name TEXT NOT NULL,
  type TEXT CHECK (type IN ('asset','liability','investment')),
  balance NUMERIC DEFAULT 0,
  currency TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_pockets_user_id ON pockets(user_id);

-- =========================================
-- CATEGORIES & SUBCATEGORIES
-- =========================================
CREATE TABLE IF NOT EXISTS categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  type TEXT CHECK (type IN ('income','expense')) NOT NULL,
  current_svg TEXT,
  default_svg TEXT,
  color TEXT,
  sort_order INT DEFAULT 0,
  is_essential BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS subcategories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  category_id UUID REFERENCES categories(id) ON DELETE CASCADE,
  is_essential BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

-- =========================================
-- MERCHANTS & TAGS
-- =========================================
CREATE TABLE IF NOT EXISTS merchants (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  normalized_name TEXT NOT NULL,
  icon_logo TEXT,
  category_id UUID REFERENCES categories(id) ON DELETE CASCADE,
  subcategory_id UUID REFERENCES subcategories(id) ON DELETE CASCADE,
  is_verified BOOLEAN DEFAULT FALSE,
  popularity_score INT,
  country_id UUID REFERENCES countries(id) ON DELETE CASCADE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS merchant_tags (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tag TEXT UNIQUE NOT NULL,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS merchant_tag_relations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  merchant_id UUID REFERENCES merchants(id) ON DELETE CASCADE,
  tag_id UUID REFERENCES merchant_tags(id) ON DELETE CASCADE
);

-- =========================================
-- COUNTRIES & CURRENCIES
-- =========================================
CREATE TABLE IF NOT EXISTS currencies (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  code TEXT NOT NULL,
  symbol TEXT NOT NULL,
  decimal_places INT DEFAULT 2,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS countries (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  iso2_code TEXT UNIQUE NOT NULL,
  iso3_code TEXT UNIQUE,
  name TEXT NOT NULL,
  currency_id UUID REFERENCES currencies(id) ON DELETE RESTRICT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

-- =========================================
-- LOOKUPS: pocket_types, institutions, etc.
-- =========================================
CREATE TABLE IF NOT EXISTS pocket_types (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  code TEXT UNIQUE NOT NULL,
  item_order INT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS institutions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  code TEXT NOT NULL,
  type TEXT CHECK (type IN ('bank','ewallet','cash','other')),
  item_order INT,
  icon_logo TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS institution_types (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  item_order INT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

-- =========================================
-- TRANSLATIONS
-- =========================================
CREATE TABLE IF NOT EXISTS translations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  entity_type TEXT NOT NULL,
  entity_id UUID NOT NULL,
  field TEXT NOT NULL,
  language_code TEXT NOT NULL,
  value TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP,
  UNIQUE(entity_type, entity_id, field, language_code)
);

-- =========================================
-- TRANSACTIONS & ENTITIES
-- =========================================
CREATE TABLE IF NOT EXISTS entities (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  name TEXT,
  normalized_name TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  pocket_id UUID REFERENCES pockets(id),
  amount NUMERIC NOT NULL,
  type TEXT CHECK (type IN ('income','expense','transfer')),
  status TEXT CHECK (status IN ('pending','completed','cancelled')),
  source TEXT CHECK (source IN ('manual','qris_scan','recurring','interest')),
  merchant_name TEXT,
  merchant_normalized TEXT,
  category_id UUID REFERENCES categories(id),
  entity_id UUID REFERENCES entities(id),
  confidence_score NUMERIC,
  metadata JSONB,
  execution_key TEXT,
  transaction_time TIMESTAMP,
  completed_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_transactions_user_id ON transactions(user_id);

CREATE UNIQUE INDEX IF NOT EXISTS uniq_execution_key ON transactions(user_id, execution_key)
  WHERE execution_key IS NOT NULL;

-- =========================================
-- RECURRING RULES & INTEREST
-- =========================================
CREATE TABLE IF NOT EXISTS recurring_rules (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  amount NUMERIC NOT NULL,
  type TEXT CHECK (type IN ('income','expense')),
  pocket_id UUID REFERENCES pockets(id),
  category_id UUID REFERENCES categories(id),
  frequency TEXT CHECK (frequency IN ('daily','weekly','monthly')),
  interval INT DEFAULT 1,
  next_execution_at TIMESTAMP,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS interest_sources (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  pocket_id UUID REFERENCES pockets(id),
  rate NUMERIC,
  calculation_method TEXT CHECK (calculation_method IN ('simple','compound')),
  next_execution_at TIMESTAMP,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS execution_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  execution_type TEXT CHECK (execution_type IN ('recurring','interest')),
  reference_id UUID,
  execution_key TEXT,
  status TEXT CHECK (status IN ('success','failed')),
  metadata JSONB,
  executed_at TIMESTAMP DEFAULT NOW()
);

-- =========================================
-- REMINDERS, EVENTS
-- =========================================
CREATE TABLE IF NOT EXISTS reminders (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  reference_type TEXT CHECK (reference_type IN ('transaction','recurring')),
  reference_id UUID,
  remind_at TIMESTAMP,
  is_triggered BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS events (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  type TEXT CHECK (type IN ('anomaly','spike','pattern')),
  reference_id UUID,
  metadata JSONB,
  created_at TIMESTAMP DEFAULT NOW()
);

-- =========================================
-- RULE ENGINE
-- =========================================
CREATE TABLE IF NOT EXISTS rules (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  name TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS rule_conditions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  rule_id UUID REFERENCES rules(id) ON DELETE CASCADE,
  field TEXT,
  operator TEXT,
  value TEXT
);

CREATE TABLE IF NOT EXISTS rule_actions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  rule_id UUID REFERENCES rules(id) ON DELETE CASCADE,
  action_type TEXT,
  action_value TEXT
);

CREATE TABLE IF NOT EXISTS decision_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  transaction_id UUID REFERENCES transactions(id),
  rule_id UUID REFERENCES rules(id),
  confidence_score NUMERIC,
  created_at TIMESTAMP DEFAULT NOW()
);

-- =========================================
-- PROFILES, TAGS, BUDGETS, GOALS
-- =========================================
CREATE TABLE IF NOT EXISTS user_profiles (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  discipline_score NUMERIC,
  impulsiveness_score NUMERIC,
  consistency_score NUMERIC,
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS tags (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  name TEXT
);

CREATE TABLE IF NOT EXISTS transaction_tags (
  transaction_id UUID REFERENCES transactions(id) ON DELETE CASCADE,
  tag_id UUID REFERENCES tags(id) ON DELETE CASCADE,
  PRIMARY KEY (transaction_id, tag_id)
);

CREATE TABLE IF NOT EXISTS budgets (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  category_id UUID REFERENCES categories(id),
  amount NUMERIC,
  period TEXT,
  start_date TIMESTAMP,
  end_date TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS goals (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  name TEXT,
  target_amount NUMERIC,
  current_amount NUMERIC,
  target_date TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS deposits (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  pocket_id UUID REFERENCES pockets(id),
  principal NUMERIC,
  interest_rate NUMERIC,
  start_date TIMESTAMP,
  end_date TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS merchant_preferences (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE DEFAULT auth.uid(),
  merchant_normalized TEXT,
  preferred_pocket_id UUID REFERENCES pockets(id),
  usage_count INT DEFAULT 0,
  confidence_score NUMERIC,
  last_used_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, merchant_normalized)
);

CREATE TABLE IF NOT EXISTS admins (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  username TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'admin' CHECK (role IN ('admin','super_admin')),
  is_active BOOLEAN DEFAULT TRUE,
  last_login_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- =========================================
-- ENABLE RLS (examples)
-- =========================================
ALTER TABLE IF EXISTS users ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS pockets ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS transactions ENABLE ROW LEVEL SECURITY;

-- Example policy: users_all
CREATE POLICY IF NOT EXISTS users_all
ON users FOR ALL
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Standard policy template for user-owned tables
-- Example: pockets
CREATE POLICY IF NOT EXISTS pockets_all ON pockets FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Transaction tags policy: enforce that referenced transaction belongs to the user
CREATE POLICY IF NOT EXISTS transaction_tags_all
ON transaction_tags FOR ALL
USING (
  EXISTS (
    SELECT 1 FROM transactions
    WHERE transactions.id = transaction_tags.transaction_id
    AND transactions.user_id = auth.uid()
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM transactions
    WHERE transactions.id = transaction_tags.transaction_id
    AND transactions.user_id = auth.uid()
  )
);

-- End of SQL-formatted summary
$$
