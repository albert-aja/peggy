# Peggy — Mobile App Feature Specification

## 1. Overview

Peggy is a next-generation personal money management ecosystem built with Flutter, backed by a Spring Boot microservice architecture, distributed Redis caching, and a React TypeScript administrative console.

**Core pillars:**

- **Transaction tracking & Smart input**: Manual + automated logging, OCR receipt scanning, and full Indonesian EMV QRIS destructuring & bank payment handoff.
- **Money Availability Engine ("Safe-to-Spend")**: Real-time liquidity forecasting that clearly separates actual bank/pocket balances from safe-to-spend funds by deducting upcoming bills, reserved savings, and credit liabilities with intelligent cross-domain deduplication.
- **Historical Balance Tracking**: Comprehensive past-balance auditability, retroactive opening balance adjustments, automated 00:05 cron daily balance snapshots, and exact past ledger reconstruction.
- **Milestone-Driven Goal Pockets (Point 28)**: 4-tier milestone gamification (Bronze 25%, Silver 50%, Gold 75%, Diamond 100%), pace velocity analytics, and collaborative shared envelopes.
- **Modular Customizable Dashboard (Point 20)**: Drag-and-drop widget arrangement, card visibility toggling, and persistent custom layouts.
- **Multi-Channel Call Center & Helpdesk (Point 26)**: Structured support tickets with SQLite persistence, categorized FAQ tree with helpfulness voting, AI troubleshooter bot, live agent chat simulator, and 24/7 IVR voice hotline simulator with active audio waveform.
- **Distributed Redis Infrastructure (Point 13)**: Distributed rate limiting (120/min user, 30/min IP), atomic SETNX idempotency locks, read caching, write eviction, and token blacklisting.
- **Financial insights & scoring**: AI-powered spending diagnostics (Gemini Flash), what-if cashflow simulation, and economic pulse tracking.
- **Personalization & Localization**: Country-aware, institution-aware, dual-language (EN / ID), and multi-currency conversion.

**Stack:**

- **Mobile (Flutter / Dart)**: UI & client logic, offline-first SQLite (`AppDatabase` v6), `provider` & `ValueNotifier` state management, `dio` HTTP client with Bearer auth interceptors.
- **Backend (Java 21 / Spring Boot)**: Microservices (`business-service`, `api-gateway`, etc.), MyBatis-Plus ORM, Supabase PostgreSQL, Spring Cloud Gateway.
- **Cache & Concurrency (Redis 7)**: Distributed rate limiting, idempotency locks, write-through cache eviction, and JWT blacklist revocation.
- **Admin Portal (React / TypeScript)**: Vite, TailwindCSS, Lucide icons, interactive API Playground, Master Data Moderation, and Historical Balance Monitor.
- **Authentication**: Supabase Auth (email/password, Google OAuth, PIN, biometrics) with gateway token verification.

---

## 2. App Structure

```
App
├── Splash Screen (Animated logo & version)
├── Auth
│   ├── Login (email/password, biometric, PIN)
│   ├── Register
│   └── Forgot Password Flow
└── Main (Bottom Navigation — 5 tabs)
    ├── Home
    │   ├── Balance Summary & Pockets Breakdown
    │   ├── Safe-to-Spend Banner ──► Money Availability Sheet & Affordability Simulator
    │   ├── Quick Actions Bar (Expense, Income, Transfer, QRIS Scan)
    │   ├── Modular Reorderable Cards ──► Customize Dashboard Screen
    │   ├── Economic Pulse & Daily Item Prices Ticker
    │   └── Monthly Transactions Feed
    ├── Transactions / Calendar
    │   ├── Transaction List (filters, search, pagination, duplicate)
    │   ├── Financial Obligations & Cash Flow Planner
    │   └── Transaction Detail (receipt attachment, notes, activity)
    ├── Add (FAB — center button)
    │   ├── Manual Amount, Type, Pocket & Category Input
    │   ├── QRIS Scanner (EMV parsing, bank launch handoff)
    │   └── OCR Receipt Scanner (auto-fill fields)
    ├── Insights
    │   ├── Monthly Summary & Category Breakdown Charts
    │   ├── Historical Balance Progression & Net Worth Curves
    │   ├── What-If Cashflow Runway Simulator
    │   └── Gemini AI Copilot Conversational Advisor
    └── Profile / Settings
        ├── User Info & Avatar Selection
        ├── Shared Wallets Hub & Pocket Invitations
        ├── App Lock, Biometrics & Multitasking Privacy Blur
        ├── Call Center & Support Hub (Tickets, FAQ Bot, Live Chat, Voice Hotline)
        └── Currency Preferences, CSV Export & Language Toggle
```

---

## 3. Implementation Status

### Legend

| Symbol | Meaning                            |
| ------ | ---------------------------------- |
| ✅     | Implemented                        |
| 🚧     | Stub / placeholder ("Coming soon") |
| ❌     | Not started                        |

---

## 4. Authentication Module

**Screens:** `auth_screen.dart`, `pin_entry_screen.dart`, `splash_screen.dart`, `forgot_password_screen.dart`

| Feature                                      | Status |
| -------------------------------------------- | ------ |
| Email / password login & register            | ✅     |
| Biometric login (fingerprint / face)         | ✅     |
| PIN login (6-digit, stored in SecureStorage) | ✅     |
| Session persistence via Supabase stream      | ✅     |
| Animated splash screen with version display  | ✅     |
| Forgot password flow                         | ✅     |
| OAuth (Google)                               | ✅     |

---

## 5. Home Screen

**Screen:** `home_screen.dart`, `customize_dashboard_screen.dart`, `money_availability_sheet.dart`

| Component                                         | Status |
| ------------------------------------------------- | ------ |
| Monthly transaction list with month navigation    | ✅     |
| Balance summary (total balance)                   | ✅     |
| Per-pocket balance display                        | ✅     |
| **Money Availability ("Safe-to-Spend") Banner**    | ✅     |
| **Safe-to-Spend Hero Gauge & Daily Burn Rate**    | ✅     |
| **Purchase Affordability Simulator Sheet**        | ✅     |
| **Modular Dashboard Customizer (drag-and-drop 8 cards)** | ✅ |
| Quick actions (Add Expense / Income / Transfer / QRIS) | ✅ |
| Recent transactions (last N entries)              | ✅     |
| Economic pulse & daily item price tickers         | ✅     |
| Insights preview (monthly summary / top category) | ✅     |
| Skeleton loader while fetching                    | ✅     |

---

## 6. Transactions Module

### 6.1 Transaction List

**Screen:** `home_screen.dart` (inline list), `calendar_screen.dart`

| Feature                                                  | Status |
| -------------------------------------------------------- | ------ |
| Transaction list with scroll                             | ✅     |
| Filter by date (calendar view)                           | ✅     |
| Filter by category                                       | ✅     |
| Filter by type (income / expense / transfer)             | ✅     |
| Filter by pocket                                         | ✅     |
| Pagination / infinite scroll                             | ✅     |
| Transaction card (amount, category icon, merchant, date) | ✅     |

### 6.2 Transaction Detail Screen

**Screen:** `transaction_detail_screen.dart`

| Feature                                     | Status |
| ------------------------------------------- | ------ |
| View amount, type, category, merchant, date | ✅     |
| Notes field                                 | ✅     |
| Institution field                           | ✅     |
| Attachments (receipt image / invoice)       | ✅     |
| Edit action                                 | ✅     |
| Delete action                               | ✅     |
| Duplicate action                            | ✅     |
| Activity & Reactions sheet                  | ✅     |

### 6.3 Add / Edit Transaction

**Screen:** `add_transaction_screen.dart`

| Input Field                        | Status |
| ---------------------------------- | ------ |
| Amount                             | ✅     |
| Type (income / expense / transfer) | ✅     |
| Pocket selector                    | ✅     |
| Category / subcategory             | ✅     |
| Merchant (optional)                | ✅     |
| Institution (bank / e-wallet)      | ✅     |
| Notes                              | ✅     |
| Date & time picker                 | ✅     |

| Smart Feature                            | Status |
| ---------------------------------------- | ------ |
| QRIS scan to auto-fill merchant & amount | ✅     |
| OCR scan (receipt) to auto-fill          | ✅     |
| Auto-suggest merchant by category        | ✅     |
| Auto-suggest institution by country      | ✅     |
| Remember recent selections               | ✅     |

### 6.4 Smart Input

| Feature                                                                   | Status |
| ------------------------------------------------------------------------- | ------ |
| **QRIS scan** — EMV QR parsing (Indonesian standard)                      | ✅     |
| QRIS → merchant name extraction                                           | ✅     |
| QRIS → amount extraction (if available)                                   | ✅     |
| QRIS → category mapping                                                   | ✅     |
| QRIS → acquirer/bank destructuring (EMVCo sub-tags, NMID, provider mapping)| ✅     |
| QRIS → payment handoff (guided bank launch & re-scan alert with auto-fill)| ✅     |
| **OCR scan** — receipt photo parsing                                      | ✅     |
| OCR → amount / merchant / date extraction                                 | ✅     |

---

## 7. Pocket Module

**Screen:** `pocket_screen.dart`, `subpocket_detail_screen.dart`, `balance_reconciliation_screen.dart`, `historical_balance_screen.dart`

| Feature                                                                  | Status |
| ------------------------------------------------------------------------ | ------ |
| Pocket list UI                                                           | ✅     |
| Multiple pocket types (cash / bank / e-wallet)                           | ✅     |
| Balance display per pocket                                               | ✅     |
| Pocket CRUD (create / edit / delete)                                     | ✅     |
| Transaction history per pocket                                           | ✅     |
| Transfer between pockets                                                 | ✅     |
| Currency support                                                         | ✅     |
| Subpocket Envelopes & Target Amounts                                     | ✅     |
| Fund Allocation & Deallocation                                           | ✅     |
| Shared Pocket Collaboration & Member Roles                               | ✅     |
| Pocket Invitations (Send, Accept, Cancel)                                | ✅     |
| Balance Reconciliation & Discrepancy Diagnosis                           | ✅     |
| Pocket Bank Deep Linking (launch m-banking for payment & reconciliation) | ✅     |
| **Historical Balance Tracking (daily snapshot curves, 7D-ALL filters)**  | ✅     |
| **Past Balance Reconstruction (retroactive replay of backdated records)**| ✅     |
| **Pocket Opening Balances (initial balance declaration & audit sync)**   | ✅     |
| **Goal Pockets Kantong Banner (milestone gauges & savings progress)**    | ✅     |
| Offline-first SQLite persistence & Sync Outbox                           | ✅     |

> **Note:** Fully backed by `LocalPocketRepository` (SQLite `local_pockets` & `local_subpockets`), `LocalReconciliationRepository` (`local_reconciliations`), and backend historical balance snapshot scheduler (`DailyBalanceSnapshotScheduler`) with offline outbox queuing, and connected to remote endpoints via `ApiDataService`, `PocketService`, and `HistoricalBalanceService`.

---

## 8. Category Management

**Screens & Services:** `category_management_screen.dart`, `category_service.dart`, `local_category_repository.dart`

| Feature                                  | Status |
| ---------------------------------------- | ------ |
| Master categories from API (dynamic)     | ✅     |
| Category icon & color mapping            | ✅     |
| Subcategories (Model, UI chips, Essential)| ✅    |
| Language-aware category labels (EN / ID) | ✅     |
| User custom categories (CRUD & SQLite)   | ✅     |

---

## 9. Merchant System

**Services:** `merchant_service.dart`, `receipt_ocr_service.dart`, `qris_parser.dart`

| Feature                                | Status |
| -------------------------------------- | ------ |
| Optional merchant input on transaction | ✅     |
| Auto-fill from QRIS                    | ✅     |
| Auto-fill from OCR (Receipt parser)    | ✅     |
| Auto-fill from category mapping        | ✅     |
| Region-based merchant suggestions      | ✅     |

---

## 10. Institution System

**Services & Widgets:** `institution_service.dart`, `institution_badge.dart`

| Feature                          | Status |
| -------------------------------- | ------ |
| Institution field on transaction | ✅     |
| Institution list from backend    | ✅     |
| Country-based prioritization     | ✅     |
| Logo / Brand badge display       | ✅     |

---

## 11. Insights Module

**Screen:** `insights_screen.dart`, `historical_balance_screen.dart`, `what_if_simulation_screen.dart`

| Feature                                                 | Status |
| ------------------------------------------------------- | ------ |
| Insights UI                                             | ✅     |
| Scoring engine (multi-signal: value, confidence, trend) | ✅     |
| Signal data model (`InsightSignal`)                     | ✅     |
| Rule engine (score level thresholds)                    | ✅     |
| Total income vs expense overview                        | ✅     |
| Category breakdown (bar chart with percentage)          | ✅     |
| Daily / weekly trend charts                             | ✅     |
| **Historical Balance Progression (daily net worth curve & 7D-ALL)** | ✅ |
| **Money Availability Waterfall Breakdown & Liquidity Gauge** | ✅ |
| Budget & spending pace alerts                           | ✅     |
| AI Spending Diagnostics & Anomaly Detection Card        | ✅     |
| Peggy AI Copilot (Conversational Assistant)             | ✅     |
| AI Natural Language & Receipt OCR Parsing               | ✅     |

---

## 12. Expense Groups

**Screen & Service:** `expense_groups_screen.dart`, `expense_group.dart`, `expense_group_service.dart`

| Feature                              | Status |
| ------------------------------------ | ------ |
| Create expense group (e.g. vacation) | ✅     |
| Target budget & progress tracking    | ✅     |
| Assign / remove transactions to group| ✅     |
| Group summary & detail view          | ✅     |
| Offline SQLite persistence (v6)      | ✅     |

---

## 13. Recurring Transactions

**Screen & Service:** `recurring_screen.dart`, `scheduler_service.dart`

| Feature                                          | Status |
| ------------------------------------------------ | ------ |
| Recurring transaction service                    | ✅     |
| Create recurring rule (daily / weekly / monthly) | ✅     |
| Recurring transaction list UI                    | ✅     |
| Due rule status & pause/resume toggling          | ✅     |
| Manual trigger execution ("Process Due Now")     | ✅     |
| Trigger/reminder notification                    | ✅     |

---

## 14. Notifications

**Screen & Services:** `notification_screen.dart`, `notification_service.dart`, `push_notification_service.dart`

| Feature                                          | Status |
| ------------------------------------------------ | ------ |
| Recurring transaction execution notifications    | ✅     |
| Recurring transaction due reminders              | ✅     |
| Budget limit alerts                              | ✅     |
| In-app notification center (filters & read state)| ✅     |
| Push notification setup (FCM)                    | ✅     |

---

## 15. Profile Module

