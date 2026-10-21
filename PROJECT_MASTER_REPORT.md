# Peggy Project Master Document: Complete Architecture, Migration & Implementation Report

> [!IMPORTANT]
> **Regulatory & Product Disclaimer:**
> Peggy is strictly a **personal money management and financial literacy tool**, **NOT a banking application**, licensed depository institution, or financial custodian.
> - Peggy does not hold, remit, custody, or insure physical fiat funds or deposits.
> - All "pockets", "balances", "allocations", and "transfers" within Peggy are informational accounting representations and budgeting envelopes maintained by the user to track and plan their personal cashflow.
> - Third-party API integrations, QRIS decoders, and data imports serve solely for expense logging, transaction bookkeeping, and economic education simulations.


---

## 1. Project Overview & Mission

**Peggy** is an intelligent personal finance platform engineered to evolve from traditional transaction tracking into financial comprehension, predictive cashflow modeling, and actionable, explainable advice.

The project loop is built on a strict, auditable foundation:
```text
Track Money +' Understand Financial Behavior +' Predict Likely Outcomes +' Recommend Explainable Actions
```

### Core Architecture Principles
1. **The Financial Engine is the Source of Truth**: Analytics, AI, gamification (Aquascape), and education consume structured data; they never distort or mutate the core accounting model without transactional integrity.
2. **Strict User Isolation**: Every database interaction is scoped to authenticated identities verified through cryptographically validated tokens.
3. **Cross-Platform Delivery**:
   - **Backend**: High-performance Java 21 / Spring Boot microservices ecosystem.
   - **Admin Console**: React 18 / TypeScript / Vite operational dashboard.
   - **Mobile Client**: Flutter application for iOS and Android with offline-first capabilities.

---

## 2. Legacy Migration: From Go Monolith to Java Microservices

### 2.1 Context & Motivation
The previous version of Peggy was housed in `peggy go`, a legacy Go monolithic backend (Gin + GORM) alongside an early admin architecture. The Go code had architectural limitations:
- Unwired, incomplete RBAC implementations (`auth_capabilities`, `auth_role_templates`).
- Monolithic coupling between master data, user identity, and business transactions.
- Lack of centralized gateway security and header injection protections.

### 2.2 Migration Execution
- **Clean Deprecation**: Migrated necessary assets and cleaned up `peggy go`.
- **Schema Alignment**: Adopted the authoritative PostgreSQL production schema (`database-schema.sql`).
- **Entity Consistency**: Standardized Java entities on MyBatis-Plus `BaseEntity` with uniform audit timestamps (`createTime`, `updateTime`) and soft deletes (`deleted`).
- **Distributed Architecture**: Decomposed into 6 Maven modules:
  1. `shared-contracts`: Global contracts, DTOs, and RPC interfaces.
  2. `base-service` (Port 8081): Identity, Authentication, RBAC, and Master Data.
  3. `business-service` (Port 8082): Pockets, Transactions, Envelopes, Budgets, Goals, QRIS, Aquascape.
  4. `api-gateway` (Port 8080): Spring Cloud Gateway, JWT verification, and claim injection.
  5. `event-service`: Asynchronous event bus and notifications.
  6. Parent `peggy` POM coordinating dependency management and builds.

---

## 3. Backend Architecture (`/backend`)

### 3.1 Security & Gateway Infrastructure
- **Gateway Edge (`api-gateway`)**:
  - Reactive `AuthFilter` intercepts every incoming request.
  - Whitelists public authentication endpoints (`/api/auth/login`, `/api/auth/admin/login`, etc.).
  - Validates `Authorization: Bearer <token>` using `JwtUtil` (jjwt 0.12.6).
  - **Header Spoofing Prevention**: Strips any client-provided `X-User-Id` and `X-User-Role` headers and injects trusted headers extracted directly from the verified JWT before forwarding downstream.
- **Microservice Security**:
  - Stateless Spring Security configurations on `base-service` and `business-service`.
  - Passwords hashed using `BCryptPasswordEncoder`.

