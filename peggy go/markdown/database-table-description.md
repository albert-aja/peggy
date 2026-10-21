# 💰 Personal Finance App – Database Schema Documentation

---

## 🧱 Core Concept

This system is designed as a **smart financial management platform** with:

* Multi-pocket accounting
* AI-assisted transaction classification
* Rule-based automation
* Behavioral tracking
* Recurring & passive income handling

---

# 👤 USERS & AUTH

## `users`

Stores core user account data (linked to Supabase Auth).

**Responsibilities:**

* Authentication linkage
* Security settings (PIN, biometric)
* Login tracking

---

## `user_profiles`

Stores behavioral analytics for each user.

**Responsibilities:**

* Financial personality scoring:

  * discipline
  * impulsiveness
  * consistency

Used for future insights & recommendations.

---

## `admins`

Admin panel access.

**Responsibilities:**

* Backend management
* Role-based access (`admin`, `super_admin`)

---

# 💼 FINANCIAL STRUCTURE

## `pockets`

Represents where money is stored.

**Examples:**

* Cash wallet
* Bank account
* E-wallet
* Investment account

**Responsibilities:**

* Balance tracking
* Currency handling
* Separation of funds

---

## `pocket_types`

Defines types of pockets.

**Examples:**

* cash
* bank
* ewallet

Used for UI grouping and filtering.

---

## `institutions`

Represents financial providers.

**Examples:**

* BCA
* OVO
* GoPay

**Responsibilities:**

* Branding (logo)
* Categorization by type

---

## `institution_types`

Defines types of institutions.

---

## `currencies`

Stores supported currencies.

**Examples:**

* IDR, USD

---

## `countries`

Stores country metadata.

**Responsibilities:**

* Currency mapping
* Localization support

---

# 🏷️ CLASSIFICATION SYSTEM

## `categories`

Main classification for transactions.

**Types:**

* income
* expense

**Responsibilities:**

* UI representation (color, icon)
* Sorting & priority
* Essential classification

---

## `subcategories`

User-defined breakdown of categories.

**Responsibilities:**

* More granular classification
* Personalized structure

---

## `merchants`

Represents known merchants/vendors.

**Responsibilities:**

* Auto-classification
* OCR / AI mapping
* Popularity tracking

---

## `merchant_tags`

Tag definitions for merchants.

---

## `merchant_tag_relations`

Many-to-many relationship:

* merchants ↔ tags

---

## `merchant_preferences`

User-specific merchant behavior.

**Responsibilities:**

* Preferred pocket suggestion
* Usage tracking
* Smart defaults

---

## `entities`

Flexible abstraction layer.

**Purpose:**

* Normalize transaction sources
* Alternative to merchants (generic)

---

# 🌍 LOCALIZATION

## `translations`

Generic translation system.

**Supports:**

* categories
* pocket types
* other entities

---

# 🧾 TRANSACTIONS

## `transactions`

Core financial records.

**Types:**

* income
* expense
* transfer

**Responsibilities:**

* Money movement tracking
* AI metadata storage
* Execution tracking (idempotency via `execution_key`)

---

## `transaction_tags`

Many-to-many relationship:

* transactions ↔ tags

---

## `tags`

User-defined labels.

**Examples:**

* "vacation"
* "urgent"
* "business"

---

# 🔁 AUTOMATION SYSTEM

## `recurring_rules`

Defines automatic recurring transactions.

**Examples:**

* Monthly salary
* Weekly groceries

---

## `interest_sources`

Handles passive income generation.

**Supports:**

* Simple interest
* Compound interest

---

## `execution_logs`

Tracks automation execution.

**Responsibilities:**

* Prevent duplication
* Debugging
* Audit trail

---

# 🔔 REMINDERS & EVENTS

## `reminders`

User notifications.

**Examples:**

* Pay bill reminder
* Subscription alerts

---

## `events`

System-detected insights.

**Examples:**

* Spending spike
* Anomaly detection
* Behavioral patterns

---

# 📏 RULE ENGINE

## `rules`

User-defined automation rules.

---

## `rule_conditions`

Conditions for rules.

**Examples:**

* amount > 1,000,000
* category = "food"

---

## `rule_actions`

Actions triggered by rules.

**Examples:**

* Auto-tag
* Auto-categorize

---

## `decision_logs`

Tracks rule decisions.

**Responsibilities:**

* Explainability
* AI transparency

---

# 📊 FINANCIAL PLANNING

## `budgets`

Category-based budgeting.

**Responsibilities:**

* Limit spending
* Period tracking

---

## `goals`

Savings goals.

**Examples:**

* Buy house
* Emergency fund

---

## `deposits`

Fixed deposits / time-based investments.

---

# 🧠 ENUM / SYSTEM TABLES

## `transaction_types`

Defines transaction type list.

---

## `transaction_status`

Defines status:

* pending
* completed
* cancelled

---

## `recurrence_types`

Defines recurrence types.

---

## `recurring_status`

Status of recurring execution.

---

## `notification_types`

Defines notification categories.

---

## `notification_status`

Tracks notification lifecycle.

---

## `enum_groups`

Logical grouping for enums.

---

# 🔐 SECURITY

## Row Level Security (RLS)

Enabled for all user-owned tables.

**Policy Pattern:**

```
auth.uid() = user_id
```

**Purpose:**

* Multi-tenant isolation
* Data privacy
* Secure API access

---

# 🧠 DESIGN HIGHLIGHTS

### ✅ Key Strengths

* Clean separation of concerns
* AI-ready (metadata, confidence scoring)
* Scalable classification system
* Strong automation foundation
* Behavioral analytics ready

---

### ⚠️ Notes / Improvements

* `merchants.country_id` → should reference `countries(id)` (currently referencing categories)
* Consider centralizing enums instead of multiple enum tables
* `entities` vs `merchants` overlap → clarify long-term usage

---

# 🚀 FUTURE EXTENSIONS

* Expense grouping (vacations, projects)
* What-if simulation engine
* AI financial advisor
* Cross-pocket analytics
* Subscription detection

---

# 📌 SUMMARY

This schema is designed to evolve from:

👉 **Simple expense tracker**
➡️ into
👉 **Intelligent financial operating system**

---