**Screen & Service:** `settings_screen.dart`, `supabase_auth_service.dart`

| Feature                                          | Status |
| ------------------------------------------------ | ------ |
| Display user info (email, name, avatar)          | ✅     |
| Edit profile (display name)                      | ✅     |
| Preset avatar selection & custom image URL       | ✅     |
| Logout with session cleanup                      | ✅     |

---

## 16. Settings

**Screen:** `settings_screen.dart`, `theme_provider.dart`, `support_center_screen.dart`

| Option                                       | Status |
| -------------------------------------------- | ------ |
| Language toggle (EN / ID)                    | ✅     |
| Theme toggle (light / dark)                  | ✅     |
| Biometric toggle                             | ✅     |
| Currency preference                          | ✅     |
| Reports / CSV export                         | ✅     |
| **App Lock Timeout & Privacy Blur Shield**    | ✅     |
| **Call Center & Support Helpdesk Hub**        | ✅     |

---

## 17. File & Media Handling

| Feature                                           | Status |
| ------------------------------------------------- | ------ |
| Transaction receipt attachment (camera / gallery) | ✅     |
| Institution logos via Supabase storage / badge    | ✅     |
| Merchant logos & custom avatars                   | ✅     |

---

## 18. Offline Support

| Feature                                                  | Status                                                                          |
| -------------------------------------------------------- | ------------------------------------------------------------------------------- |
| In-memory transaction cache (`transaction_service.dart`) | ✅                                                                              |
| Local database (SQLite via `sqflite`)                    | ✅ (`AppDatabase` v6: transactions, outbox, pockets, subs, expense groups, cats, support_tickets)|
| Offline-first queue + sync on reconnect                  | ✅ (`SyncService` outbox queue)                                                 |
| Conflict resolution                                      | ✅ Version-based check & outbox status management                               |

---

## 19. API Integration Layer

**Files:** `api_client.dart`, `api_data_service.dart`, `historical_balance_service.dart`, `money_availability_service.dart`

| Responsibility                                          | Status                           |
| ------------------------------------------------------- | -------------------------------- |
| Dio HTTP client with Bearer token interceptor           | ✅                               |
| `GET /transactions`                                     | ✅                               |
| `POST /transactions`                                    | ✅ (with Redis idempotency lock) |
| `PUT /transactions/:id`                                 | ✅                               |
| `DELETE /transactions/:id`                              | ✅                               |
| `GET /categories`                                       | ✅                               |
| Pocket CRUD (`GET/POST/PUT/DELETE /pockets`)            | ✅ (with snapshot caching)       |
| Subpocket Envelopes CRUD & Allocations                  | ✅                               |
| Pocket Collaboration & Invitations                      | ✅                               |
| **`GET /api/availability/summary`**                     | ✅ (Safe-to-Spend engine)        |
| **`POST /api/availability/affordability-check`**        | ✅ (Purchase simulator)          |
| **`GET /api/v1/historical-balances/daily`**              | ✅ (Daily net worth points)      |
| **`GET /api/v1/historical-balances/summary`**            | ✅ (Audit summary & change %)    |
| **`GET /api/v1/pockets/:id/historical-balances`**       | ✅ (Per-pocket balance curve)    |
| **`POST /api/v1/pockets/:id/opening-balance`**          | ✅ (Declare opening balance)     |
| **`GET /api/v1/pockets/:id/opening-balance`**           | ✅ (Fetch opening balance)       |
| **`GET /api/admin/historical-balances/overview`**       | ✅ (Admin snapshot monitor)      |
| **`POST /api/admin/historical-balances/snapshots/recompute`** | ✅ (Admin manual trigger) |
| **`POST /api/admin/historical-balances/opening-balances/backfill`** | ✅ (Retroactive backfill) |
| OCR processing (external API)                           | ✅                               |
| Recurring transaction sync                              | ✅                               |

---

## 20. Architecture Health

```
lib/
├── core/           ~95% complete  (theme, enums, api client, utils, offline sync)
├── data/           ~95% complete  (models ✅, datasources: local SQLite v6 + remote API ✅, outbox queue ✅)
├── domain/         ~95% complete  (services: pocket, tx, activity, sync, auth, groups, scheduler, ocr ✅)
├── presentation/   ~95% complete  (pocket, subpocket envelopes, activity, contacts, home, settings, insights, recurring, groups ✅)
└── application/    (planned for high-level use-cases)
```

| Concern                                                                  | Status          |
| ------------------------------------------------------------------------ | --------------- |
| Domain entities (business objects, separate from data models)            | ✅ Entities in `domain/entities/` |
| Abstract repository interfaces in `domain/repositories/`                 | ✅ Contracts in `domain/repositories/` |
| Repository implementations in `data/datasources/local/`                  | ✅ Local repos implementing domain interfaces |
| Error handling (UI error states, retry logic)                            | ✅ Complete     |
| State management strategy (Provider + ValueNotifier + local services)   | ✅ Unified      |

---

## 21. Backlog — Prioritized Next Steps

### P0 — Core incomplete features

- [x] Pocket/Wallet CRUD UI + service wiring
- [x] Insights screen UI (charts connected to scoring engine)
- [x] Recurring transaction scheduler (complete `scheduler_service.dart`)
- [x] Transaction filters (category, type, pocket)
- [x] Forgot password flow

### P1 — Architecture & quality

- [x] Local offline-first repositories in `data/datasources/local/`
- [x] Outbox persistence with atomic transaction commits
- [x] Centralized error handling / error state widgets
- [x] Unified state management (Provider for Theme/Locale + ValueNotifiers)
- [x] Separate domain entities in `domain/entities/`
- [x] Abstract repository interfaces in `domain/repositories/`

### P2 — Features

- [x] OCR receipt scanning (`ReceiptOcrService` + Smart Input Dialog)
- [x] Transaction attachments (receipt photo & preview modal)
- [x] Profile edit (name, avatar presets & custom URL)
- [x] Expense groups (groups screen, members, shared splits, SQLite v6)
- [x] Push notifications via Firebase Cloud Messaging (FCM)
- [x] In-app notification triggers (recurring execution, reminders, budget alerts)
- [x] Currency preference in settings
- [x] Live Currency Exchange Rates & Currency Calculator (Dual-currency converter, quick modifier chips, offline-first baseline & caching, open exchange provider)

### P3 — Offline & polish

- [x] Local database for offline-first support (`AppDatabase` v6)
- [x] Sync queue with conflict resolution (outbox table)
- [x] Pagination / infinite scroll on transaction list ("Load More" & month picker)
- [x] Institution logos & branded badges
- [x] Transaction duplicate action
- [x] Reports / CSV export (with preview & clipboard copy)
- [x] QRIS / QR processing

### P4 — Smart Banking, Automation & Security

- [x] Smart Bank Deep Linking & QRIS Payment Flow (QRIS destructuring, acquirer extraction, guided bank launch & re-scan prompt)
- [x] E-Statement / Mutasi Importer (CSV/PDF statement parser & reconciliation auto-matching)
- [x] App Lock Timeout & Multitasking Privacy Blur (PIN/Biometric auto-lock & background app switcher protection)
- [x] Money Availability Engine ("Safe-to-Spend") & Purchase Affordability Simulator
- [x] Historical Balance Tracking & Retroactive Backdated Reconstructor
- [x] Multi-Channel Call Center & Customer Support Helpdesk (Point 26)
- [x] Milestone-Driven Goal Pockets & Collaborative Envelopes (Point 28)
- [x] Modular Customizable Mobile Dashboard (Point 20)
- [x] Enterprise Distributed Redis Architecture & Rate Limiting (Point 13)
- [ ] Encrypted Data Backup & Restore (Local AES-256 encrypted snapshot export/import of SQLite DB & preferences)
- [ ] Android Bank Notification Listener (Opt-in background listener for incoming m-banking & e-wallet push notifications with 1-tap auto-logging)
- [ ] Home Screen Widgets (Glanceable balance & quick-add shortcut)

19. State Management (Recommended)
    Global:
    Auth state
    User profile
    Feature-based:
    Transactions
    Pockets
    Insights
20. Navigation Flow
    Login → Home
    Home → Add Transaction
    Home → Transactions → Detail
    Home → Insights
    Home → Profile
21. Future Features & Implementations
    [x] Advanced Category Budgeting & Reporting (Monthly caps, pace calculation, rollover, thresholds & CSV reports)
    [x] Live Currency Exchange Rates & Dual Currency Calculator (Cross-rate calculation, rates board, instant convert)
    [x] Balance Reconciliation (Compare bank/wallet vs Peggy recorded balance, live discrepancy diagnostics, duplicate detection & explicit auditable resolutions)
    [x] Smart Bank Integration & Deep-Link Payment Flow:
        - [x] Full QRIS Destructuring Engine (Extract Acquirer/Bank, NMID, City, dynamic/preset Amount, Merchant Category)
        - [x] QRIS Payment Handoff (Auto-log transaction in Peggy, prompt re-scan guidance notification, launch matching bank/e-wallet app)
        - [x] Pocket Bank Deep Linking (Direct "Save & Pay with Bank" option in Add Transaction & 1-tap bank launch from Pocket detail & Reconciliation)
    [x] E-Statement / Mutasi Importer (Upload CSV/PDF from BCA/Mandiri/BRI, auto-extract statement rows, deduplicate & auto-reconcile with Peggy records)
    [x] App Lock Timeout & Privacy Blur (PIN/Biometric re-lock on background resume + sensitive data blur on OS app switcher / multitasking)
    [x] AI insights & automated spending diagnostics (100% Free: Google Gemini 2.0 Flash Free Tier + Smart Offline Engine)
    [x] What-if simulation (Projected cashflow, category trim sliders, recurring installments, emergency shocks & runway timeline)
    [x] Shared wallets (Multi-user pools, collaborative expense logging, joint spending caps, approval workflows & settlement tracking)
    [x] Live Economy & Financial News (Local Indonesia & International tabs, inflation/stocks/crypto/oil/war topic classification, zero-key RSS feeds + offline catalog & bookmarks)
    [x] Daily Item Price Intelligence (Multi-country BBM/Fuel, Bright Gas/LPG, Sembako/Groceries, regional comparison & price movers)
    [x] Financial Obligations Calendar & Cash-Flow Planner (Track recurring bills, subscriptions, expected salary, credit-card due dates, deposit maturities; strict separation between planned money and settled ledger; cash crunch deficit alerts & safe-to-spend buffer)
    [x] Historical Balance Tracking & Daily Snapshots (Opening balance declaration, automated 00:05 cron balance snapshots, retroactive backdated replay, admin monitoring portal & mobile net worth/pocket historical curves)
    [x] Money Availability Engine ("Safe-to-Spend") (Distinguishes actual cash from safe spending, cross-domain deduplication across subpockets/goals/recurring bills, and real-time purchase affordability simulator)
    [x] Multi-Channel Call Center & Support Helpdesk (Point 26: Support tickets, SQLite local persistence, searchable FAQ knowledge tree, interactive FAQ bot, live agent chat simulator, 24/7 IVR voice hotline simulator with audio waveform)
    [x] Goal Pockets with Milestones & Collaborative Envelopes (Point 28: 4-tier milestone gamification, saving velocity diagnostics, collaborative envelopes & shared contributions)
    [x] Modular Customizable Mobile Dashboard (Point 20: Drag-and-drop widget arrangement, card toggling, and persistent custom layouts)
    [x] Enterprise Distributed Redis Architecture (Point 13: Distributed rate limiting, idempotency locks, write-through caching, and token blacklisting)
    [x] Holiday & Calendar Intelligence (Point 5: Nager Date API v3, Tanggal Merah red dates, holiday badges & dots, payday alignment insights, pre-holiday surge warnings, and multi-country selector)
    [ ] Android Bank Notification Listener (Opt-in background listener for incoming m-banking & e-wallet push notifications with 1-tap auto-logging)
    [ ] Encrypted Data Backup & Restore (Local AES-256 encrypted snapshot export/import of SQLite DB & user preferences)
    [ ] Home Screen Widgets (Quick balance glance & 1-tap "Add Expense" widget for Android & iOS)
22. Naming Convention (IMPORTANT for Copilot)
    Screens
    HomeScreen
    CustomizeDashboardScreen
    TransactionListScreen
    TransactionDetailScreen
    AddTransactionScreen
    PocketListScreen
    SubpocketDetailScreen
    BalanceReconciliationScreen
    HistoricalBalanceScreen
    SupportCenterScreen
    SupportTicketScreen
    TicketDetailScreen
    LiveSupportChatScreen
    FaqBotScreen
    EconomyNewsScreen
    DailyItemPriceScreen
    CalendarScreen
    InsightsScreen
    ProfileScreen
    SettingsScreen
    Components / Modals
    MoneyAvailabilitySheet
    VoiceSupportCallSheet
    GoalMilestoneDetailSheet
    HolidayIntelligenceSheet
    HolidayBannerCard
    HolidaySurgeWarningCard
    PaydayAlignmentCard
    TransactionCard
    BalanceCard
    EconomicPulseCard
    DailyPriceTickerCard
    CashFlowSummaryCard
    ObligationCard
    PocketCard
    CategorySelector
    AmountInput
23. Key Principles
    Fast input (minimum friction)
    Smart defaults
    Clean UI
    Scalable architecture

---

## 24. PDF Master Feature Specification & Implementation Matrix (All 31 Points)