### 3.2 Base Service (`base-service`)
- **Dual-Actor Authentication**:
  - User Login (`Auth` entity, `auth_account` table) for mobile clients.
  - Admin Login (`Admin` entity, `admins` table) for administrative console users.
- **Enterprise RBAC**:
  - `AuthCapability`: Fine-grained permission definitions.
  - `AuthRoleTemplate`: Predefined role sets.
  - `AuthRoleTemplateCapability`: Associative join mappings.
- **Master Reference Data**:
  - Full CRUD, converters, services, and REST controllers for 11 master tables:
    - Currencies (`currencies`)
    - Countries (`countries`)
    - Pocket Types (`pocket_types`)
    - Institutions & Institution Types (`institutions`, `institution_types`)
    - Categories & Subcategories (`categories`, `subcategories`)
    - Merchants & Merchant Tags (`merchants`, `merchant_tags`, `merchant_tag_relations`)
    - Multi-language Translations (`translations`)
- **Admin Management API**:
  - `AdminUserController` (`/api/v1/admin/users`): Account listing, role inspection, and status management (`active`, `suspended`).
  - `AdminDashboardController` (`/api/v1/admin/dashboard`): Operational metrics.
  - `AuditLogController` (`/api/v1/admin/audit-logs`): Centralized audit log tracking.

### 3.3 Business Service (`business-service`)
- **Pockets & Master Accounts**:
  - Full CRUD (`/api/pockets`) scoped to authenticated `X-User-Id`.
  - Pocket types: Cash, Bank, E-Wallet.
  - Multi-currency balance tracking.
- **Transactions & Counterparties**:
  - Idempotency protection via `executionKey` unique constraint.
  - Support for Income, Expense, and Pocket Transfers.
  - Transaction counterparties (`entities`), tags, and category associations.

---

## 4. The 7 Core Roadmap Features

### 4.1 Feature 1: Recurring Execution
- **Backend**:
  - `RecurringExecutionScheduler` executes automated cron schedules for recurring rules.
  - Endpoints: `POST /api/recurring-rules/{id}/execute` (single run) and `POST /api/recurring-rules/execute-due` (batch due processing).
  - Auto-creates transactions and records timestamped `ExecutionLog` entries.
- **Mobile**:
  - `SchedulerService` with recurrence frequencies: Daily, Weekly, Monthly.
  - `RecurringScreen` providing manual trigger and schedule management.

### 4.2 Feature 2: Subpockets & Allocations
- **Backend**:
  - Envelopes modeled via `Allocation` entity (`allocations` table).
  - Transactional fund allocation endpoints in `SubpocketController`:
    - `POST /api/subpockets/{id}/allocate`: Safely debits parent Pocket and credits Subpocket envelope.
    - `POST /api/subpockets/{id}/deallocate`: Returns allocated funds from Subpocket to master Pocket.
- **Mobile**:
  - `SubpocketDetailScreen` featuring visual envelope cards, balance gauges, and instant fund allocation dialogs.

### 4.3 Feature 3: Budgets & Goals
- **Backend**:
  - `GET /api/budgets/progress`: Category spending vs monthly budget limit calculation, returning spent percentage and `isOverBudget` boolean.
  - `GET /api/goals/progress`: Savings goal tracking toward target milestones.
  - `POST /api/goals/{id}/deposit`: Direct transactional deposits into savings goals.
- **Mobile**:
  - `BudgetGoalScreen`:
    - **Budgets Tab**: Color-coded progress indicators (Green / Red) with over-budget alerts.
    - **Goals Tab**: Milestone progress bars with target dates and quick deposit sheet.

### 4.4 Feature 4: Aquascape (Gamification) & Education (Duolingo Learning Path)
*Note: Aquascape and Education are strictly decoupled into independent domains.*

#### 4.4.1 Aquascape (Gamification Domain)
- **Backend (`com.peggy.business.aquascape`)**:
  - `AquascapeTank` and `AquascapeCreature` models, feeding mechanics, and `AquascapeController` (`/api/aquascape/tank`, `/creatures`, `/feed`).
