-- Peggy database schema (cleaned SQL)
-- Generated from markdown/database-schema-sql.md

-- Extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users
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
$$ LANGUAGE plpgsql;

CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION handle_new_user();

-- Pockets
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

-- Categories & Subcategories
CREATE TABLE IF NOT EXISTS categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  type TEXT CHECK (type IN ('income','expense')) NOT NULL,
  svg_path TEXT,
  sort_order INT DEFAULT 0,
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

-- Merchants & Tags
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

-- Countries & Currencies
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

-- Lookups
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

-- Translations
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

-- Transactions & Entities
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
  client_id VARCHAR(64),
  version INT DEFAULT 1,
  transaction_time TIMESTAMP,
  completed_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW(),
  deleted_at TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_transactions_user_id ON transactions(user_id);

CREATE UNIQUE INDEX IF NOT EXISTS uniq_execution_key ON transactions(user_id, execution_key)
  WHERE execution_key IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uniq_transactions_user_client_id ON transactions(user_id, client_id)
  WHERE client_id IS NOT NULL AND deleted_at IS NULL;

-- Recurring rules & Interest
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

-- Reminders, Events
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

-- Rule engine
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

-- Profiles, Tags, Budgets, Goals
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

-- Enable RLS
ALTER TABLE IF EXISTS users ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS pockets ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS transactions ENABLE ROW LEVEL SECURITY;

-- Example policy: users_all
CREATE POLICY IF NOT EXISTS users_all
ON users FOR ALL
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Standard policy template for user-owned tables (example: pockets)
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

-- =====================================================
-- AQUASCAPE EXPANSION TABLES
-- =====================================================