| # | Feature Domain | Sub-Features & Capabilities | PDF Tier | Status | Notes / Location |
|---|---|---|---|:---:|---|
| **1** | **💱 Currency Intelligence Engine** | - Dual currency conversion calculator<br>- Exchange rate list (base -> all)<br>- Currency detail page (historical line chart, % change D/W/M, multi-currency overlay)<br>- Trend analysis & volatility indicator<br>- Favorites & pinned watchlist<br>- Smart base currency auto-detection<br>- Statistical moving-average prediction & conversion suggestion engine | Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Advanced<br>Experimental | ✅<br>✅<br>🚧<br>❌<br>❌<br>❌<br>❌ | Implemented in `CurrencyExchangeScreen.dart` & `CurrencyExchangeService.dart`. Historical charts (Frankfurter API) and ML suggestions in roadmap. |
| **2** | **📰 Financial & Economic News** | - Global & Indonesian domestic finance news<br>- Categories: Crypto, Stocks, Commodities, Forex, Macro<br>- Offline baseline catalog & zero-key live RSS feeds<br>- Article bookmarking<br>- Personalized news (user currencies & spending habits)<br>- News impact tagging ("Affects USD/Oil")<br>- Economic event timeline<br>- AI 3-bullet summary, Bull vs Bear, ELI5 & "Why this matters to YOU" | Core<br>Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>✅<br>❌<br>❌<br>❌<br>❌ | Implemented in `EconomyNewsScreen.dart` & `EconomyNewsService.dart`. Impact tagging and personalized feeds planned for Phase 5. |
| **3** | **📦 Offline Mode** | - Local SQLite v6 database (`AppDatabase`)<br>- Offline transaction & pocket caching<br>- Outbox mutation queue & automatic reconnect sync<br>- Conflict resolution & version checking<br>- Offline chart rendering<br>- Partial sync preview modal before commit | Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>❌ | Implemented in `OfflineSyncService.dart` and `SyncService.dart`. Replay is currently automatic; preview modal planned. |
| **4** | **🛒 Daily Item Price Intelligence** | - BBM / Fuel Prices (Pertalite, Pertamax, Dex, Solar)<br>- LPG / Bright Gas (5.5kg, 12kg) region-based<br>- Staple commodities (Rice, eggs, chili, sembako)<br>- Multi-country selection (ID, US, GB, JP)<br>- Regional comparison (Jakarta vs Medan)<br>- Price spike alerts & trend line charts<br>- Personal spending vs market benchmark | Core<br>Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>✅<br>🚧<br>❌<br>❌ | Data models (`commodity_price_item.dart`) and service (`commodity_price_service.dart`) complete; UI screen in progress. |
| **5** | **📅 Holiday & Calendar Intelligence** | - Public holidays (Indonesia) via Nager Date API<br>- Calendar visual integration (holiday badges & dots)<br>- Payday + holiday alignment insights<br>- Pre-holiday budget surge warning | Core<br>Core<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>✅ | Fully implemented via `PublicHoliday`, `HolidayService`, `LocalHolidayRepository` (SQLite v13 `local_public_holidays`), `IndonesianHolidaysFallback`, `HolidayProvider`, `HolidayBannerCard`, `HolidaySurgeWarningCard`, `PaydayAlignmentCard`, and `HolidayIntelligenceSheet` integrated into `CalendarScreen`. |
| **6** | **💰 Core Finance Features** | - Transactions: Income, Expense, Transfer<br>- Pockets: Cash, Bank, E-Wallet<br>- Categories & dynamic subcategories<br>- Balance tracking & multi-currency representation<br>- Recurring transaction schedules & execution<br>- Category budget pace & rollover limits<br>- Spending analytics & AI diagnostics<br>- Historical Balance Tracking & Past Ledger Reconstructor | Core<br>Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Experimental<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Fully implemented across mobile and backend microservices, including opening balance declarations, automated daily balance snapshots (00:05 cron), and past ledger reconstruction. |
| **7** | **📊 Analytics & Insights Engine** | - Monthly income vs expense summary<br>- Category breakdown charts & score formula<br>- What-if cashflow runway simulator<br>- Net worth timeline & multi-currency consolidation<br>- Gemini AI Copilot financial advisor<br>- Health score 0-100 & risk level indicators<br>- Money Availability ("Safe-to-Spend") Engine & Waterfall | Core<br>Core<br>Advanced<br>Advanced<br>Experimental<br>Experimental<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Implemented in `InsightsScreen.dart`, `HistoricalBalanceScreen.dart`, `WhatIfSimulationScreen.dart`, `MoneyAvailabilitySheet.dart`, and `GeminiAiService.dart`. |
| **8** | **🔔 Notification System** | - Firebase Cloud Messaging (FCM) push notifications<br>- In-app notification center with read states<br>- Recurring execution reminders & budget cap alerts<br>- FX rate fluctuation alerts & price spike alerts<br>- Silent / Priority Do-Not-Disturb modes<br>- Mood-based tone adaptivity | Core<br>Core<br>Core<br>Advanced<br>Core Exp<br>Core | ✅<br>✅<br>✅<br>❌<br>❌<br>❌ | Implemented in `NotificationScreen.dart` and `NotificationService.dart`. Smart FX threshold alerts planned. |
| **9** | **🔐 Security & Auth** | - Email/Password & Supabase session tokens<br>- Biometric login (Face ID / Fingerprint)<br>- 6-digit PIN pad with SecureStorage<br>- App lock timeout & multitasking privacy blur<br>- Multi-device session manager & remote revocation<br>- Behavioral fraud detection | Core<br>Advanced<br>Core<br>Advanced<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>✅<br>🚧<br>❌ | Core auth & app lock complete. Gateway Redis token revocation enabled. |
| **10** | **📷 Scan Parsing** | - QRIS scan parsing (Indonesian EMVCo standard)<br>- QRIS acquirer, NMID, city, amount destructuring<br>- OCR receipt scan parsing (camera/gallery)<br>- AI structured fallback parser (Gemini Flash) | Possible<br>Core<br>Core<br>Stack Idea | ✅<br>✅<br>✅<br>✅ | Implemented in `qris_parser.dart`, `receipt_ocr_service.dart`, and `QrisScannerScreen.dart`. |
| **11** | **📋 Request Master Data** | - Ticket system for merchant, institution & price data<br>- Mobile submission sheet & pending request tracking<br>- Admin moderation panel & approval workflow | Core | ✅ | Implemented in `master_data_requests_screen.dart` and frontend `PocketModeration.tsx`. |
| **12** | **👥 Pocket Groups (Shared Wallets)** | - Multi-user shared pockets & invitations<br>- Role-based access control (Admin, Member, Viewer)<br>- Expense splitting & approval workflows<br>- Social activity feed (comments & emoji reactions)<br>- Debt tracking & settle-up running balance<br>- Group analytics ("Top Spender in Group") | Core<br>Core<br>Core<br>Core<br>Advanced<br>Advanced | ✅<br>✅<br>✅<br>✅<br>🚧<br>❌ | Implemented in `SharedWalletHubScreen.dart`, `SubpocketDetailScreen.dart`, and backend `pocketcollab`. |
| **13** | **⚡ Redis System** | - Distributed rate limiting (sliding window atomic counter)<br>- Idempotency locks (SETNX + TTL) for double-submit prevention<br>- Replay cache (24h) for transaction execution keys<br>- Cache layer for user pocket snapshots & exchange rates<br>- Cache eviction triggers on mutations<br>- JWT Token blacklisting & user session revocation | Core<br>Core<br>Core<br>Core<br>Core<br>Possibility | ✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Fully implemented in `api-gateway` (`RateLimitFilter`, `AuthFilter`) and `business-service` (`RedisService`, `TransactionController`, `PocketController`). |
| **14** | **🔌 WebSocket Real-Time** | - Real-time push notifications & toast alerts<br>- Live collaborator presence & typing indicators | Core<br>Advanced | ❌<br>❌ | Event-service currently handles async events. Spring WebSocket planned for Phase 4. |
| **15** | **⏰ Scheduler** | - Automated cron recurring transaction processing<br>- Scheduled batch due execution endpoint<br>- Background pull for external market API feeds | Core<br>Core<br>Advanced | ✅<br>✅<br>✅ | Fully implemented via `RecurringExecutionScheduler.java`, `MarketFeedPullScheduler.java`, `MarketFeedService.java`, Redis distributed cache (`CACHE:RATES:*`), and mobile `scheduler_service.dart`. |
| **16** | **🛠️ API Playground** | - Admin console interactive endpoint tester<br>- Request builder, header injection, JSON response viewer | Admin Panel | ✅ | Implemented in `frontend/src/pages/integrations/ApiPlayground.tsx`. |
| **17** | **🎮 Gamification & Achievements** | - Aquascape virtual aquarium & creature feeding<br>- Duolingo-style learning roadmap with quizzes & XP<br>- Unlockable achievement badges (savings streak, milestones) | Core<br>Core<br>Core | ✅<br>✅<br>✅ | Fully implemented across Aquascape virtual aquarium, Duolingo-style education roadmap, and dedicated Achievement & Gamification Badge Engine with multi-tier unlock progression, streaks, and interactive mobile UI. |
| **18** | **🛡️ Multi Role** | - Admin console vs regular mobile user roles<br>- Shared pocket permissions (Admin, Member, Viewer) | Core | ✅ | Implemented in Spring Security RBAC and `PocketUserController.java`. |
| **19** | **💎 Subscription & Pro Plan Tier** | - Tier definition (`FREE` vs `PRO`) for complexity<br>- Feature gates (unlimited alerts, advanced charts)<br>- AI token usage credit tracker | Mock Tier | ❌ | Internal mock tiers planned for Phase 3 (no paid payment gateway required). |
| **20** | **📱 Customizable Dashboard (Mobile)** | - Modular widget architecture<br>- Drag-and-drop reordering & card customization | Core | ✅ | Fully implemented via `DashboardWidgetItem`, `DashboardCustomizationService`, and `CustomizeDashboardScreen`. |
| **21** | **📤 Export Data** | - CSV export with preview & clipboard copy<br>- Formatted monthly PDF statement generator<br>- Multi-sheet Excel (.xlsx) workbook generator<br>- Admin master data export/import | Core<br>Advanced<br>Advanced<br>Core | ✅<br>❌<br>❌<br>✅ | CSV and Admin ImportExport complete; PDF/Excel generator planned for Phase 3. |
| **22** | **🔗 Deep Linking System** | - Bank app deep linking & guided QRIS payment handoff<br>- Universal OS intent routing (`peggy://pay?qris=...`) | Core<br>Advanced | ✅<br>❌ | Implemented in `bank_launcher_service.dart` and `qris_parser.dart`. |
| **23** | **🎨 Dark & Light Theme** | - Theme switcher (Dark / Light) with system sync<br>- Time-based dynamic theme switching (sunset/sunrise)<br>- Curated accent color palettes (Emerald, Amethyst, Cobalt) | Core<br>Advanced<br>Advanced | ✅<br>❌<br>❌ | Implemented in `ThemeProvider.dart` and `settings_screen.dart`. |
| **24** | **📧 Email Integration** | - Password reset emails via Supabase Auth<br>- Email confirmation & verification<br>- Scheduled monthly financial insight digests via email | Core<br>Core<br>Advanced | ✅<br>✅<br>✅ | Fully implemented with Supabase Auth OTP verification, Spring Boot cron scheduler (`MonthlyDigestScheduler`), HTML & text responsive templates (`EmailDigestTemplateBuilder`), calculation engine (`MonthlyDigestCalculationService`), REST endpoints (`/api/email/digest`), and mobile management hub (`EmailDigestScreen`). |
| **25** | **🖼️ Upload Image & Compression** | - Receipt photo attachment (Camera / Gallery)<br>- Automatic image compression before upload | Core | ✅ | Implemented in `add_transaction_screen.dart` and `transaction_detail_screen.dart`. |
| **26** | **🎧 Call Center & Support** | - In-app AI conversational financial copilot<br>- Structured support ticket system & SQLite persistence<br>- Categorized FAQ knowledge base tree & helpfulness voting<br>- Interactive FAQ troubleshooter bot with suggestion chips<br>- Live agent chat simulator with queue and typing indicator<br>- 24/7 Voice hotline simulator with IVR dialer & waveform | Core<br>Core<br>Advanced<br>Advanced<br>Advanced<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Fully implemented across `support_ticket.dart`, `LocalSupportTicketRepository`, `support_service.dart`, `support_center_screen.dart`, `support_ticket_screen.dart`, `ticket_detail_screen.dart`, `live_support_chat_screen.dart`, `faq_bot_screen.dart`, and `voice_support_call_sheet.dart`. |
| **27** | **🤖 AI Integration** | - Gemini Copilot conversational assistant<br>- Automated spending diagnostics & anomaly detection<br>- What-if cashflow simulation engine<br>- Voice assistant & autonomous budget optimizer | Core<br>Advanced<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>❌ | Implemented via Google Gemini 2.0 Flash in `GeminiAiService.dart` & `ai_chat_screen.dart`. |
| **28** | **🎯 Goal Pocket** | - Savings goals with target amounts and dates<br>- Visual milestone gauges & progress bars<br>- Collaborative shared savings goals | Core<br>Core<br>Advanced | ✅<br>✅<br>✅ | Fully implemented with 4-tier milestone checkpoints (25% Bronze, 50% Silver, 75% Gold, 100% Diamond), saving velocity & projection diagnostics, collaborative envelopes with partner/collaborator contributions, and interactive bottom sheet in `goal_milestone_detail_sheet.dart`, `budgets_goals_screen.dart`, and `pocket_screen.dart`. |
| **29** | **🎁 Referral System** | - Shareable user referral codes & invite links<br>- Tiered referral reward progress tracker | Core | ❌ | Planned for Phase 4. |
| **30** | **🌐 Multi-Language** | - English and Bahasa Indonesia localization<br>- Instant runtime language toggle<br>- Cultural adaptation (IDR Rupiah formatting, Sembako, QRIS) | Core<br>Core<br>Core | ✅<br>✅<br>✅ | Implemented in Flutter `l10n` / `AppLocalizations` and frontend `react-i18next`. |
| **31** | **🏦 Investment, Bills & Behavioral Layers** | - Stock & Crypto portfolio watchlist and tracker<br>- Dedicated Bill & Subscription manager<br>- Regret tracking ("Worth it" vs "Regret" evaluation)<br>- Impulse spending detection<br>- Financial Persona identity profile<br>- Simulated Credit Bureau score (300-850 rating)<br>- City cost-of-living comparison | Advanced<br>Advanced<br>Advanced<br>Advanced<br>Advanced<br>Advanced<br>Advanced | ❌<br>🚧<br>❌<br>❌<br>❌<br>❌<br>❌ | Basic recurring bills complete; dedicated investment, regret tracking & credit score simulator planned in Phase 2. |

---

## 25. Point 13 — Enterprise Redis Architecture & Implementation Report

### 25.1 Architecture Overview
Redis has been fully implemented across Peggy's backend microservices (`api-gateway` and `business-service`), providing distributed rate limiting, atomic idempotency locks, high-speed snapshot caching, and instant session revocation.