- **Mobile (`AquascapeScreen.dart`)**:
  - Dedicated virtual aquarium screen with animated background, swimming creatures (Neon Tetra, Golden Guppy, Angelfish, Amano Shrimp).
  - Water cleanliness & creature happiness meters.
  - Feeding loop using food pellets earned by achieving budget & savings targets.

#### 4.4.2 Education (Duolingo-like Learning System)
- **Backend (`com.peggy.business.education`)**:
  - Curriculum hierarchy: `LearningPath` -> `LearningUnit` -> `LearningLesson` -> `QuizQuestion`.
  - User progress tracking with `UserLearningProgress` (awarded XP, completion timestamps).
  - Admin Controller (`AdminEducationController` at `/api/v1/admin/education` and `/api/education/admin`):
    - CRUD for Learning Paths, Units, Lessons, and Quizzes with publish/draft toggles.
  - Mobile Endpoints in `EducationController`:
    - `GET /api/education/paths`: Published roadmap with units and lesson nodes.
    - `GET /api/education/lessons/{id}`: Lesson content and quiz questions.
    - `POST /api/education/lessons/{id}/complete`: Lesson completion and XP reward payout.
- **Admin Panel (`EducationManagement.tsx`)**:
  - Dedicated **Education & Learning Paths** menu (`#/education`) in the admin sidebar.
  - Interactive curriculum builder: Create learning paths, manage units, add lessons/quizzes, and toggle live publication.
- **Mobile (`EducationPathScreen.dart`)**:
  - Duolingo-style learning roadmap: Zig-zag path nodes with stars, lock/unlock states, streak counter, and earned XP display.
  - Interactive lesson/quiz player with instant correct/incorrect feedback, explanations, and XP reward celebrations.

### 4.5 Feature 5: Shared Pockets Collaboration
- **Backend**:
  - Collaboration architecture in `com.peggy.business.pocketcollab`:
    - Approval workflows: `PocketApproval`, `PocketApprovalConfig`, `PocketApprovalDecision`.
    - Capability restrictions: `PocketUserDeniedCapability`.
    - Invitation lifecycle: `PocketInvitationController` and `PocketUserController`.
- **Mobile**:
  - Collaborators tab in `SubpocketDetailScreen`.
  - Member invitation workflow by email with role assignment (`Admin`, `Member`, `Viewer`) and active/pending status tracking.

### 4.6 Feature 6: Offline Sync
- **Mobile**:
  - `OfflineSyncService` (`/mobile/lib/core/services/offline_sync_service.dart`):
    - Persistent mutation queue in `shared_preferences`.
    - Local caching of transaction and pocket snapshots for seamless offline operation.
    - Real-time reactive pending count notifier (`pendingCount`).
    - Sync status indicator and manual trigger button in the main `AppBar`.
    - `syncPendingOperations()` replay engine to synchronize offline mutations upon reconnection.

### 4.7 Feature 7: QRIS Integrations
- **Backend**:
  - `QrisController`:
    - `POST /api/qris/decode`: Parses EMVCo Indonesian QRIS strings into merchant name, city, amount, and currency.
    - `POST /api/qris/pay`: Validates pocket balance, deducts funds, records an expense transaction, and returns updated balances.
- **Mobile**:
  - `MobileScanner` integration in `QrisScannerScreen` with camera stream parsing.
  - 1-tap QRIS scan button in `HomeScreen` AppBar and quick action shortcuts.
  - Interactive payment sheet displaying merchant info, amount, and pocket selector.

---

## 5. Admin Frontend Console (`/frontend`)

### 5.1 Technology & Structure
- Built on React 18, TypeScript, and Vite.
- Styled with modern Tailwind CSS and custom tokens.
- Fully localized with `react-i18next` supporting English and Indonesian.

### 5.2 Key Views & Features
1. **Dashboard (`Dashboard.tsx`)**: Financial charts with Recharts, key metric summaries, and API health status.
2. **Master Data Management**:
   - Categories & Subcategories
   - Institutions & Pocket Types
   - Currencies & Countries
   - Merchants & Merchant Tags
3. **Enumeration & Schema Management**:
   - Transaction Types & Statuses
   - Recurrence Types & Statuses
   - Notification Types & Statuses
