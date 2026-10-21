# Database Schema — Peggy

This document summarizes the database objects (tables, indexes, triggers, RLS policies) found in the project SQL schema. It is a cleaned and organized view intended for documentation and quick reference.

## Extensions

- `uuid-ossp` — provides `uuid_generate_v4()`.

## Summary by area

- Auth & Users
- Core: Pockets & Transactions
- Catalog / Reference: Categories, Currencies, Countries, Pocket types, Institutions
- Recurring, Interest & Execution
- Rules & Decisioning
- Profiles, Tags, Budgets, Goals
- Admins & Utilities
- RLS Policies & Triggers

---

## Auth & Users

### `users`

- Columns:
  - `id` UUID PRIMARY KEY — references `auth.users(id)` ON DELETE CASCADE
  - `email` TEXT
  - `pin_hash` TEXT
  - `biometric_enabled` BOOLEAN DEFAULT FALSE
  - `last_login_at` TIMESTAMP
  - `created_at` TIMESTAMP DEFAULT NOW()
  - `updated_at` TIMESTAMP DEFAULT NOW()
- Indexes: `idx_users_email` on `email`
- Triggers / functions:
  - `handle_new_user()` — called by `on_auth_user_created` AFTER INSERT ON `auth.users` to auto-create a row in `users`.

---

## Core

### `pockets`

- Columns:
  - `id` UUID PRIMARY KEY DEFAULT `uuid_generate_v4()`
  - `user_id` UUID REFERENCES `users(id)` ON DELETE CASCADE DEFAULT `auth.uid()`
  - `name` TEXT NOT NULL
  - `type` TEXT CHECK (type IN ('asset','liability','investment'))
  - `balance` NUMERIC DEFAULT 0
  - `currency` TEXT
  - timestamps: `created_at`, `updated_at`, and `deleted_at`
- Indexes: `idx_pockets_user_id` on `user_id`

### `transactions`

- Columns:
  - `id` UUID PRIMARY KEY DEFAULT `uuid_generate_v4()`
  - `user_id` UUID REFERENCES `users(id)` ON DELETE CASCADE DEFAULT `auth.uid()`
  - `pocket_id` UUID REFERENCES `pockets(id)`
  - `amount` NUMERIC NOT NULL
  - `type` TEXT CHECK (type IN ('income','expense','transfer'))
  - `status` TEXT CHECK (status IN ('pending','completed','cancelled'))
  - `source` TEXT CHECK (source IN ('manual','qris_scan','recurring','interest'))
  - merchant fields: `merchant_name`, `merchant_normalized`
  - `category_id` UUID REFERENCES `categories(id)`
  - `entity_id` UUID REFERENCES `entities(id)`
  - `confidence_score` NUMERIC, `metadata` JSONB
  - `execution_key` TEXT (unique per user when present)
  - timestamps: `transaction_time`, `completed_at`, `created_at`, `deleted_at`
- Indexes: `idx_transactions_user_id` on `user_id`
- Unique constraints: partial unique index `uniq_execution_key` on `(user_id, execution_key)` WHERE `execution_key` IS NOT NULL

---

## Catalog / Reference

### `categories`

- Columns: `id`, `name`, `type` CHECK ('income'|'expense'), `current_svg`, `default_svg`, `color`, `sort_order`, `is_essential`, timestamps

### `subcategories`

- Columns: `id`, `user_id` REFERENCES `users(id)`, `name`, `category_id` REFERENCES `categories(id)`, `is_essential`, timestamps

### `merchants`, `merchant_tags`, `merchant_tag_relations`

- `merchants` holds merchant metadata and links to `categories`/`subcategories`. Note: `country_id` references `categories(id)` in provided schema — likely a typo (should reference `countries(id)`).
- `merchant_tags` stores tags; `merchant_tag_relations` links merchants to tags.

### `countries`

- Columns: `iso2_code` (unique), `iso3_code` (unique), `name`, `currency_id` REFERENCES `currencies(id)`

### `currencies`

- Columns: `name`, `code`, `symbol`, `decimal_places`

### `pocket_types`, `institutions`, `institution_types`

- Small lookup tables for UI/display with ordering and icons.

### `translations`

- Generic translations table for entity fields per `language_code` with UNIQUE(entity_type, entity_id, field, language_code)

---

## Recurring, Interest & Execution

### `recurring_rules`

- Recurring transaction definitions with `frequency` CHECK ('daily'|'weekly'|'monthly'), `interval`, `next_execution_at`, `is_active`.

### `interest_sources`

- Stores periodic interest calculations per pocket with `calculation_method` CHECK ('simple'|'compound').

### `execution_logs`

- Tracks executions (recurring/interest) with `status` CHECK ('success'|'failed') and JSON `metadata`.

---

## Rules & Decisioning

### `rules`, `rule_conditions`, `rule_actions`

- `rules` stores named rules per user.
- `rule_conditions` contains simple `field`, `operator`, `value` triplets.
- `rule_actions` stores action records for matched rules.

### `decision_logs`

- Stores decisions made for transactions with `confidence_score` and links to `rules` and `transactions`.

---

## Profiles, Tags, Budgets, Goals

### `user_profiles`

- Per-user behavioural scores (discipline, impulsiveness, consistency).

### `tags`, `transaction_tags`

- `tags` per-user; `transaction_tags` many-to-many linking transactions to tags (composite PK).

### `budgets`

- Per-user budgets linked to `categories` with `amount`, `period`, `start_date`, `end_date`.

### `goals`

- Savings goals per user with `target_amount`, `current_amount`, `target_date`.

---

## Deposits & Merchant Preferences

### `deposits`

- Time-bounded deposit records with `principal`, `interest_rate`, `start_date`, `end_date`.

### `merchant_preferences`

- Per-user merchant preferences (preferred pocket, usage count, confidence score). Unique constraint on `(user_id, merchant_normalized)`.

---

## Admins

### `admins`

- Local admin users (probably for backend) with `username` UNIQUE, `password_hash`, `role` CHECK ('admin','super_admin'), `is_active`, timestamps.

---

## Row-Level Security (RLS) & Policies

- RLS is enabled for many tables (users, pockets, transactions, subcategories, tags, transaction_tags, budgets, goals, recurring_rules, reminders, events, rules, decision_logs, entities, deposits, merchant_preferences, interest_sources, execution_logs).

- Example policies:
  - `users_all` — `USING (auth.uid() = id)` and `WITH CHECK (auth.uid() = id)`
  - Standard pattern `*_all` for user-owned tables: `USING (auth.uid() = user_id)` and `WITH CHECK (auth.uid() = user_id)`
  - `transaction_tags_all` enforces membership by checking existence of a transaction owned by `auth.uid()`.
  - `subcategories_all` uses `user_id = auth.uid()` specifically.

---

## Notes & Recommendations

- Typo / potential issue: `merchants.country_id` references `categories(id)` but should likely reference `countries(id)`.
- Consider normalizing `currency` in `pockets` to reference `currencies(id)` instead of free-text `currency`.
- Consider adding NOT NULL constraints and sensible defaults where appropriate (e.g., `transactions.type`, `transactions.status`) if the application can guarantee them.
- Audit JSON fields (`metadata`) with a schema or conventions to keep them consistent.

---

If you'd like, I can:

- add a diagram (Mermaid) of main table relationships,
- fix the `merchants.country_id` FK and open a patch,
- or generate a more detailed per-table column list including full SQL definitions.

Generated from repository SQL schema on request.