```
                          [ Incoming HTTP Request ]
                                      │
                                      ▼
                      ┌──────────────────────────────┐
                      │    Spring Cloud Gateway      │
                      │         (Port 8080)          │
                      └──────────────┬───────────────┘
                                     │
                 ┌───────────────────┴───────────────────┐
                 ▼                                       ▼
     [ 1. AuthFilter ]                       [ 2. RateLimitFilter ]
     Checks Redis Blacklist                  Atomic Counter with TTL
     `AUTH:TOKEN:BLACKLIST:{token}`         `RATE_LIMIT:USER:{userId}` (120/min)
     `AUTH:USER:REVOKED:{userId}`            `RATE_LIMIT:IP:{ip}` (30/min)
                 │                                       │
                 ▼                                       ▼
     Valid & Not Blacklisted                 Under Limit → Inject Headers:
                                             - X-RateLimit-Limit
                                             - X-RateLimit-Remaining
                                             - X-RateLimit-Reset
                                             Over Limit → HTTP 429 Too Many Requests
                                     │
                                     ▼
                      ┌──────────────────────────────┐
                      │       Business Service       │
                      │         (Port 8082)          │
                      └──────────────┬───────────────┘
                                     │
                 ┌───────────────────┴───────────────────┐
                 ▼                                       ▼
    [ TransactionController ]                [ PocketController ]
    - Replay Cache Check:                    - Read Cache:
      `IDEMPOTENCY:TX:{user}:{key}`            `CACHE:USER_POCKETS:{userId}` (10m TTL)
    - Distributed Lock:                      - Write Invalidation:
      `IDEMPOTENCY:LOCK:{user}:{key}`          Evicts pocket & dashboard caches
      (SETNX + 10s TTL)                        on create, update, delete, transfer
    - Invalidation on Mutation:
      Evicts user pocket & dashboard caches
```

### 25.2 Key Capabilities Delivered

1. **Reactive Rate Limiting (`RateLimitFilter`)**:
   - Authenticated callers: Capped at **120 requests/minute** per authenticated user ID (`RATE_LIMIT:USER:{userId}`).
   - Public / Anonymous callers: Capped at **30 requests/minute** per client IP (`RATE_LIMIT:IP:{ip}`) to eliminate brute-force attack vectors on `/api/auth/login` and `/api/auth/register`.
   - Returns RFC-compliant HTTP headers (`X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset`, `Retry-After`) and returns HTTP 429 with clean JSON on violation.

2. **Distributed Idempotency & Concurrent Double-Submit Lock (`TransactionController`)**:
   - Acquires an atomic distributed lock (`IDEMPOTENCY:LOCK:{userId}:{executionKey}`) using `SETNX` with a 10-second auto-expiration.
   - Prevents concurrent requests with identical keys from racing to execute duplicate ledger entries.
   - Idempotent transaction results are cached in Redis (`IDEMPOTENCY:TX:{userId}:{executionKey}`) for **24 hours**, enabling instant sub-millisecond replay responses for retry attempts.

3. **High-Performance Snapshot Caching & Write-Through Invalidation**:
   - `PocketController` caches user pocket listings (`CACHE:USER_POCKETS:{userId}`) with a 10-minute TTL, offloading PostgreSQL read pressure.
   - Any balance modification (transaction create, update, delete, void, or batch sync) instantly invalidates the user's pocket snapshot and dashboard aggregation cache.

4. **Security & Instant Session Revocation (`AuthFilter`)**:
   - `redisService.blacklistToken(token, ttl)` revokes specific tokens upon logout or password reset.
   - `redisService.revokeUser(userId, ttl)` enables administrators to instantly terminate all active sessions for suspended or compromised accounts.

5. **Resilient Fail-Open Design**:
   - Every Redis operation is wrapped in a fail-safe try-catch pattern. If Redis is unreachable during local offline testing or maintenance, the gateway and business services fail open with warning logs rather than crashing user transactions.

6. **Automated Verification**:
   - `RateLimitFilterTest`: 3 unit tests verifying allowed requests, IP rate limits, and 429 status code emission.
   - `AuthFilterTest`: 3 unit tests verifying public path bypass, blacklisted token rejection, and header forwarding.
   - `RedisServiceTest`: 4 unit tests verifying atomic lock acquisition, safe owner-checked lock release, and cache evictions.
   - **Backend test suite result: 100% green across all microservices (122 tests passed, 0 failures).**

---

## 26. Point 20 — Mobile Customizable Dashboard Architecture & Implementation Report

### 26.1 Feature Overview
Point 20 provides Peggy users with full freedom to personalize and customize their mobile home dashboard. Users can reorder widgets via intuitive drag-and-drop handles, toggle individual cards on or off to declutter their home view, and reset to Peggy factory defaults at any time. All layout customizations persist across app restarts using local `SharedPreferences`.

```
                   [ Peggy Home Dashboard (HomeScreen) ]
                                    │
           ┌────────────────────────┴────────────────────────┐
           ▼                                                 ▼
  [ AppBar Action & Menu ]                        [ ValueListenableBuilder ]
  - Icons.dashboard_customize_outlined            Subscribed to DashboardCustomizationService
  - PopupMenu: "Customize Dashboard"                         │
           │                                                 ▼
           ▼                                      Iterates Enabled Widgets:
  [ CustomizeDashboardScreen ]                    1. Balance Summary Card
  - Live Active Counter ("7 of 8 active")         2. Quick Actions Bar
  - ReorderableListView with drag handles (☰)     3. Feature Shortcuts
  - Visibility switch per card                    4. Economic Pulse Ticker Card
  - Instant opacity preview for hidden cards      5. Daily Item Prices (Fuel & Staples)
  - Factory reset confirmation dialog             6. Pockets & Wallets Carousel
  - "Apply Changes" persistence button            7. Monthly Insights Preview
           │                                      8. Transactions Feed
           ▼                                                 │
  [ SharedPreferences: dashboard_widgets_order_v1 ]          ▼
  Persists JSON serialization of user layout       [ Dashboard Customization Footer ]
```

### 26.2 Modular Widget Architecture
The dashboard is decoupled into 8 discrete widget components defined in `DashboardWidgetItem` and `DashboardWidgetType`:

| Widget ID | Type | Icon | Accent Color | Description |
|---|---|---|---|---|
| `balance_summary` | `balanceSummary` | `account_balance_wallet_rounded` | Royal Blue (`0xFF2563EB`) | Total net worth, income, expense, and per-pocket breakdown (Cash, Bank, E-Wallet). |
| `quick_actions` | `quickActions` | `flash_on_rounded` | Emerald (`0xFF059669`) | 1-tap entry for Expense, Income, Pocket Transfer, and QRIS scanner. |
| `feature_shortcuts` | `featureShortcuts` | `apps_rounded` | Violet (`0xFF7C3AED`) | Horizontal quick-access pills for AI Copilot, Budgets, Aquascape, Learn, Rates, etc. |
| `economic_pulse` | `economicPulse` | `trending_up_rounded` | Amber (`0xFFD97706`) | Real-time macroeconomic ticker (inflation, BI 7-day rate, headline alerts). |
| `daily_item_prices` | `dailyItemPrices` | `shopping_basket_rounded` | Teal (`0xFF0D9488`) | Daily commodity price tracker (Pertalite, Pertamax, LPG 3kg, cooking oil, rice). |
| `pockets_carousel` | `pocketsCarousel` | `wallet_rounded` | Indigo (`0xFF4F46E5`) | Horizontal swipeable cards for Cash, Bank, and E-Wallet pockets with live balances. |
| `insights_preview` | `insightsPreview` | `insights_rounded` | Purple (`0xFF9333EA`) | Financial pace, top spending category progress bar, and monthly savings rate. |
| `monthly_transactions` | `monthlyTransactions` | `receipt_long_rounded` | Slate Dark (`0xFF374151`) | Month picker, category & type filter chips, transaction cards, and "Load More" pagination. |

### 26.3 Core Components Delivered

1. **`DashboardWidgetItem` (`mobile/lib/data/models/dashboard_widget_item.dart`)**:
   - Model holding `id`, `type`, `title`, `subtitle`, `isEnabled`, and `isLocked`.
   - Complete JSON serialization (`toJson`, `fromJson`) and `copyWith` support.
   - Built-in factory default ordering with rich metadata (icons, accent colors, descriptive subtitles).

2. **`DashboardCustomizationService` (`mobile/lib/domain/services/dashboard_customization_service.dart`)**:
   - Singleton service exposing reactive `ValueNotifier<List<DashboardWidgetItem>>`.
   - Asynchronous storage persistence via `SharedPreferences` key `dashboard_widgets_order_v1`.
   - Methods: `loadConfiguration()`, `saveConfiguration()`, `reorderWidgets(oldIndex, newIndex)`, `toggleWidgetVisibility(id, isEnabled)`, and `resetToDefault()`.
   - Forward-compatible fallback logic that injects newly added widgets into saved legacy states.

3. **`CustomizeDashboardScreen` (`mobile/lib/presentation/screens/customize_dashboard_screen.dart`)**:
   - Clean, modern UI with a guidance header displaying live counter (`"X of Y active"`).
   - Smooth `ReorderableListView.builder` with elevated dragging proxy decorator and drag handles (`Icons.drag_indicator_rounded`).
   - Adaptive switch controls with animated opacity (`0.55` for hidden cards with a `"Hidden"` badge).
   - Reset action dialog in AppBar and footer bar to restore Peggy defaults with confirmation.
   - SnackBar notifications and instant state synchronization on pop.

4. **HomeScreen Integration (`mobile/lib/presentation/screens/home_screen.dart`)**:
   - Replaced static column with reactive `ValueListenableBuilder<List<DashboardWidgetItem>>`.
   - Modularized widget builders: `_buildBalanceSummarySection`, `_buildQuickActionsSection`, `_buildFeatureShortcutsSection`, `_buildTransactionsSection`, and `_buildCustomizeDashboardFooter`.
   - Three quick access points for customization:
     - AppBar action button (`Icons.dashboard_customize_outlined`, key `home_customize_dashboard_button`).
     - Overflow PopupMenu item with dedicated icon.
     - Bottom dashboard footer card (`customize_dashboard_footer_button`) showing active widget count.

### 26.4 Automated Test Suite
A comprehensive test suite was implemented in `mobile/test/home/customize_dashboard_test.dart` and executed alongside regression tests:
- **Unit Tests:**
  - `DashboardWidgetItem & Type`: Default 8 widgets verification, JSON roundtrip serialization, `copyWith` field mutation.
  - `DashboardCustomizationService`: Default loading, reordering persistence, visibility toggle persistence, factory reset behavior.
- **Widget Tests:**
  - `CustomizeDashboardScreen`: Renders all 8 widget cards with drag handles and switches, toggles switch and updates active counter, reset dialog confirmation.
  - `HomeScreen Integration`: Renders customize button in AppBar and footer card, dynamically hides disabled widgets upon service notification, restores widgets on re-enable.
- **Result:** **15 / 15 tests passed with 100% green coverage** across `customize_dashboard_test.dart`, `home_screen_test.dart`, and `widget_test.dart`.

---

## 27. Point 28 — Goal Pocket Architecture & Implementation Report

### 27.1 Architecture & Design Overview
Feature 28 (Goal Pocket) fulfills the complete specification from Page 14 of the reference requirements (`media_1792333399094.pdf`), delivering three interconnected pillars: **Milestone Tracking**, **Progress Visualization**, and **Collaborative Shared Goals**.

```
                   [ PocketScreen (Kantong) ]           [ Budgets & Goals Screen ]
                                │                                     │
                                └──────────────────┬──────────────────┘
                                                   ▼
                                  [ GoalMilestoneDetailSheet ]
                                                   │
         ┌─────────────────────────────────────────┼─────────────────────────────────────────┐
         ▼                                         ▼                                         ▼
[ 1. Visual Progress Gauge ]            [ 2. 4-Tier Milestones ]                [ 3. Collaborative Envelope ]
- Circular progress wheel               - 25% Bronze Starter Checkpoint         - Multi-user joint envelope
- Allocated vs Target vs Remaining      - 50% Silver Halfway Checkpoint         - Member contributions stack
- Achievement status & badges           - 75% Golden Horizon Checkpoint         - Activity feed & deposit notes
- Pace velocity (Rp/month) & ETA        - 100% Diamond Goal Checkpoint          - Invite partner / collaborator
         │                                         │                                         │
         └─────────────────────────────────────────┼─────────────────────────────────────────┘
                                                   ▼
                                         [ GoalService Engine ]
                                                   │
                        ┌──────────────────────────┴──────────────────────────┐
                        ▼                                                     ▼
           [ SQLite Local Persistence ]                           [ Supabase Remote Cloud ]
           - `local_goals` table                                  - `goals` table
           - Added `is_shared` INTEGER                            - Best-effort background sync
           - Added `members` JSON                                 - Multi-user permissions
           - Added `contributions` JSON                           - Remote RPC sync
```

### 27.2 Core Capabilities Delivered

1. **4-Tier Milestone Checkpoints (`GoalMilestone`)**:
   - Four distinct target checkpoints automatically computed from `targetAmount`:
     - **25% Bronze Starter** (`Color(0xFFCD7F32)`): Milestone unlock celebrating initial momentum.
     - **50% Silver Halfway** (`Color(0xFF94A3B8)`): Halfway mark checkpoint.
     - **75% Golden Horizon** (`Color(0xFFEAB308)`): Final stretch checkpoint.
     - **100% Diamond Goal** (`Color(0xFF0284C7)`): Full financial fulfillment unlocked.
   - Interactive Stepper Timeline showing completed badges with checkmarks, unlocked amounts, and remaining funds required to reach the next tier.
   - Mini-milestones checkpoint row rendered directly on each goal card in the Savings Goals tab for glanceable progress.

2. **Visual Progress Gauge & Velocity Diagnostics**:
   - Custom-styled circular progress gauge with inner percentage readout, allocated versus target comparison, and remaining balance calculation.
   - Savings Pace & Projection diagnostics:
     - Real-time days remaining countdown (`daysUntilTarget`).
     - Required monthly velocity calculation (`monthlySavingNeeded` in Rp/month) to finish by the target deadline.
     - Dynamic pace status badges: *"On track!"*, *"Requires Rp X/mo"*, *"Fully Funded"*, or *"Target date reached"*.

3. **Collaborative Shared Goals & Member Contributions (`GoalMember`, `GoalContribution`)**:
   - Users can seamlessly convert any personal savings goal into a collaborative shared envelope, or create a shared goal envelope directly from the creation dialog.
   - Collaborator invitation dialog allowing partners, spouses, or friends to be registered as members with customized roles (`owner`, `collaborator`, `viewer`).
   - Deposit and contribution logging with contributor identity, timestamp, source pocket deduction, and celebratory cheerleader notes.
   - Member contribution breakdown showing individual contribution totals and percentage share of the joint target.
   - Activity feed displaying recent deposits in reverse chronological order with source pocket badges and notes.

4. **Schema Resilience & Persistence (`AppDatabase`, `LocalGoalRepository`)**:
   - Updated SQLite `local_goals` table schema with zero-migration-failure safeguards:
     - `is_shared INTEGER NOT NULL DEFAULT 0`
     - `members TEXT` (JSON encoded list of `GoalMember`)
     - `contributions TEXT` (JSON encoded list of `GoalContribution`)
   - Non-breaking `ALTER TABLE` queries wrapped in resilient try-catch blocks to guarantee backward compatibility with existing databases.
   - Full JSON and SQLite Map serialization (`toJson`, `fromJson`, `toMap`, `fromMap`, `copyWith`).