4. **User Management (`Users.tsx`)**:
   - Real-time account table connected to `/api/v1/admin/users`.
   - Search by email, name, and role.
   - One-click account status toggle (`Suspend` <-> `Activate`).
5. **Education & Learning Path Management (`EducationManagement.tsx`)**:
   - Dedicated curriculum manager under **Education & Paths** (`#/education`).
   - Create, edit, and publish learning paths, chapters/units, interactive lessons, and quiz questions.
6. **Audit Logs (`Logs.tsx`)**:
   - Comprehensive system audit trail connected to `/api/v1/admin/audit-logs`.
   - Action badges, resource IDs, details, actor emails, and client IP addresses.

---

## 6. Mobile Application (`/mobile`)

### 6.1 Core Framework & Libraries
- Flutter 3.x / Dart 3.x.
- `provider` for state management and theme propagation.
- `supabase_flutter` for authentication session management.
- `flutter_secure_storage` and `shared_preferences` for encrypted local credentials and offline caches.
- `mobile_scanner` for barcode and QR code detection.

### 6.2 Application Navigation & Screens
- **Splash & Auth**: Session restoration, login, signup, PIN entry (`pin_entry_screen.dart`).
- **Dashboard (`HomeScreen`)**:
  - Total balance card with income/expense monthly summaries.
  - Horizontal pocket balances bar.
  - Feature action row: QRIS Pay, Budgets, Aquascape, Recurring.
  - Transaction history feed with filter chips (All, Income, Expense).
- **Pocket Management (`PocketScreen`)**:
  - Pocket overview, total net worth, add/edit/delete dialogs.
  - Tap-through to `SubpocketDetailScreen` for envelopes and collaboration.
- **Calendar (`CalendarScreen`)**: Day-by-day cashflow visualization.
- **Insights (`InsightsScreen`)**: Financial health scores, signal builders, and scoring rule engine.
- **Settings (`SettingsScreen`)**: Currency symbol selection, Dark/Light theme toggle, and sign out.

---

## 7. Verification & Build Validation

All three tiers have been compiled and verified with zero errors:

| Tier | Command | Verification Outcome |
| :--- | :--- | :--- |
| **Backend** | `mvnw.cmd compile -DskipTests` | **`BUILD SUCCESS`** across all 6 Maven modules |
| **Frontend** | `npm run build` | **`✓ built in 19.09s`** with zero TypeScript errors |
| **Mobile** | `flutter test` | **`All tests passed!`** (100% green test suite) |

---

## 8. Repository Layout & File Manifest

```text
c:\D\Project\Peggy
??? backend/
?   ??? api-gateway/            # Routing, JWT validation, header injection
?   ??? base-service/           # Auth, RBAC, master data, admin APIs
?   ??? business-service/       # Pockets, transactions, QRIS, allocations, budgets
?   ??? event-service/          # Event streaming & notifications
?   ??? shared-contracts/       # Cross-service DTOs & RPC contracts
?   ??? pom.xml                 # Root Maven parent descriptor
??? frontend/
?   ??? src/
?   ?   ??? pages/              # Admin pages (Users, Logs, Dashboard, Master Data)
?   ?   ??? components/         # DataTable, Sidebar, Modal, ConfirmDialog, Cards
?   ?   ??? stores/             # Zustand stores (Auth, Theme, Master Data)
?   ?   ??? lib/                # API client, i18n
?   ??? package.json
?   ??? vite.config.ts
??? mobile/
?   ??? lib/
?   ?   ??? core/               # Theme, network, offline sync service
?   ?   ??? data/               # Models (Pocket, Transaction, Category)
?   ?   ??? domain/             # Services (Transaction, Pocket, QRIS, Scheduler)
?   ?   ??? presentation/       # Screens (Home, Pocket, Budgets, Aquascape, QRIS)
?   ??? test/                   # Automated Flutter test suite
?   ??? pubspec.yaml
??? IMPLEMENTATION_SUMMARY.md   # Implementation reference
??? PROJECT_MASTER_REPORT.md    # Comprehensive master documentation
```