CREATE TABLE IF NOT EXISTS aquascape_tanks (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT,
  name VARCHAR(255) NOT NULL DEFAULT 'My Financial Sanctuary',
  water_quality INT NOT NULL DEFAULT 95,
  eco_balance INT NOT NULL DEFAULT 90,
  level INT NOT NULL DEFAULT 1,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS aquascape_creatures (
  id BIGSERIAL PRIMARY KEY,
  tank_id BIGINT NOT NULL REFERENCES aquascape_tanks(id) ON DELETE CASCADE,
  species VARCHAR(100) NOT NULL,
  name VARCHAR(100) NOT NULL,
  rarity VARCHAR(50) DEFAULT 'COMMON',
  health INT DEFAULT 100,
  is_flora BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- =====================================================
-- ECONOMY LEARNING SYSTEM TABLES
-- =====================================================

CREATE TABLE IF NOT EXISTS learning_paths (
  id BIGSERIAL PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  icon VARCHAR(100),
  difficulty_level VARCHAR(50) DEFAULT 'BEGINNER',
  sort_order INT DEFAULT 0,
  is_published BOOLEAN DEFAULT FALSE,
  total_xp INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS learning_units (
  id BIGSERIAL PRIMARY KEY,
  path_id BIGINT NOT NULL REFERENCES learning_paths(id) ON DELETE CASCADE,
  unit_order INT DEFAULT 1,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  total_xp INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS learning_lessons (
  id BIGSERIAL PRIMARY KEY,
  unit_id BIGINT NOT NULL REFERENCES learning_units(id) ON DELETE CASCADE,
  lesson_order INT DEFAULT 1,
  title VARCHAR(255) NOT NULL,
  summary TEXT,
  content TEXT,
  xp_reward INT DEFAULT 25,
  type VARCHAR(50) DEFAULT 'LESSON',
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS quiz_questions (
  id BIGSERIAL PRIMARY KEY,
  lesson_id BIGINT NOT NULL REFERENCES learning_lessons(id) ON DELETE CASCADE,
  question_order INT DEFAULT 1,
  question TEXT NOT NULL,
  options_json TEXT NOT NULL,
  correct_index INT NOT NULL,
  explanation TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS user_learning_progress (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  lesson_id BIGINT NOT NULL REFERENCES learning_lessons(id) ON DELETE CASCADE,
  is_completed BOOLEAN DEFAULT TRUE,
  earned_xp INT DEFAULT 25,
  completed_at TIMESTAMP DEFAULT NOW(),
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, lesson_id)
);

CREATE TABLE IF NOT EXISTS economy_concepts (
  id VARCHAR(100) PRIMARY KEY,
  slug VARCHAR(100) UNIQUE NOT NULL,
  title VARCHAR(255) NOT NULL,
  category VARCHAR(100) NOT NULL,
  short_description TEXT NOT NULL,
  definition TEXT NOT NULL,
  sections_json JSONB,
  tags TEXT[],
  related_concept_ids TEXT[],
  related_event_ids TEXT[],
  linked_lesson_ids BIGINT[],
  is_published BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS economy_events (
  id VARCHAR(100) PRIMARY KEY,
  slug VARCHAR(100) UNIQUE NOT NULL,
  title VARCHAR(255) NOT NULL,
  category VARCHAR(100) NOT NULL,
  start_year INT NOT NULL,
  end_year INT,
  geographic_scope VARCHAR(150),
  summary TEXT NOT NULL,
  causes TEXT,
  consequences TEXT,
  milestones_json JSONB,
  related_concept_ids TEXT[],
  linked_lesson_ids BIGINT[],
  is_published BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- =====================================================
-- POCKET COLLABORATION TABLES
-- =====================================================

CREATE TABLE IF NOT EXISTS pocket_roles (
  id BIGSERIAL PRIMARY KEY,
  pocket_id BIGINT NOT NULL REFERENCES pockets(id) ON DELETE CASCADE,
  name VARCHAR(100) NOT NULL,
  template_id BIGINT,
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_pocket_roles_pocket_id ON pocket_roles(pocket_id);

CREATE TABLE IF NOT EXISTS pocket_users (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  pocket_id BIGINT NOT NULL REFERENCES pockets(id) ON DELETE CASCADE,
  role_id BIGINT NOT NULL REFERENCES pocket_roles(id),
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  deleted INT DEFAULT 0,
  CONSTRAINT uq_pocket_user UNIQUE(pocket_id, user_id)
);

CREATE UNIQUE INDEX IF NOT EXISTS uniq_pocket_user_active 
  ON pocket_users(pocket_id, user_id) 
  WHERE deleted = 0;

CREATE TABLE IF NOT EXISTS pocket_invitations (
  id BIGSERIAL PRIMARY KEY,
  pocket_id BIGINT NOT NULL REFERENCES pockets(id) ON DELETE CASCADE,
  invited_user_id BIGINT NOT NULL,
  invited_by BIGINT NOT NULL,
  role_id BIGINT REFERENCES pocket_roles(id),
  role VARCHAR(50),
  status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','rejected','cancelled','expired')),
  expires_at TIMESTAMP NOT NULL,
  responded_at TIMESTAMP,
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_pocket_invitations_invited_user ON pocket_invitations(invited_user_id);
CREATE INDEX IF NOT EXISTS idx_pocket_invitations_pocket_id ON pocket_invitations(pocket_id);
CREATE UNIQUE INDEX IF NOT EXISTS uniq_pocket_invitation_pending 
  ON pocket_invitations(pocket_id, invited_user_id) 
  WHERE status = 'pending' AND deleted = 0;

-- =====================================================
-- CONTACTS & RECENT INTERACTIONS TABLES
-- =====================================================

CREATE TABLE IF NOT EXISTS contacts (
  id BIGSERIAL PRIMARY KEY,
  user_id_1 BIGINT NOT NULL,
  user_id_2 BIGINT NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'blocked')),
  requested_by BIGINT NOT NULL,
  blocked_by BIGINT,
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  deleted INT DEFAULT 0,
  CONSTRAINT ck_contact_order CHECK (user_id_1 < user_id_2),
  CONSTRAINT ck_contact_requested_by CHECK (requested_by = user_id_1 OR requested_by = user_id_2),
  CONSTRAINT uq_contact_pair UNIQUE (user_id_1, user_id_2)
);

CREATE INDEX IF NOT EXISTS idx_contacts_user1 ON contacts(user_id_1);
CREATE INDEX IF NOT EXISTS idx_contacts_user2 ON contacts(user_id_2);
CREATE INDEX IF NOT EXISTS idx_contacts_status ON contacts(status);

CREATE TABLE IF NOT EXISTS recent_interactions (
  user_id BIGINT NOT NULL,
  other_user_id BIGINT NOT NULL,
  last_interacted_at TIMESTAMP NOT NULL,
  interaction_count INT NOT NULL DEFAULT 1,
  score NUMERIC(10, 4) NOT NULL DEFAULT 1.0,
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  PRIMARY KEY (user_id, other_user_id),
  CONSTRAINT ck_not_self_interaction CHECK (user_id <> other_user_id)
);

CREATE INDEX IF NOT EXISTS idx_recent_interactions_user_time ON recent_interactions(user_id, last_interacted_at DESC);
CREATE INDEX IF NOT EXISTS idx_recent_interactions_user_score ON recent_interactions(user_id, score DESC);

-- =====================================================
-- SOCIAL ACTIVITY FOUNDATION TABLES
-- =====================================================

CREATE TABLE IF NOT EXISTS activities (
  id BIGSERIAL PRIMARY KEY,
  pocket_id BIGINT REFERENCES pockets(id) ON DELETE SET NULL,
  actor_user_id BIGINT NOT NULL,
  event_type VARCHAR(100) NOT NULL,
  entity_type VARCHAR(50),
  entity_id BIGINT,
  metadata JSONB,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_activities_actor ON activities(actor_user_id);
CREATE INDEX IF NOT EXISTS idx_activities_pocket ON activities(pocket_id);

CREATE TABLE IF NOT EXISTS comments (
  id BIGSERIAL PRIMARY KEY,
  activity_id BIGINT REFERENCES activities(id) ON DELETE CASCADE,
  pocket_id BIGINT REFERENCES pockets(id) ON DELETE CASCADE,
  target_type VARCHAR(30) NOT NULL DEFAULT 'ACTIVITY',
  target_id BIGINT,
  parent_id BIGINT REFERENCES comments(id) ON DELETE CASCADE,
  author_user_id BIGINT NOT NULL,
  content TEXT NOT NULL,
  deleted INT DEFAULT 0,
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_comments_activity ON comments(activity_id);
CREATE INDEX IF NOT EXISTS idx_comments_target ON comments(target_type, target_id, deleted);
CREATE INDEX IF NOT EXISTS idx_comments_pocket ON comments(pocket_id);
CREATE INDEX IF NOT EXISTS idx_comments_parent ON comments(parent_id);

CREATE TABLE IF NOT EXISTS reactions (
  id BIGSERIAL PRIMARY KEY,
  activity_id BIGINT REFERENCES activities(id) ON DELETE CASCADE,
  pocket_id BIGINT REFERENCES pockets(id) ON DELETE CASCADE,
  target_type VARCHAR(30) NOT NULL DEFAULT 'ACTIVITY',
  target_id BIGINT,
  user_id BIGINT NOT NULL,
  reaction_type VARCHAR(50) NOT NULL,
  create_time TIMESTAMP DEFAULT NOW(),
  created_at TIMESTAMP DEFAULT NOW(),
  CONSTRAINT uq_target_user_reaction UNIQUE(target_type, target_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_reactions_target ON reactions(target_type, target_id);
CREATE INDEX IF NOT EXISTS idx_reactions_pocket ON reactions(pocket_id);

CREATE TABLE IF NOT EXISTS comment_mentions (
  id BIGSERIAL PRIMARY KEY,
  comment_id BIGINT NOT NULL REFERENCES comments(id) ON DELETE CASCADE,
  pocket_id BIGINT NOT NULL REFERENCES pockets(id) ON DELETE CASCADE,
  mentioned_user_id BIGINT NOT NULL,
  mention_text VARCHAR(100) NOT NULL,
  start_index INT,
  end_index INT,
  create_time TIMESTAMP DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_mentions_comment ON comment_mentions(comment_id);
CREATE INDEX IF NOT EXISTS idx_mentions_user ON comment_mentions(mentioned_user_id);
CREATE INDEX IF NOT EXISTS idx_mentions_pocket ON comment_mentions(pocket_id);

-- =====================================================
-- NOTIFICATION SYSTEM TABLES
-- =====================================================

CREATE TABLE IF NOT EXISTS notifications (
  id BIGSERIAL PRIMARY KEY,
  notification_type VARCHAR(100) NOT NULL,
  category VARCHAR(50) NOT NULL,
  priority VARCHAR(20) NOT NULL DEFAULT 'NORMAL' CHECK (priority IN ('CRITICAL', 'HIGH', 'NORMAL', 'LOW')),
  actor_type VARCHAR(50) DEFAULT 'USER',
  actor_id BIGINT,
  reference_type VARCHAR(50),
  reference_id BIGINT,
  deep_link VARCHAR(255),
  template_key VARCHAR(100) NOT NULL,
  template_params JSONB NOT NULL DEFAULT '{}'::jsonb,
  default_delivery_mode VARCHAR(20) NOT NULL DEFAULT 'IMMEDIATE' CHECK (default_delivery_mode IN ('IMMEDIATE', 'BATCHED', 'SCHEDULED', 'DIGEST')),
  idempotency_key VARCHAR(128) UNIQUE,
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  deleted INT DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_notifications_type ON notifications(notification_type);
CREATE INDEX IF NOT EXISTS idx_notifications_ref ON notifications(reference_type, reference_id);

CREATE TABLE IF NOT EXISTS notification_recipients (
  id BIGSERIAL PRIMARY KEY,
  notification_id BIGINT NOT NULL REFERENCES notifications(id) ON DELETE CASCADE,
  recipient_user_id BIGINT NOT NULL,
  rendered_title VARCHAR(255) NOT NULL,
  rendered_body TEXT NOT NULL,
  is_seen BOOLEAN NOT NULL DEFAULT FALSE,
  seen_at TIMESTAMP,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  read_at TIMESTAMP,
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  deleted INT DEFAULT 0,
  CONSTRAINT uq_notification_recipient UNIQUE(notification_id, recipient_user_id)
);

CREATE INDEX IF NOT EXISTS idx_notif_recipients_inbox ON notification_recipients(recipient_user_id, is_read, create_time DESC);
CREATE INDEX IF NOT EXISTS idx_notif_recipients_unseen ON notification_recipients(recipient_user_id) WHERE is_seen = FALSE AND deleted = 0;

CREATE TABLE IF NOT EXISTS notification_preferences (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  category VARCHAR(50) NOT NULL,
  channel VARCHAR(20) NOT NULL DEFAULT 'IN_APP' CHECK (channel IN ('IN_APP', 'PUSH', 'EMAIL', 'SMS')),
  is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  quiet_hours_start TIME,
  quiet_hours_end TIME,
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  CONSTRAINT uq_user_pref UNIQUE(user_id, category, channel)
);

CREATE INDEX IF NOT EXISTS idx_notif_preferences_user ON notification_preferences(user_id);

CREATE TABLE IF NOT EXISTS notification_pocket_preferences (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL,
  pocket_id BIGINT NOT NULL REFERENCES pockets(id) ON DELETE CASCADE,
  is_muted BOOLEAN NOT NULL DEFAULT FALSE,
  mute_chat BOOLEAN NOT NULL DEFAULT FALSE,
  mute_transactions BOOLEAN NOT NULL DEFAULT FALSE,
  create_time TIMESTAMP DEFAULT NOW(),
  update_time TIMESTAMP DEFAULT NOW(),
  CONSTRAINT uq_user_pocket_pref UNIQUE(user_id, pocket_id)
);

CREATE INDEX IF NOT EXISTS idx_notif_pocket_pref ON notification_pocket_preferences(user_id, pocket_id);

-- Master Data Request System
CREATE SEQUENCE IF NOT EXISTS request_ticket_seq
    AS BIGINT
    START WITH 1
    INCREMENT BY 1
    NO CYCLE;

CREATE TABLE IF NOT EXISTS merchant_aliases (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    merchant_id UUID NOT NULL REFERENCES merchants(id) ON DELETE CASCADE,
    alias TEXT NOT NULL,
    normalized_alias TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    deleted_at TIMESTAMP,
    CONSTRAINT uq_merchant_normalized_alias UNIQUE (merchant_id, normalized_alias)
);

CREATE INDEX IF NOT EXISTS idx_merchant_aliases_norm ON merchant_aliases(normalized_alias) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_merchant_aliases_merchant ON merchant_aliases(merchant_id);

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
-- FCM User Device Tokens for Push Notifications
CREATE TABLE IF NOT EXISTS user_device_tokens (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL,
    token VARCHAR(512) NOT NULL,
    device_type VARCHAR(20) NOT NULL DEFAULT 'ANDROID' CHECK (device_type IN ('ANDROID', 'IOS', 'WEB')),
    device_name VARCHAR(100),
    last_used_at TIMESTAMP DEFAULT NOW(),
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW(),
    deleted INT DEFAULT 0,
    CONSTRAINT uq_user_device_token UNIQUE (user_id, token)
);

CREATE INDEX IF NOT EXISTS idx_device_tokens_user ON user_device_tokens(user_id) WHERE deleted = 0;

-- End of schema