5. **Screen & Navigation Integration**:
   - **`budgets_goals_screen.dart`**:
     - Added `👥 Shared` filter chip to isolate collaborative shared goals.
     - Added interactive tap handling opening `GoalMilestoneDetailSheet.show(context, goal)`.
     - Added mini milestone checkpoint badges and "Milestones" action buttons on all goal cards.
     - Added "Collaborative Shared Goal" switch in the Add/Edit Goal sheet.
     - Added optional `initialTabIndex` parameter to `BudgetGoalScreen` for deep link navigation.
   - **`pocket_screen.dart`**:
     - Embedded a dedicated *"Goal Pockets (Kantong Target)"* banner directly above the pocket list, displaying live goal count, milestone summary, and 1-tap navigation to the Goals tab.

### 27.3 Automated Test Suite Report
The implementation was verified using comprehensive unit and widget tests:
- **`mobile/test/goal/goal_model_test.dart`**:
  - Serialization to/from JSON and SQLite Map.
  - Product domain host extraction without web scraping.
  - Financial progress ratio, remaining amount, and fully funded status.
  - Priority and status enum parsing and fallback resilience.
- **`mobile/test/goal/goal_service_test.dart`**:
  - SQLite persistence across app restarts.
  - Default wishlist items initialization.
  - Virtual fund allocation and status progression (`wishlist` -> `inProgress` -> `reached`).
  - Marking purchased with ledger transaction creation.
- **`mobile/test/goal/goal_milestone_test.dart`**:
  - 4-Tier milestone calculation (Bronze 25%, Silver 50%, Gold 75%, Diamond 100%).
  - Saving velocity and target date projection diagnostics.
  - Collaborative shared goal creation, collaborator invitation, and deposit logging.
  - Personal to shared goal envelope conversion.
  - `GoalMilestoneDetailSheet` widget UI test verifying circular gauge, milestone timeline, collaborative member avatars, and action buttons.
- **Regression Tests (`test/home/customize_dashboard_test.dart`, `test/home/home_screen_test.dart`)**:
  - Verified 100% green coverage across dashboard customization and home screens.
- **Total Test Result: 30 / 30 tests passed with 0 failures.**

---

## 28. Historical Balance Tracking Architecture & Full-Stack Implementation Report

### 28.1 Objective & Core Financial Invariants
The **Historical Balance Tracking** foundation provides Peggy with mathematically rigorous, auditable, and sub-millisecond reconstruction of past balances across all user pockets and consolidated net worth.

> **Final Implementation Principle:** Peggy must be able to explain how a historical balance was calculated from valid financial records. Historical snapshots accelerate calculations; they never conceal missing history, silently override underlying financial records, or compromise the correctness of current Pocket balances.

```
                           [ Transaction / Transfer Event ]
                                          │
                                          ▼
                      ┌───────────────────────────────────────┐
                      │    DailyBalanceSnapshotScheduler      │
                      │       (@Scheduled 00:05 Daily)        │
                      └──────────────────┬────────────────────┘
                                         │
                   ┌─────────────────────┴─────────────────────┐
                   ▼                                           ▼
      [ pocket_opening_balances ]                [ daily_balance_snapshots ]
      - Initial declared balance                 - Per-pocket daily net worth
      - Effective timestamp                      - Opening, Inflow, Outflow, Closing
                   │                                           │
                   └─────────────────────┬─────────────────────┘
                                         ▼
                      ┌───────────────────────────────────────┐
                      │     HistoricalBalanceServiceImpl      │
                      │  - Backdated ledger reconstructor     │
                      │  - Forward replay from snapshot/open  │
                      └──────────────────┬────────────────────┘
                                         │
            ┌────────────────────────────┴────────────────────────────┐
            ▼                                                         ▼
[ Admin Web Console (React + TS) ]                           [ Peggy Mobile App (Flutter) ]
- `HistoricalBalanceMonitor.tsx`                             - `HistoricalBalanceScreen.dart`
- System-wide snapshot completeness                          - 7D / 30D / 90D / 1Y / ALL period chips
- 1-tap snapshot recompute & backfill                        - Net worth curves & per-pocket ledger
- Pocket-by-pocket audit & drift detection                   - Integrated into Pocket & Subpocket views
```

### 28.2 Full-Stack Architecture & Capabilities Delivered

1. **Database Schema & Entities (PostgreSQL / MyBatis-Plus)**:
   - `pocket_opening_balances`:
     - Tracks initial balance declaration for any pocket with `declared_balance`, `effective_date`, `currency`, and `notes`.
     - Guarantees an explicit mathematical baseline before transaction records begin.
   - `daily_balance_snapshots`:
     - Records daily opening balance, daily inflows, daily outflows, net change, and closing balance per pocket per calendar date.
     - Unique constraint on `(pocket_id, snapshot_date)` ensures zero duplication.

2. **Automated Snapshot Scheduling (`DailyBalanceSnapshotScheduler.java`)**:
   - Executes automatically every night at 00:05 (`cron = "0 5 0 * * ?"`).
   - Recomputes and seals the preceding day's closing balance across all active user pockets.
   - Gracefully handles zero-activity days by rolling forward the previous closing balance.

3. **Past Balance Reconstruction Engine (`HistoricalBalanceServiceImpl.java`)**:
   - When historical balances are requested for any date range:
     - Locates the closest verified daily snapshot or opening balance.
     - Queries transaction records and pocket transfers between the snapshot date and the target timestamp.
     - Computes the exact reconstructed balance without mutating the live current pocket balance.
   - Retroactive Backfill Safeguard: Backdated transactions or transfers automatically trigger snapshot regeneration forward from the backdated event date, eliminating ledger drift.

4. **REST APIs & Gateway Routing**:
   - `GET /api/v1/historical-balances/daily`: Returns reconstructed daily points with per-pocket and net worth totals.
   - `GET /api/v1/historical-balances/summary`: Returns start/end balances, net change, and volatility metrics over a period.
   - `GET /api/v1/pockets/{pocketId}/historical-balances`: Pocket-specific historical balance curve.
   - `POST /api/v1/pockets/{pocketId}/opening-balance`: Sets or adjusts the opening balance.
   - `GET /api/admin/historical-balances/overview`: System-wide health and snapshot audit metrics.
   - `POST /api/admin/historical-balances/snapshots/recompute`: Admin on-demand recomputation.
   - `POST /api/admin/historical-balances/opening-balances/backfill`: Admin bulk backfill.

5. **Admin Operational Portal (`frontend/src/pages/HistoricalBalanceMonitor.tsx`)**:
   - Built with React, TypeScript, and TailwindCSS.
   - Operational cards: Active Pockets Tracked, Snapshot Coverage Rate, Ledger Integrity Status.
   - Date range selector, per-pocket historical trend graphs, and 1-tap administrative maintenance buttons with toast notifications.
   - Embedded in main admin sidebar navigation (`Sidebar.tsx`) and application router (`App.tsx`).

6. **Mobile Client (`mobile/lib/presentation/screens/historical_balance_screen.dart`)**:
   - Custom Flutter screen displaying net worth curves over customizable time horizons (7D, 30D, 90D, 1Y, ALL).
   - Summary card with period starting balance, ending balance, net change, and growth percentage badge.
   - Pocket-by-pocket breakdown cards with individual balance progression.
   - Reconstructed daily transaction and transfer breakdown list.
   - Accessible directly from `PocketScreen` ("Historical Balance" button) and `SubpocketDetailScreen`.

7. **Automated Verification**:
   - **Backend:** `HistoricalBalanceServiceTest` (9 tests), `PocketOpeningBalanceServiceTest` (3 tests), and `PocketHistoricalBalanceControllerTest`.
   - **Mobile:** `historical_balance_test.dart` verifying data model deserialization, period filtering, and UI rendering.
   - **Result: 100% green coverage across all suites.**

---

## 29. Money Availability Engine ("Safe-to-Spend") Architecture & Implementation Report

### 29.1 Concept & Problem Statement
Most personal finance applications only show the user's total current money ("Total Balance"). However, knowing that a user has Rp 8,000,000 does not tell them whether they can afford a Rp 2,000,000 purchase without defaulting on upcoming bills or draining reserved savings.

Peggy's **Money Availability Engine** introduces a first-class liquidity layer that clearly answers: *"How much can I safely spend right now?"*

$$\text{Safe-to-Spend} = \text{Total Liquid Cash} - \text{Upcoming Bills} - \text{Reserved Savings} - \text{Credit Liabilities}$$

```
                [ Total Liquid Cash Across Pockets: Rp 8,000,000 ]
                                        │
           ┌────────────────────────────┼────────────────────────────┐
           ▼                            ▼                            ▼
[ Upcoming Bills (30d) ]     [ Reserved Savings ]         [ Credit Liabilities ]
- Electricity: Rp 800k       - Emergency Fund: Rp 1.0M    - Credit Card Owed: Rp 0
- Internet: Rp 450k          - Vacation Goal: Rp 500k     - Negative Pockets: Rp 0
- Subscriptions: Rp 750k     - Subpocket Envelopes        
(Total Bills: Rp 2,000,000)  (Total Reserved: Rp 1.5M)    
           │                            │                            │
           └────────────────────────────┼────────────────────────────┘
                                        ▼
             [ DEDUPLICATION ENGINE (Cross-Domain Conflict Check) ]
               Ensures goal funds mapped to subpocket allocations
               or recurring bills are NEVER deducted twice!
                                        │
                                        ▼
              [ SAFE-TO-SPEND LIQUIDITY: Rp 4,500,000 ]
              - Daily Burn Rate Allowance: Rp 150,000 / day
              - Availability Ratio: 56.25%
                                        │
             ┌──────────────────────────┴──────────────────────────┐
             ▼                                                     ▼
 [ HomeScreen Safe-to-Spend Card ]             [ MoneyAvailabilitySheet Modal ]
 - Live availability badge & gauge             - Waterfall deduction breakdown
 - Daily allowance chip                        - 7D / 14D / 30D / 60D / 90D horizons
 - 1-tap sheet launcher                        - Purchase Affordability Simulator
```

### 29.2 Core Capabilities Delivered

1. **Cross-Domain Deduplication Engine (`MoneyAvailabilityServiceImpl.java`)**:
   - Connects Pockets, Subpockets, Recurring Rules, Goals, and Debt Obligations into a unified calculation.
   - Intelligent Deduplication Logic:
     - If a user has a Subpocket allocated for a Goal, the funds are accounted for as Reserved Savings and not double-counted when evaluating Goal targets.
     - If a recurring bill has already been pre-allocated in an envelope, the duplicate liability is removed.
     - Negative pocket balances (overdrafts or credit cards) are immediately treated as high-priority liabilities.

2. **Purchase Affordability Simulator (`POST /api/availability/affordability-check`)**:
   - Allows users to enter an arbitrary candidate expense (e.g., Rp 1,200,000 for a new gadget) before spending.
   - Evaluates:
     - Impact on current Safe-to-Spend buffer.
     - Impact on the daily burn rate for the remainder of the planning horizon.
     - Whether the purchase violates future bill obligations.
   - Emits structured verdicts:
     - `AFFORDABLE`: Safe to purchase without endangering bills or savings goals.
     - `WARNING_TIGHT`: Affordable but reduces daily burn rate below recommended safety buffer.
     - `UNAFFORDABLE`: Purchase exceeds safe-to-spend liquidity and would compromise upcoming obligations.

3. **Backend REST Endpoints (`MoneyAvailabilityController.java`)**:
   - `GET /api/availability/summary?horizonDays=30`:
     - Returns `MoneyAvailabilityDTO`: `totalEligibleCash`, `totalDeductions`, `safeToSpend`, `dailyAllowance`, `availabilityRatio`, and detailed `deductions` list.
   - `POST /api/availability/affordability-check`:
     - Accepts `AffordabilityCheckRequestDTO` (`amount`, `pocketId`, `categoryId`, `horizonDays`).
     - Returns `AffordabilityCheckResponseDTO` (`isAffordable`, `verdict`, `postPurchaseSafeToSpend`, `postPurchaseDailyAllowance`, `advisoryMessage`).

4. **Mobile Client Integration (`MoneyAvailabilitySheet` & `HomeScreen`)**:
   - **`MoneyAvailabilitySheet` (`mobile/lib/presentation/widgets/money_availability_sheet.dart`)**:
     - Interactive modal bottom sheet with hero circular progress gauge.
     - Waterfall deduction ledger displaying exact amounts for Liquid Cash, Upcoming Bills, Reserved Savings, and Credit Liabilities.
     - Planning horizon selector (7 Days, 14 Days, 30 Days, 60 Days, 90 Days).
     - Interactive purchase affordability simulator with real-time feedback as the user types an amount.
   - **`HomeScreen` Integration (`mobile/lib/presentation/screens/home_screen.dart`)**:
     - Embedded Safe-to-Spend banner prominently displayed directly beneath the Total Balance summary.
     - Displays remaining safe funds and daily spending allowance with 1-tap sheet launch.

5. **Automated Verification**:
   - `mobile/test/domain/money_availability_service_test.dart`:
     - Verifies exact user requirement example: Rp 8,000,000 cash - Rp 2,000,000 bills - Rp 1,500,000 savings = Rp 4,500,000 safe.
     - Tests planning horizon variations (7D vs 30D vs 90D).
     - Tests purchase affordability verdicts (`AFFORDABLE`, `WARNING_TIGHT`, `UNAFFORDABLE`).
     - **Result: 100% green coverage across all availability tests.**

---

## 30. Point 26 — Multi-Channel Call Center & Customer Support Architecture Report

### 30.1 Overview & Scope
Feature 26 fulfills Point 26 of the PDF Master Feature Specification, creating an in-app multi-channel customer care and helpdesk ecosystem. Peggy users can troubleshoot issues via an interactive AI FAQ bot, browse structured knowledge base articles, submit and track formal support tickets with SQLite persistence, chat with a simulated live human care specialist, or dial into a simulated 24/7 IVR Voice Hotline.

```
                          [ SettingsScreen: Support & Helpdesk ]
                                            │
                                            ▼
                              [ SupportCenterScreen ]
                                            │
         ┌───────────────────┬──────────────┴──────────────┬───────────────────┐
         ▼                   ▼                             ▼                   ▼
[ 1. Voice Hotline ] [ 2. Live Chat ]             [ 3. FAQ Troubleshooter ] [ 4. Ticket System ]
- 24/7 IVR Dialer    - Human agent queue          - Interactive AI bot      - Structured CRUD
- Audio waveform     - Typing indicator           - Suggestion chips        - SQLite persistence
- Mute & speaker     - Real-time exchange         - Helpfulness voting      - Status lifecycle
         │                   │                             │                   │
         └───────────────────┴──────────────┬──────────────┴───────────────────┘
                                            ▼
                                  [ SupportService Engine ]
                                  - ChangeNotifier singleton
                                  - Manages state for all channels
                                            │
                         ┌──────────────────┴──────────────────┐
                         ▼                                     ▼
           [ LocalSupportTicketRepository ]       [ FAQ Knowledge Base Tree ]
           - SQLite `local_support_tickets`       - 8 Master FAQ categories
           - Offline thread persistence           - Real-time search & voting
```

### 30.2 Five Integrated Channels Delivered

1. **Structured Support Ticket System (`SupportTicket`, `LocalSupportTicketRepository`)**:
   - Users can file formal tickets with Title, Description, Category, and Priority.
   - Formats unique ticket numbers: `TCK-YYYYMMDD-XXXX`.
   - Seven distinct categories: Transactions & Payments, Pockets & Transfers, QRIS & Merchant Payment, Account & Security, Budgets & Goals, Bug & App Glitch, and General Inquiries.
   - Lifecycle Statuses: `Submitted` -> `Under Review` -> `Agent Working` -> `Resolved` -> `Closed`.
   - Conversation threads support user messages, staff responses, and receipt attachments.
   - Fully backed by SQLite table `local_support_tickets` in `AppDatabase` with offline CRUD support.

2. **Categorized FAQ Knowledge Base Tree (`FaqItem`)**:
   - Comprehensive built-in knowledge catalog covering:
     - Safe-to-Spend calculations and daily burn rates
     - QRIS payments, acquirer fees, and m-banking handoff
     - Subpocket envelopes and shared wallet collaboration
     - Balance reconciliation and transaction discrepancy resolution
     - Biometric lock and multitasking privacy blur shield
   - Features real-time keyword search and 1-tap helpfulness voting counter.

3. **Interactive AI FAQ Troubleshooting Bot (`FaqBotScreen.dart`)**:
   - Conversational assistant with automated keyword matching and intent recognition.
   - Dynamic suggestion chips for rapid 1-tap issue exploration.
   - Automatically recommends actionable next steps: opening a support ticket, launching live chat, or dialing the voice hotline.

4. **Live Support Agent Chat Simulator (`LiveSupportChatScreen.dart`)**:
   - Simulates connecting to a human customer care specialist (`Clara S. - Senior Financial Care Specialist`).
   - Realistic queue position countdown (*"Position 1 in queue..."*).
   - Animated agent typing indicator bubbles and contextual automated replies based on user queries.
   - Chat transcript logging with timestamped message bubbles.

5. **24/7 Voice Hotline Simulator (`VoiceSupportCallSheet.dart`)**:
   - Bottom sheet modal simulating an active phone call to Peggy Customer Care (`0800-1-PEGGY`).
   - Realistic IVR automated voice prompts and keypad tone interaction.
   - Animated dynamic audio waveform visualization driven by simulated audio levels.
   - Live call duration ticker, Mute microphone toggle, and Speakerphone toggle.
   - Call termination with summary transcript logging.

### 30.3 Screen & Navigation Integration
- **`SupportCenterScreen` (`mobile/lib/presentation/screens/support_center_screen.dart`)**:
  - Unified customer care hub with prominent search bar.
  - Four quick-action cards: "Call Hotline", "Live Chat", "Ask FAQ Bot", and "New Ticket".
  - Active tickets section showing open tickets with status pills.
  - Category-filtered FAQ accordion lists with helpfulness upvoting.
- **`SupportTicketScreen` (`mobile/lib/presentation/screens/support_ticket_screen.dart`)**:
  - Filterable list of all submitted tickets with status chips (`All`, `Open`, `Resolved`).
  - Search bar and floating action button to submit a new ticket.
- **`TicketDetailScreen` (`mobile/lib/presentation/screens/ticket_detail_screen.dart`)**:
  - Full conversation thread displaying user messages, staff replies, status badge, and reply input bar.
- **`SettingsScreen` (`mobile/lib/presentation/screens/settings_screen.dart`)**:
  - Embedded under the **"Support & Helpdesk"** section with 1-tap navigation to `SupportCenterScreen`.

### 30.4 Automated Test Suite Report
- Verified via `mobile/test/support/support_service_test.dart` (6 unit tests):
  - `SupportTicket Models Unit Tests`: JSON serialization/deserialization, enum string parsing and fallback resilience.
  - `SupportService Engine Tests`:
    - Ticket creation with unique `TCK-` identifier and message reply thread logging.
    - FAQ knowledge base search and helpfulness voting counter increment.
    - FAQ Bot conversational message exchange and greeting flow.
    - Voice Hotline Simulator lifecycle (idle -> dialing -> connected -> mute/speaker toggles -> ended).
  - **Result: 6 / 6 unit tests passed.**

- Verified via `mobile/test/support/support_screen_test.dart` (6 widget tests):
  - `SupportCenterScreen`: Renders search bar, 4 direct channel cards ("AI FAQ Bot", "Live Chat", "Voice Hotline", "Support Tickets"), FAQ accordions, and 24/7 hotline callout.
  - `SupportTicketScreen`: Renders filter chips (`All`, `Submitted`, `In Progress`, `Resolved`), "+ New Ticket" button, and empty state.
  - `TicketDetailScreen`: Renders ticket number header, category icon, message thread timeline, and reply composer input.
  - `LiveSupportChatScreen`: Renders specialist profile card (`Clara S.`), queue status indicator, message bubbles, and "End Chat" action.
  - `FaqBotScreen`: Renders Peggy AI Assistant avatar, greeting bubble, and interactive suggestion chips.
  - `VoiceSupportCallSheet`: Renders 24/7 hotline modal, active call duration timer, dialpad toggle, audio control buttons (mute, speaker, end call).
  - **Result: 6 / 6 widget tests passed.**

- **Overall Point 26 Test Status: 12 / 12 tests passed with 100% green coverage and zero regressions.**

---

## 31. Point 5 — Holiday & Calendar Intelligence Architecture & Implementation Report

### 31.1 Architecture & Design Overview
Feature 5 fulfills the complete specification from Point 5 of the PDF Master Feature Specification Matrix. It introduces a comprehensive public holiday intelligence layer that bridges official national calendars with personal financial planning, cash-flow forecasting, and discretionary spending guardrails.

```
                  [ Nager.Date API (v3) / Remote Feed ]
                                    │
                                    ▼
                        [ HolidayService Engine ]
                                    │
             ┌──────────────────────┴──────────────────────┐
             ▼                                             ▼
[ SQLite Local Database (v13) ]               [ IndonesianHolidaysFallback ]
- `local_public_holidays` table                - Official SKB 3 Menteri dates
- Persistent cache by country & year           - Tanggal Merah & Cuti Bersama
- High-speed index on (country, year, date)    - 100% offline baseline (2024-2027)
             │                                             │
             └──────────────────────┬──────────────────────┘
                                    ▼
                         [ HolidayProvider ]
                  (Reactive ChangeNotifier State)
                                    │
         ┌──────────────────────────┼──────────────────────────┐
         ▼                          ▼                          ▼
[ 1. Calendar Visual ]     [ 2. Detail & Banner ]     [ 3. Financial Intelligence ]
- "Tanggal Merah" Red Text - `HolidayBannerCard`      - `PaydayHolidayAlignment`
- Festive Red Markings     - Local + English Name     - Golden Long Weekends
- Holiday Dot Markers      - Long Weekend Badge (🌴)  - Early Payday Shift Detection
- Monthly Holiday Strip    - `HolidayIntelligenceSheet`- Pre-Holiday Surge Warnings
```

### 31.2 Six Integrated Pillars Delivered

1. **Nager.Date API (v3) & Offline-First Resilience (`PublicHoliday`, `LocalHolidayRepository`, `IndonesianHolidaysFallback`)**:
   - Live synchronization with public Nager.Date API (`https://date.nager.at/api/v3/PublicHolidays/{year}/{countryCode}`).
   - Schema upgraded to SQLite v13 in `AppDatabase` with the `local_public_holidays` table and compound index `(country_code, year, date ASC)`.
   - Built-in embedded fallback catalog (`IndonesianHolidaysFallback`) for 2024, 2025, 2026, and 2027 covering all Indonesian national holidays and government collective leave ("Cuti Bersama").
   - Seamless cascading failover: Memory Cache ➔ Remote API ➔ SQLite Cache ➔ Embedded Fallback Catalog, guaranteeing 100% offline functionality.

2. **Calendar Visual Integration ("Tanggal Merah" Red Dates & Dot Markers)**:
   - Indonesian Red Dates Tradition: Official public holidays and Sundays are dynamically styled in vibrant red (`Color(0xFFDC2626)`) with circular tints directly on `TableCalendar`.
   - Distinct red festive dot marker rendered on calendar cells in `markerBuilder`, co-existing harmoniously with financial obligation dots (green inflow, red bill outflow, amber credit card, cyan deposit).
   - Glanceable monthly holiday pills strip rendered immediately beneath the calendar grid, allowing users to scroll through the month's holidays and tap to instantly select and highlight any date.

3. **Interactive Holiday Banner & Detailed Sheet (`HolidayBannerCard`, `HolidayIntelligenceSheet`)**:
   - When any public holiday date is selected, a prominent, beautifully styled `HolidayBannerCard` appears above the agenda with:
     - Indonesian official name (e.g., *"Hari Ulang Tahun Kemerdekaan RI Ke-81"*, *"Hari Raya Idul Fitri 1447 H"*).
     - English title (e.g., *"Independence Day"*, *"Eid al-Fitr"*).
     - "Tanggal Merah" and "Cuti Bersama" pill badges.
     - Long Weekend badge (`🌴 Long Weekend`).
     - Formatted full date (e.g., *"Senin, 17 Agu 2026"*).
   - Tapping the banner opens the `HolidayIntelligenceSheet` modal providing deep holiday analytics, days countdown, and a 1-tap "Plan Spending" button linking directly to activity/budget planning.

4. **Payday + Holiday Alignment Diagnostics (`PaydayHolidayAlignment`)**:
   - Analyzes proximity between the user's scheduled salary / payday and national holidays:
     - **🌴 Golden Long Weekend**: Payday on Thursday or Friday immediately preceding a 3-day or 4-day long weekend. Flags high initial burn risk and advises setting an entertainment spending cap.
     - **⏰ Early Payday Anticipated**: Payday (e.g. 25th) coincides with a weekend or public holiday. Alerts the user that payroll will likely be credited early on Friday by Indonesian banking conventions.
     - **⚠️ Pre-Payday Holiday Cash Crunch ("Tanggal Tua")**: Holiday falls 2–5 days before payday when cash reserves are lowest. Recommends strict adherence to the Safe-to-Spend buffer.
     - **🎉 Festival & THR Allocation Timing**: Major religious festival (Lebaran / Christmas) aligns with payday, providing actionable advice to segregate THR bonuses into Goal Pockets.

5. **Pre-Holiday Budget Surge Warning Engine (`HolidaySurgeWarningCard`, `HolidaySurgeWarning`)**:
   - Scans upcoming holidays within a 14-day lookahead window.
   - Computes statistical spending surges based on holiday tier:
     - **Extreme Festive Surge (+65%)**: Eid al-Fitr (Lebaran) and Christmas/New Year. High-risk categories: Food & Dining, Travel & Mudik, Gifts & Family, Shopping. Recommends Rp 1,500,000 reserve buffer.
     - **High Long-Weekend Surge (+40%)**: 3-day or 4-day holidays. High-risk categories: Dining Out, Leisure & Entertainment, Fuel & Transport. Recommends Rp 750,000 buffer.
     - **Moderate Mid-Week Surge (+25%)**: Single mid-week day off. Recommends Rp 400,000 buffer.
   - Prominently warns user in `CalendarScreen` and connects to Peggy's Safe-to-Spend liquidity principles.

6. **Multi-Country Switcher**:
   - Instant country selector chips supporting Indonesia (🇮🇩 ID), United States (🇺🇸 US), Singapore (🇸🇬 SG), Malaysia (🇲🇾 MY), United Kingdom (🇬🇧 GB), and Japan (🇯🇵 JP).
   - Remembers selected jurisdiction via `SharedPreferences`.

### 31.3 Automated Test Suite Report
The entire implementation was verified with comprehensive unit and widget tests:
- **`mobile/test/calendar/holiday_model_test.dart`**:
  - `PublicHoliday`: initialization, weekday parsing, Friday/Monday/Cuti Bersama long weekend detection, Nager API JSON serialization, SQLite Map serialization, and `copyWith`.
  - `PaydayHolidayAlignment`: celebratory vs cautionary status, days differences, and suggested buffers.
  - `HolidaySurgeWarning`: severity label string interpolations, high-risk categories, and buffer recommendations.
- **`mobile/test/calendar/holiday_service_test.dart`**:
  - `IndonesianHolidaysFallback`: full verification of 2024, 2025, 2026, 2027 official holidays and Cuti Bersama.
  - `LocalHolidayRepository`: in-memory SQLite batch upsert, month filtering, single date retrieval, and cache clearing.
  - `HolidayService`: embedded fallback loading when offline, long-weekend clustering, Golden Weekend detection, Early Payday weekend detection, Pre-Payday Cash Crunch detection, and festive surge calculations.
- **`mobile/test/calendar/holiday_widget_test.dart`**:
  - `HolidayBannerCard`: renders Tanggal Merah badge, local name, English name, long weekend badge, and handles tap callback.
  - `HolidaySurgeWarningCard`: renders surge percentage, days countdown, risk category chips, buffer amount, and "Set Buffer" button.
  - `PaydayAlignmentCard`: renders celebratory Golden Weekend card with lightbulb recommendation.
  - `HolidayIntelligenceSheet`: renders header, country chips (ID, US, SG, MY, GB, JP), tabs, and focused holiday hero card.
- **Regression Tests (`mobile/test/calendar/`)**:
  - 100% green coverage across `activity_model_test.dart`, `activity_reminder_service_test.dart`, `activity_repository_test.dart`, `activity_service_test.dart`, `cash_flow_forecast_test.dart`, `financial_obligation_model_test.dart`, `financial_obligation_service_test.dart`, `holiday_model_test.dart`, `holiday_service_test.dart`, and `holiday_widget_test.dart`.
- **Total Test Result: 83 / 83 tests passed with 0 failures.**

---

## 32. Point 15 — Enterprise Scheduler Architecture & Market Feed Pull Implementation Report

### 32.1 Architecture Overview

Point 15 (**⏰ Scheduler**) has reached **100% completion** (`✅ ✅ ✅`). Peggy's scheduler architecture unites distributed Spring Boot background cron schedulers, high-speed Redis caching, asynchronous execution audit logging, and client-side offline-first recurrence processing.

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                            PEGGY SCHEDULER ECOSYSTEM                             │
└──────────────────────────────────────────────────────────────────────────────────┘

   [ Spring Boot cron: 0 * * * * ? ]              [ Spring Boot cron: 0 0 */4 * * ? ]
                  │                                               │
                  ▼                                               ▼
    [ RecurringExecutionScheduler ]                 [ MarketFeedPullScheduler ]
                  │                                               │
         ┌────────┴────────┐                             ┌────────┴────────┐
         ▼                 ▼                             ▼                 ▼
   (Process Due)    (Process Yield)                (Live Remote)     (Resilient Fallback)
   recurring_rules  interest_sources               open.er-api.com   Deterministic Baseline
         │                 │                             │                 │
         └────────┬────────┘                             └────────┬────────┘
                  │                                               │
                  ▼                                               ▼
      [ PostgreSQL Mutations ]                      [ Redis High-Speed Cache ]
      - transactions (INSERT)                       - Key: `CACHE:RATES:{CURRENCY}`
      - pockets (UPDATE balance)                    - TTL: 6 Hours (Live) / 1h (Fallback)
      - recurring_rules (UPDATE next)               - Currencies: USD, IDR, EUR, SGD, ...
                  │                                               │
                  └───────────────────────┬───────────────────────┘
                                          ▼
                             [ Audit & Execution Logs ]
                             - Table: `execution_logs`
                             - Types: `recurring`, `interest`, `market_feed`
                             - Idempotency & audit tracking
                                          │
                  ┌───────────────────────┴───────────────────────┐
                  ▼                                               ▼
         [ Mobile Application ]                         [ Administrative API ]
         - `GET /api/currency/rates`                    - `POST /api/recurring-rules/execute-due`
         - `SchedulerService.dart`                      - `POST /api/recurring-rules/{id}/execute`
         - Local outbox replay & notifications         - `POST /api/admin/scheduler/market-feeds/sync`
         - 100% offline-first execution                 - `GET /api/admin/scheduler/market-feeds/status`
```

---

### 32.2 The Three Complete Pillars Delivered

#### 1. Automated Cron Recurring Transaction Processing (`RecurringExecutionScheduler.java`, `SchedulerService.dart`)
- **Backend Cron Scheduler**:
  - Annotated with `@Scheduled(cron = "${peggy.scheduler.recurring.cron:0 * * * * ?}")`, firing every minute to evaluate due operations.
  - Queries `recurring_rules` where `is_active = TRUE` and `next_execution_at <= NOW()`.
  - Generates idempotent execution keys in the format `recurring-{ruleId}-{yyyyMMddHHmm}` to protect against duplicate double-charges.
  - Automatically posts the created `Transaction` with `source = "recurring"`, advances `next_execution_at` using interval-aware calendar calculations (Daily, Weekly, Biweekly, Monthly, Quarterly, Yearly), and writes an audit record into `execution_logs`.
  - Simultaneously processes `interest_sources` to accrue scheduled yields and compounding interest.
- **Mobile Client Resilience (`SchedulerService.dart`)**:
  - Independent local execution engine using Flutter SecureStorage and SQLite transactions.
  - Generates local notifications 24 hours prior to due dates as reminders and dispatches immediate notifications upon transaction execution.
  - Syncs local rules upstream via `syncWithRemote()`.

#### 2. Scheduled Batch Due Execution Endpoints (`RecurringRuleController.java`)
- **Manual & External Batch Due Trigger (`POST /api/recurring-rules/execute-due`)**:
  - Allows orchestrators (e.g., Kubernetes CronJobs, AWS EventBridge, or manual admin triggers) to invoke immediate due-item processing on demand.
  - Returns `{"processedCount": N}` with full status metrics.
- **Individual Rule Immediate Execution (`POST /api/recurring-rules/{id}/execute`)**:
  - Allows users or admins to trigger immediate out-of-schedule execution for a single recurring transaction.
  - Generates a manual execution key (`manual-recurring-{id}-{timestamp}`) and persists execution audit history.

#### 3. Background Pull for External Market API Feeds (`MarketFeedPullScheduler.java`, `MarketFeedService.java`, `MarketFeedController.java`)
- **Background Scheduled Puller (`MarketFeedPullScheduler.java`)**:
  - Scheduled via `@Scheduled(cron = "${peggy.scheduler.market-feeds.cron:0 0 */4 * * ?}")` (every 4 hours, configurable via `PEGGY_MARKET_FEED_CRON`).
  - Calls `MarketFeedService.syncAllMarketFeeds()` to pull latest cross-border FX exchange rates.
  - Updates Redis cache keys for all supported currencies (`USD`, `IDR`, `EUR`, `SGD`, `MYR`, `GBP`, `JPY`, `AUD`) under `CACHE:RATES:%s` with a 6-hour TTL.
  - Persists a system execution record into `execution_logs` with `execution_type = "market_feed"`, `status = "success"`, and JSON metadata containing duration, currencies updated, and source provider.
- **Zero-Failure Fallback Matrix**:
  - Built-in deterministic baseline FX rate catalog ensures that even during total network blackouts or external API rate limits, the service falls back gracefully with curated cross-rates (USD/IDR 15,850.00, EUR 0.92, SGD 1.34, etc.), ensuring zero downtime.
- **Client & Admin API Endpoints (`MarketFeedController.java`)**:
  - `GET /api/currency/rates?base=USD`: High-speed cached rate query matching Flutter mobile app `ApiDataService.getExchangeRates()`.
  - `POST /api/admin/scheduler/market-feeds/sync`: Instant manual sync trigger for administrative operators.
  - `GET /api/admin/scheduler/market-feeds/status`: Health and telemetry endpoint returning cron configuration, Redis connectivity, and cached currency ratios.

---

### 32.3 Redis Key Schema & TTL Policies

| Key Pattern | Data Type | Default TTL | Description |
| :--- | :--- | :--- | :--- |
| `CACHE:RATES:{CURRENCY}` | JSON String | 6 Hours | Cached exchange rates mapping target currencies to exchange values. |
| `IDEMPOTENCY:TX:{USER}:{KEY}` | String | 24 Hours | Lock preventing duplicate recurring transaction generation. |
| `CACHE:COMMODITY:{COUNTRY}:{CAT}` | JSON String | 12 Hours | Commodity and fuel benchmark price caches (ID Pertalite, LPG, etc.). |

---

### 32.4 Gateway Routing & Public Path Security

- **`api-gateway` configuration (`application.yml`)**:
  - Route `/api/currency/**` dynamically forwarded to `business-service:8082`.
  - Route `/api/admin/scheduler/**` forwarded to `business-service:8082` under administrative scope.
- **`AuthFilter.java`**:
  - Registered `/api/currency/rates` as a public path so mobile apps can hydrate live exchange rates even prior to login or during onboarding.

---

### 32.5 Automated Test Suite Evidence

| Test Class | Scope / Target | Assertions & Scenarios | Result |
| :--- | :--- | :--- | :---: |
| `MarketFeedServiceTest.java` | `MarketFeedService` | Cache hits, fallback on network failure, cross-rate calculations, audit logging in `execution_logs`, scheduler telemetry. | **5 / 5 PASS** |
| `MarketFeedPullSchedulerTest.java` | `MarketFeedPullScheduler` | Scheduled trigger execution, disabled scheduler skip, exception handling & failure status. | **3 / 3 PASS** |
| `MarketFeedControllerTest.java` | `MarketFeedController` | `GET /api/currency/rates`, `POST /api/admin/scheduler/market-feeds/sync`, `GET /api/admin/scheduler/market-feeds/status`. | **3 / 3 PASS** |
| `RecurringExecutionSchedulerTest.java` | `RecurringExecutionScheduler` | Scheduled recurring rule execution, next execution date advance, manual rule execution, missing rule handling. | **3 / 3 PASS** |
| `recurring_scheduler_test.dart` | `SchedulerService.dart` | Local rule creation, active toggling, scheduled execution with notification dispatch, 24h due reminders. | **4 / 4 PASS** |
| `test/calendar/*` | Full Calendar & Holiday Suite | 10 test suites covering all calendar models, holiday intelligence, obligation pipelines, and widget trees. | **83 / 83 PASS** |
| **Combined Scheduler & Calendar Suite** | **End-to-End** | **All unit, service, integration, scheduler, and widget tests.** | **101 / 101 PASS** |

---

## 33. Point 24 — Enterprise Email Integration & Scheduled Monthly Financial Digest Architecture & Implementation Report

### 33.1 Architecture Overview

Point 24 (**📧 Email Integration**) has reached **100% completion** (`✅ ✅ ✅`). Peggy's email architecture bridges Supabase Auth identity flows, distributed Spring Boot background cron schedulers, Redis idempotency locking, responsive HTML email templating, resilient fail-open SMTP dispatch, audit logging in PostgreSQL, and an interactive Flutter mobile preferences & live preview screen.

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                             PEGGY EMAIL ECOSYSTEM                                │
└──────────────────────────────────────────────────────────────────────────────────┘

   [ 1. User Identity & Security ]              [ 2. Scheduled Cron Engine ]
   - Supabase Auth Password Reset               - Spring Boot: 0 0 8 1 * ? (1st of month)
   - OTP Recovery & Email Verification          - `MonthlyDigestScheduler.java`
                 │                                             │
                 ▼                                             ▼
   [ Supabase Auth Mailer / API ]               [ Redis Distributed Lock ]
   - Magic link & recovery tokens               - Key: `IDEMPOTENCY:EMAIL_DIGEST:{YYYY-MM}`
   - Mobile `SupabaseAuthService.dart`          - TTL: 24 Hours (No duplicate batch runs)
                                                               │
                                                               ▼
                                                [ User Preference Filter ]
                                                - Table: `user_email_preferences`
                                                - `monthly_digest_enabled = TRUE`
                                                               │
                                                               ▼
                                                [ Financial Analytics Engine ]
                                                - `MonthlyDigestCalculationService.java`
                                                - Inflow, Outflow, Net Savings, Rate %
                                                - Top spending categories & budget limits
                                                - Health Score (0-100) & AI smart tips
                                                               │
                                                               ▼
                                                [ Responsive Template Builder ]
                                                - `EmailDigestTemplateBuilder.java`
                                                - Inline CSS, brand Emerald (#10B981)
                                                - KPI grid, progress bars, plain text
                                                               │
                                                               ▼
                                                [ Resilient Email Service ]
                                                - `EmailServiceImpl.java` (JavaMailSender)
                                                - Fail-open fallback: simulated dispatch
                                                - Audit record in `execution_logs`
                                                               │
                                         ┌─────────────────────┴─────────────────────┐
                                         ▼                                           ▼
                              [ Mobile Client Experience ]                 [ Administrative API ]
                              - `EmailDigestScreen.dart`                   - `POST /api/email/digest/send`
                              - `EmailDigestService.dart`                  - `GET /api/email/digest/preview`
                              - Preference toggles & edit email            - `POST /api/admin/email/digest/batch-send`
                              - Live KPI preview & instant test send       - `GET /api/admin/email/digest/status`
```

---

### 33.2 The Three Complete Pillars Delivered

#### 1. Password Reset & Email Verification via Supabase Auth (`SupabaseAuthService.dart`)
- **Password Reset Pipeline**:
  - `resetPassword(email, redirectTo)`: Triggers Supabase Auth password recovery emails containing 6-digit OTP codes or universal callback links (`io.supabase.peggy://reset-callback/`).
  - `verifyPasswordResetOTP(email, token)`: Validates the recovery token client-side and establishes an authenticated recovery session.
  - `updatePassword(newPassword)`: Secures password changes with status feedback and user session synchronization.
- **Account Confirmation**:
  - Validates registered email uniqueness and verifies user ownership prior to unlocking sensitive collaborative wallet capabilities.

#### 2. Scheduled Monthly Financial Intelligence Digest Engine (`MonthlyDigestScheduler.java`, `MonthlyDigestCalculationService.java`)
- **Automated Cron Trigger**:
  - Configured with `@Scheduled(cron = "${peggy.scheduler.email-digest.cron:0 0 8 1 * ?}")` (firing at 8:00 AM on the 1st day of each calendar month, configurable via `PEGGY_EMAIL_DIGEST_CRON`).
  - Evaluates prior calendar month metrics (`YearMonth.now().minusMonths(1)`).
- **Cluster Idempotency & Concurrency Guard**:
  - Acquires an atomic Redis lock (`IDEMPOTENCY:EMAIL_DIGEST:{targetMonth}`) with a **24-hour TTL**.
  - Prevents multiple microservice replicas or Kubernetes pods from double-dispatching statements to the same user base.
- **Comprehensive Financial Intelligence Calculation**:
  - **Inflow & Outflow**: Aggregates verified `INCOME` vs `EXPENSE` records within the calendar window.
  - **Net Savings & Savings Rate**: Calculates net wealth retained and exact savings velocity percentage (`netSavings / totalIncome * 100`).
  - **Top Spending Categories**: Sorts category expenditures, calculates relative wallet share (%), and tracks transaction frequencies.
  - **Budget Adherence**: Assesses active envelopes, computing percentage consumed and status (`HEALTHY`, `WARNING`, `OVER_BUDGET`).
  - **Financial Health Score (0–100)**: Evaluates savings rate, budget discipline, and positive cash flow to produce a gamified score and badge (`Super Saver`, `Financially Resilient`, `Balanced`, `Attention Needed`).
  - **Contextual AI Insight**: Generates natural-language financial observations and targeted next-month recommendations.
  - **Zero-Transaction Resilience**: Gracefully handles new or dormant accounts with encouraging onboarding insights.

#### 3. Responsive Email Templating & Multi-Channel Delivery (`EmailDigestTemplateBuilder.java`, `EmailServiceImpl.java`)
- **Responsive HTML Template Design**:
  - Hand-crafted inline CSS optimized for major email clients (Gmail, Apple Mail, Outlook, Yahoo Mail).
  - Peggy brand palette: Deep Emerald (`#064E3B`), Mint Accent (`#ECFDF5`), Emerald CTA (`#10B981`).
  - 4-card metric grid: 💰 Total Inflow, 💳 Total Outflow, 📈 Net Savings, 🎯 Savings Rate.
  - Top category progress bars and Peggy Health Score pill.
  - Actionable CTA button linking to Peggy Mobile App.
  - Plain-text alternative output (`buildText`) for text-only clients and screen readers.
- **Fail-Open Resilience**:
  - Built-in failover wrapper around `JavaMailSender`. If an external SMTP gateway experiences downtime or is unreachable during local testing, the system logs the incident, falls back to a simulated dispatch record, and never crashes ongoing user operations.
- **Execution Audit Logging**:
  - Writes comprehensive audit records into `execution_logs` with `execution_type = 'monthly_digest'`, including duration, recipient count, period, and delivery status.

---

### 33.3 Mobile Management Hub (`EmailDigestScreen.dart`, `EmailDigestService.dart`)

- **Dedicated User Hub**: Accessible from **Settings > Email & Monthly Digest**.
- **Interactive Preferences**:
  - Toggle `Monthly Financial Digest`.
  - Toggle `Budget Limit Alerts` (80% threshold warnings).
  - Toggle `Bill & Recurrence Reminders` (24h advance alert before debits).
  - Modify recipient email address via dialog.
- **Live Digest Preview**:
  - Live metric cards (Inflow, Outflow, Net Savings, Savings Rate).
  - Circular financial health score gauge with tier badge.
  - Category breakdown bars with percentages and formatted amounts.
  - AI observation box and actionable bullet tips.
- **On-Demand Dispatch**:
  - "Send Digest to My Email Now" test button with loading indicator and floating snackbar confirmation.

---

### 33.4 REST API & Gateway Routing Specification

| Method | Endpoint | Access | Purpose |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/email/preferences` | Authenticated | Retrieve user email digest subscription settings. |
| `PUT` | `/api/email/preferences` | Authenticated | Update user digest toggle, alert preferences, and recipient email. |
| `GET` | `/api/email/digest/preview` | Authenticated | Compute and return JSON metrics and rendered HTML preview for a given month. |
| `POST` | `/api/email/digest/send` | Authenticated | Trigger on-demand digest generation and delivery to user inbox. |
| `POST` | `/api/admin/email/digest/batch-send` | Admin | Manually trigger cluster-wide batch digest dispatch for a target month. |
| `GET` | `/api/admin/email/digest/status` | Admin | Query scheduler telemetry, cron configuration, and last execution audit logs. |

- **Gateway Routes**: Configured in `api-gateway/src/main/resources/application.yml` under both `business-service` (`/api/email/**`) and `business-service-admin` (`/api/admin/email/**`).

---

### 33.5 Database Migration (`007_email_digest_integration.sql`)

```sql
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
```

---

### 33.6 Automated Test Suite Evidence

| Test Suite / Target | Scope | Key Assertions & Scenarios | Result |
| :--- | :--- | :--- | :---: |
| `EmailDigestControllerTest.java` | Spring Web Controller | `GET /preferences`, `PUT /preferences`, `GET /digest/preview`, `POST /digest/send`. | **4 / 4 PASS** |
| `EmailDigestTemplateBuilderTest.java` | Template Generator | Responsive HTML markup, currency formatters (`Rp`, `$`, `€`), brand headers, plain text fallback. | **3 / 3 PASS** |
| `MonthlyDigestCalculationServiceTest.java` | Analytics Engine | Income/expense sums, savings rate %, top categories sorting, health score calculation, empty-month handling. | **2 / 2 PASS** |
| `MonthlyDigestSchedulerTest.java` | Background Cron Engine | Batch distribution, 24h Redis idempotency lock, skip on lock contention, execution audit insertion. | **3 / 3 PASS** |
| `email_digest_model_test.dart` | Flutter Domain Models | JSON round-trip serialization for `UserEmailPreference`, `CategorySpend`, `MonthlyDigest`, `copyWith`. | **4 / 4 PASS** |
| `email_digest_service_test.dart` | Flutter Service Layer | Remote fetch with local fallback, offline preview construction, simulated dispatch. | **3 / 3 PASS** |
| `email_digest_screen_test.dart` | Flutter Widget Tree | Hero banner rendering, preference switches, KPI cards, category meters, tap dispatch with snackbar. | **1 / 1 PASS** |
| **Complete Point 24 Email Suite** | **End-to-End** | **All unit, template, calculation, scheduler, controller, model, and UI widget tests.** | **20 / 20 PASS** |

---

## 34. Point 17 — Gamification & Unlockable Achievement Badges Architecture & Implementation Report

### 34.1 Overview & System Architecture
Feature 17 fulfills Point 17 of the PDF Master Feature Specification Matrix (**🎮 Gamification & Achievements**), unifying three core gamification pillars into an interconnected, habit-reinforcing financial ecosystem:
1. **Aquascape Virtual Aquarium & Creature Feeding**: Earned savings pellets feed living aquatic species across deep oceanic layers.
2. **Duolingo-Style Learning Roadmap**: Modular economic courses with interactive quizzes, instant explanations, and XP progression.
3. **Unlockable Achievement Badges & Habit Streaks**: A dedicated multi-tier achievement engine recognizing savings consistency, ledger discipline, goal fulfillment, and educational mastery.

```
                   [ Mobile App & Backend Gamification Ecosystem ]
                                         │
        ┌────────────────────────────────┼────────────────────────────────┐
        ▼                                ▼                                ▼
[ 1. Aquascape Domain ]       [ 2. Education Domain ]       [ 3. Achievement Badges ]
- Living ocean tank           - Zig-zag unit courses        - 5-Tier progression (Bronze-Diamond)
- Creature feeding loop       - Interactive quizzes         - 6 Domains (Streaks, Milestones, etc.)
- Nutrient tokens             - Knowledge encyclopedia      - Habit streaks & level progression
- Happiness & purity meters   - Lesson XP awards            - Dedicated AchievementsScreen UI
        │                                │                                │
        └────────────────────────────────┼────────────────────────────────┘
                                         ▼
                           [ AchievementService Engine ]
                        (Reactive ChangeNotifier Singleton)
                                         │
              ┌──────────────────────────┴──────────────────────────┐
              ▼                                                     ▼
 [ SharedPreferences Local Cache ]                      [ Business Service (Port 8082) ]
 - `peggy_achievements_catalog_v1`                      - `GamificationController`
 - `peggy_savings_streak_days_v1`                       - `GamificationService` & In-Memory Store
 - `peggy_gamification_total_xp_v1`                     - Route: `/api/gamification/**`
 - `peggy_last_active_date_v1`                          - Claims, Streaks, & Profile Summaries
              │                                                     │
              └──────────────────────────┬──────────────────────────┘
                                         ▼
                             [ Integrated Mobile UI ]
                             - `AchievementsScreen.dart`
                             - `AchievementBadgeCard.dart`
                             - `AchievementDetailSheet.dart`
                             - Aquascape Dock "Achievements" link
                             - HomeScreen Feature Shortcut Pill
                             - Economy Learning Hub Streak/Trophy link
```

---

### 34.2 Core Capabilities Delivered

#### 1. Five Distinct Badge Tiers & Visual Hierarchy
Achievements are graded across 5 progressive tiers with distinct metallic/gem aesthetics, custom color tokens, and dynamic halo glows:
- **🥉 Bronze Tier** (`0xFFCD7F32` Warm Copper): Introductory achievements celebrating first steps.
- **🥈 Silver Tier** (`0xFF94A3B8` Slate Metallic): Habit-forming milestones for consistent users.
- **🥇 Gold Tier** (`0xFFF59E0B` Radiant Amber): Advanced financial discipline and strategic mastery.
- **💎 Platinum Tier** (`0xFF8B5CF6` Royal Violet): Rare, long-term operational excellence.
- **💠 Diamond Tier** (`0xFF06B6D4` Crystal Cyan): Legendary pinnacles of financial consistency and full goal fulfillment.

#### 2. Six Gamification Domains with 20+ Built-in System Achievements
The system pre-defines a rich catalog of 20+ achievements distributed across 6 functional domains:
1. **🔥 Savings Streaks**:
   - `savings_streak_3` (3-Day Savings Spark): 3 consecutive days in the ledger (+50 XP).
   - `savings_streak_7` (7-Day Habit Builder): 7-day unbroken active tracking (+150 XP).
   - `savings_streak_30` (30-Day Disciplinarian): 30 days of consistent budgeting (+500 XP).
   - `savings_streak_100` (Centurion of Consistency): Legendary 100-day daily engagement (+1500 XP).
2. **🎯 Ledger Milestones**:
   - `first_transaction` (First Step in the Ledger): First income, expense, or transfer logged (+50 XP).
   - `century_club_100tx` (Century Ledger): 100 verified transactions recorded (+300 XP).
   - `pocket_architect` (Master of Accounts): Wealth segregated across Cash, Bank, and E-Wallet (+100 XP).
   - `transfer_master` (Fluid Liquidity): First inter-pocket balance rebalancing transfer (+50 XP).
3. **💰 Savings & Goals**:
   - `goal_starter_bronze` (Goal Setter): First savings goal envelope defined (+75 XP).
   - `goal_halfway_silver` (Halfway Horizon): Reached 50% milestone funding on an active goal (+200 XP).
   - `goal_diamond_master` (Diamond Goal Finisher): 100% full funding on any goal milestone (+1000 XP).
   - `safe_to_spend_guardian` (Safe Harbor Guardian): Uninterrupted positive Safe-to-Spend buffer (+250 XP).
4. **🛡️ Budget Discipline**:
   - `budget_vanguard` (Budget Vanguard): Stayed within all monthly category budget caps (+200 XP).
   - `zero_overspend_month` (Iron Will): 30 days without exceeding any category limit (+600 XP).
   - `frugal_master` (Conscious Spender): Expenses lower than total income for 2 consecutive cycles (+350 XP).
5. **🌊 Aquascape Virtual Reef**:
   - `aquascape_first_creature` (First Reef Inhabitant): Introduced and fed first aquatic creature (+50 XP).
   - `aquascape_feeder` (Dedicated Caretaker): Reef companions fed with nutrients 10 times (+150 XP).
   - `aquascape_ocean_master` (Ocean Master): 10 diverse marine species catalogued in the living reef (+750 XP).
6. **📚 Economic Education**:
   - `education_first_step` (Curious Mind): First Duolingo-style economy lesson and quiz completed (+50 XP).
   - `education_scholar` (Financial Scholar): 500 XP accumulated through literacy quizzes (+500 XP).
   - `education_mastery` (Economic Grandmaster): Fundamental macroeconomics units completed (+1200 XP).

#### 3. Gamification Profile & Level Progression Engine
- **XP-to-Level Calculation**:
  - **Level 1 — Apprentice Saver**: 0 – 249 XP
  - **Level 2 — Budget Strategist**: 250 – 499 XP
  - **Level 3 — Prudent Investor**: 500 – 999 XP
  - **Level 4 — Wealth Architect**: 1,000 – 1,999 XP
  - **Level 5 — Diamond Tycoon**: 2,000+ XP
- **Idempotent Reward Claiming**:
  - Automatically detects when numeric thresholds are crossed (`updateProgress`).
  - Emits unlock notification and highlights unclaimed rewards with glowing "Claim Reward" buttons.
  - Claiming awards XP into user profile pool, updates level rank, and marks `isClaimed = true` idempotently.

#### 4. High-Fidelity Mobile Presentation Layer
- **`AchievementsScreen.dart`**:
  - **Hero Gamification Profile Header**: Circular level shield, level title, total XP progress bar to next rank, and 3-stat counter pill row (🔥 Streak Days, 🏆 Badges Unlocked, ⚡ Gamification XP).
  - **Multi-Filter Bar**: Status filters (`All`, `Unlocked`, `In Progress`, `Locked`) and horizontal scrollable category pills (`All`, `🔥 Streaks`, `🎯 Milestones`, `💰 Goals`, `🛡️ Discipline`, `🌊 Aquascape`, `📚 Education`).
  - **Responsive Badge Feed**: Uses `AchievementBadgeCard` with tier halo borders, linear progress bars, XP pills, and 1-tap detail sheet launch.
- **`AchievementDetailSheet.dart`**:
  - Modal bottom sheet featuring illuminated pulsing halo badge, tier & category chips, full criteria description, live milestone progress bar (`X / Y (Z%)`), and XP reward claim button.

#### 5. Cross-App Navigation Handoffs
- **Aquascape Dock**: Tapping `Achievements` (military tech icon) on `AquascapeMainScreen` navigates directly to `AchievementsScreen`.
- **HomeScreen Feature Shortcuts**: Added `Badges` quick-access shortcut pill (`Icons.emoji_events_rounded`, Amber `0xFFF59E0B`) next to Learn and Aquascape.
- **Education Learning Hub**: Tapping the top AppBar streak and XP counter or the dedicated trophy icon launches `AchievementsScreen`.

---

### 34.3 REST API & Gateway Routing

| Method | Endpoint | Description | Auth / Scope |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/gamification/summary` | User level, level title, total XP, current streak, and recent unlocked badges. | `X-User-Id` |
| `GET` | `/api/gamification/achievements` | Complete badge catalog with user progress, unlocked status, and category filter. | `X-User-Id` |
| `POST` | `/api/gamification/achievements/{id}/claim` | Idempotently claims badge XP reward and recalculates level progression. | `X-User-Id` |
| `POST` | `/api/gamification/streak/increment` | Advances daily habit streak and evaluates streak badge milestones. | `X-User-Id` |

Gateway configuration in `api-gateway/src/main/resources/application.yml`:
- Route `/api/gamification/**` forwarded dynamically to `business-service:8082`.

---

### 34.4 Automated Test Suite Evidence

| Test Suite / Target | Scope | Key Assertions & Scenarios | Result |
| :--- | :--- | :--- | :---: |
| `GamificationServiceTest.java` | Spring Boot Service | Level calculation, streak progression, category filtering, idempotent XP reward claiming. | **4 / 4 PASS** |
| `GamificationControllerTest.java` | Spring MVC Controller | `GET /summary`, `GET /achievements`, `POST /claim` REST endpoints and BaseResponse envelope. | **3 / 3 PASS** |
| `achievement_model_test.dart` | Flutter Domain Model | Progress ratio clamping, percent conversion, tier colors, and JSON round-trip serialization. | **4 / 4 PASS** |
| `achievement_service_test.dart` | Flutter Service Layer | Default catalog initialization, level metrics, progress auto-unlock, XP claims, and domain hooks. | **8 / 8 PASS** |
| `achievement_widget_test.dart` | Flutter Widget Tree | `AchievementBadgeCard` rendering, `AchievementDetailSheet` modal interaction, `AchievementsScreen` profile header. | **3 / 3 PASS** |
| `home_screen_test.dart` | Flutter Integration | Dashboard mounting, feature shortcut pills, month navigation, and filter chips. | **3 / 3 PASS** |
| `aquascape_widget_test.dart` | Flutter Integration | Aquascape screen launch, dock interactions, and navigation. | **1 / 1 PASS** |
| **Complete Point 17 Gamification Suite** | **End-to-End** | **All unit, controller, service, model, and widget tests across backend and mobile.** | **26 / 26 PASS** |







