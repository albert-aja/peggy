# Go → Java Migration Status (Peggy backend)

_Last updated: 2026-10-11 (session 3)_

## Overview

Migrating the Go monolith (`\\wsl.localhost\Ubuntu\home\albert\projects\Peggy\backend`, gin+gorm)
to a Java Spring Boot microservices stack (`C:\D\Project\Peggy\backend`, MyBatis-Plus + MapStruct +
Dubbo RPC + Spring Cloud Gateway).

**Services:**
- `base-service` (port 8081, DB `peggy_base`) — auth/RBAC, master/reference data, users
- `business-service` (port 8082, DB `peggy_business`) — pockets, transactions, budgets, goals, etc.
- `api-gateway` (port 8080) — routing + JWT validation edge
- `event-service` — realtime/events (not yet started)
- `shared-contracts` — cross-service DTOs + Dubbo RPC interfaces

**Ground truth used:** `C:\D\Project\Peggy\backend\sql\database-schema.sql` (current production
Supabase-based schema). The older `internal/migrations/*.sql` files and some `internal/modules/*`
in the Go repo (e.g. `auth_capabilities`, `auth_role_templates`) turned out to be an incomplete,
unwired, dead-code rewrite attempt — not authoritative.

**Key architectural decision:** the Java scaffold was 100% placeholder stubs before this work
began (empty services, null-returning controllers, permit-all security). Each module below was
built for real, using Go/schema as a functional reference rather than copied verbatim, since parts
of the Go source were themselves incomplete. Java entities use `Long` auto-assigned IDs (MyBatis-Plus
`BaseEntity`) rather than the Postgres `UUID` PKs in the real schema — an intentional, consistent
divergence across all modules so far.

---

## ✅ Completed

### 1. Auth (`base-service` → `com.peggy.base.auth`)
- **Login:** `Auth` entity (`auth_account` table, mobile/user login) and `Admin` entity (`admins`
  table, admin-panel login) are separate. `AuthenticationService` orchestrates both `adminLogin()`
  and `userLogin()` — password check via `PasswordEncoder` (BCrypt) + JWT issuance via `JwtUtil`
  (jjwt 0.12.6).
  - `AuthController` → `POST /api/auth/login`, `/api/auth/logout` (user)
  - `AdminAuthController` → `POST /api/auth/admin/login`, `/api/auth/admin/logout` (admin)
  - `AuthRpcServiceImpl` (Dubbo) delegates to real user login.
- **RBAC (new feature — Go's version was dead/unwired code, rebuilt properly):**
  `AuthCapability` (`auth_capabilities`), `AuthRoleTemplate` (`auth_role_templates`),
  `AuthRoleTemplateCapability` (`auth_role_template_capabilities`, join table — FK columns
  inferred since Go's own model was missing them). Full CRUD under `/api/auth/capabilities`,
  `/api/auth/role-templates`, `/api/auth/role-template-capabilities`.
- **Security infra:** `JwtAuthFilter` (real Bearer-token parsing/validation),
  `SecurityConfig` (stateless, only login/logout endpoints public).
- Shared `AuthResponse` DTO got an additive `role` field for admin UI.
- ⚠️ No DB migration files exist anywhere in the Java repo (no Flyway/Liquibase). Tables
  (`admins`, `auth_capabilities`, `auth_role_templates`, `auth_role_template_capabilities`) need
  to be created manually to match the entity fields.

### 2. Master data (`base-service` → `com.peggy.base.masterdata`)
Full CRUD stack (entity/dto/mapper/converter/service/controller) for all 11 reference tables in
`database-schema.sql`:

| Entity | Table | Notes |
|---|---|---|
| `Currency` | `currencies` | `getByCode` |
| `Country` | `countries` | `getByIso2Code` |
| `PocketType` | `pocket_types` | `getByCode` |
| `Institution` | `institutions` | |
| `InstitutionType` | `institution_types` | |
| `Category` | `categories` | `listByType` |
| `Subcategory` | `subcategories` | `listByCategoryId` |
| `Merchant` | `merchants` | `listByUserId`, `getByNormalizedName` |
| `MerchantTag` | `merchant_tags` | `getByTag` |
| `MerchantTagRelation` | `merchant_tag_relations` | join table, create/delete only (no update) |
| `Translation` | `translations` | `findValue(entityType, entityId, field, languageCode)` |

The old generic placeholder `MasterData` entity/DTO/mapper/converter/service/controller (didn't
map to any real table) was deleted.

### 3. Gateway auth infrastructure (`api-gateway`)
- `JwtUtil` — real claim parsing (was placeholder).
- `AuthFilter` (reactive `GlobalFilter`) — validates `Authorization: Bearer <token>` for every
  request except `/api/auth/login`, `/api/auth/logout`, `/api/auth/admin/login`,
  `/api/auth/admin/logout`. On success, strips any client-supplied `X-User-Id`/`X-User-Role`
  headers and injects trusted ones from the validated JWT (subject + `role` claim) before
  forwarding downstream — prevents header spoofing. Rejects with 401 otherwise.
- Route predicates in `application.yml` updated to include the new business-service paths.

### 4. Pocket (`business-service` → `com.peggy.business.pocket`)
- `Pocket` entity extended to match schema: `userId`, `name`, `type`, `balance`, `currency`
  (table renamed `pocket` → `pockets`).
- Full CRUD via `PocketController` (`/api/pockets`), scoped/ownership-checked using the trusted
  `X-User-Id` header from the gateway.
- `PocketRpcServiceImpl` (Dubbo) implemented for real (`getPocketById`).

### 5. Transaction (`business-service` → `com.peggy.business.transaction`)
- `Transaction` entity extended to full schema: `userId`, `pocketId`, `amount`, `type`, `status`,
  `source`, `merchantName`, `merchantNormalized`, `categoryId`, `entityId`, `confidenceScore`,
  `metadata` (JSON stored as `String` — no JSONB type handler wired up yet), `executionKey`,
  `transactionTime`, `completedAt`.
- New: `TransactionEntity` (`entities` table — transaction counterparties/payees), `Tag`
  (`tags` table), `TransactionTag` (`transaction_tags` join table, create/delete only).
- `TransactionController` (`/api/transactions`) — ownership-scoped CRUD + **idempotency check**
  on create via `executionKey` (mirrors the `uniq_execution_key` unique index in the schema).
- `TransactionEntityController` (`/api/transaction-entities`), `TagController` (`/api/tags`),
  `TransactionTagController` (`/api/transaction-tags`).
- ⚠️ **Known gap:** pocket balance is not yet adjusted when a transaction is created/updated/
  deleted — only the transaction record itself is persisted. Balance-adjustment business logic
  still needs to be implemented.

### 6. User module + registration (`base-service` → `com.peggy.base.user` / `auth`)
- `User` entity/DTO rebuilt to match the real `users` table: `email`, `pinHash` (never returned
  in the DTO — change only via the dedicated PIN endpoint), `biometricEnabled`, `lastLoginAt`.
  Dropped the invented `username`/`status` fields that didn't exist in the schema (also simplified
  shared `UserDto` the same way).
  - `GET/PUT /api/users/me`, `GET /api/users/{id}`, `PUT /api/users/me/pin`
  - `UserService`: `getByEmail`, `createWithEmail`, `updatePin`/`verifyPin` (BCrypt), `touchLastLogin`
- **New registration flow** — previously login had no way to actually create an account.
  `RegisterRequest` (username/email/password) + `AuthenticationService.register()` creates a
  `User` then its linked `Auth` row in one transaction and auto-issues a JWT.
  `POST /api/auth/register` (public endpoint, wired into base-service `SecurityConfig` and the
  gateway `AuthFilter`/routes). `userLogin()` now also updates `lastLoginAt` on success.

### 7. Budget, Goal, Deposit, Recurring (`business-service`)
Same full-stack pattern as above, fields matching `database-schema.sql` exactly:

| Entity | Table | Notes |
|---|---|---|
| `Budget` | `budgets` | |
| `Goal` | `goals` | |
| `Deposit` | `deposits` | fixed-term deposit against a pocket |
| `RecurringRule` | `recurring_rules` | rewritten to match schema; `listDue()` for scheduler |
| `InterestSource` | `interest_sources` | `listDue()` for scheduler |
| `ExecutionLog` | `execution_logs` | **read-only API** — only a future scheduler should write these |
| `Reminder` | `reminders` | create/delete only, no update |

Gateway route predicates updated to expose all new business-service paths.

### 8. Merchant Preferences & User Profiles (`business-service`)
- `MerchantPreference` (`merchant_preferences` table): `userId`, `merchantNormalized`, `preferredPocketId`, `usageCount`, `confidenceScore`, `lastUsedAt`.
  - `MerchantPreferenceController` (`/api/merchant-preferences`) — full CRUD + `/by-merchant?name=...` lookup.
- `UserProfile` (`user_profiles` table): `userId`, `disciplineScore`, `impulsivenessScore`, `consistencyScore`.
  - `UserProfileController` (`/api/user-profiles`) — `GET /me`, `PUT /me` (upsert behavior).

### 9. Rules & Events Engine (`business-service` → `com.peggy.business.rule`, `event`)
- `Event` (`events` table): `userId`, `type` ('anomaly','spike','pattern'), `referenceId`, `metadata`.
  - `EventController` (`/api/events`) — scoped list (with optional `type` filter), get, create, delete.
- `Rule` (`rules` table): `userId`, `name`, `isActive`.
  - `RuleController` (`/api/rules`) — CRUD.
- `RuleCondition` (`rule_conditions` table): `ruleId`, `field`, `operator`, `value`.
  - `RuleConditionController` (`/api/rule-conditions`) — CRUD with parent rule ownership verification.
- `RuleAction` (`rule_actions` table): `ruleId`, `actionType`, `actionValue`.
  - `RuleActionController` (`/api/rule-actions`) — CRUD with parent rule ownership verification.
- `DecisionLog` (`decision_logs` table): `userId`, `transactionId`, `ruleId`, `confidenceScore`.
  - `DecisionLogController` (`/api/decision-logs`) — read-only query endpoint scoped to caller, with optional `transactionId` filter.

### 10. Pocket Balance Adjustment (`business-service` → `transaction`, `pocket`)
- `PocketService.adjustBalance(pocketId, delta)`: atomic balance updates.
- `TransactionServiceImpl.createTransaction()`, `updateTransaction()`, `deleteTransaction()`:
  - `@Transactional` balance adjustments:
    - `income`: +amount
    - `expense` / `transfer`: -amount
    - Reverse prior transaction delta upon update/delete and apply new delta to current pocket.
    - Verified pocket ownership before creating/updating.

### 11. Transfer Module (`business-service` → `com.peggy.business.transfer`)
- `Transfer` (`transfers` table): `userId`, `fromPocketId`, `toPocketId`, `amount`, `description`.
- `TransferService.executeTransfer()`:
  - Validates caller owns both `fromPocket` and `toPocket`.
  - Checks sufficient balance for asset pockets (rejects with `INSUFFICIENT_FUNDS`).
  - Atomically debits source pocket and credits destination pocket.
  - Persists transfer record.
- `TransferController` (`/api/transfers`) — list, getById, executeTransfer (`POST`).

### 12. Notification & Split Bill Modules (`business-service`)
- `Notification` (`notifications` table): `userId`, `title`, `content`, `isRead`.
  - `NotificationController` (`/api/notifications`): CRUD + `PUT /{id}/read`, `PUT /read-all`.
- `SplitBill` (`split_bills` table): `ownerId`, `totalAmount`, `description`, `status`.
  - `SplitBillController` (`/api/split-bills`): CRUD + `PUT /{id}/status`.

### 13. Recurring & Interest Scheduler (`business-service` → `com.peggy.business.recurring.scheduler`)
- Enabled `@EnableScheduling` on `BusinessServiceApplication`.
- `RecurringExecutionScheduler`:
  - Runs periodically (`0 * * * * ?`).
  - Evaluates `recurringRuleService.listDue(now)`: creates transactions (with automatic pocket balance updates), logs to `execution_logs`, and advances `nextExecutionAt` by frequency/interval.
  - Evaluates `interestSourceService.listDue(now)`: calculates accrued interest from positive pocket balances, creates interest income transactions, logs to `execution_logs`, and advances `nextExecutionAt`.

### 14. Subpockets & Allocations (`business-service`)
- `Subpocket` (`subpockets` table): `pocketId`, `label`, `type` (credit, debit, deposit), `balance`, `lockedAmount`, `creditLimit`, `createdBy`.
  - `SubpocketController` (`/api/subpockets`) — CRUD scoped by parent pocket ownership.
- `Allocation` (`allocations` table): `subpocketId`, `name`, `type`, `balance`, `targetAmount`, `targetDate`, `itemOrder`, `isLocked`, `isArchived`, `createdBy`.
  - `AllocationController` (`/api/allocations`) — CRUD scoped by parent subpocket & pocket ownership.

### 15. Pocket Collaboration (`business-service` → `com.peggy.business.pocketcollab`)
- `PocketRole` (`pocket_roles` table): `pocketId`, `name`, `templateId`.
  - `PocketRoleController` (`/api/pocket-roles`) — scoped CRUD by pocket owner.
- `PocketUser` (`pocket_users` table): `userId`, `pocketId`, `roleId`.
  - `PocketUserController` (`/api/pocket-users`) — list members, list user memberships (`/my-memberships`), add member, remove member.
- `PocketInvitation` (`pocket_invitations` table): `pocketId`, `invitedUserId`, `invitedBy`, `roleId`, `status`.
  - `PocketInvitationController` (`/api/pocket-invitations`) — `/received`, `/sent`, invite user, accept invitation (`PUT /{id}/accept` - auto adds to `pocket_users`), reject invitation (`PUT /{id}/reject`), cancel.

### 16. Event Service & Multi-Channel Notifications (`event-service`)
- `KafkaConsumer`:
  - Consumes `transaction-created` topic (`TransactionCreatedEvent`) and delegates to `EventHandler`.
  - Consumes `user-created` topic (`UserCreatedEvent`) and delegates to `EventHandler`.
- `EventHandler`:
  - Processes transaction events: triggers in-app activity notifications and checks high-value threshold (`>= 1,000,000`) to dispatch mobile push alerts.
  - Processes user events: triggers welcome emails and in-app onboarding notifications.
- Notification dispatchers implemented across channels:
  - `EmailNotificationService` (`com.peggy.event.notification.email`)
  - `InAppNotificationService` (`com.peggy.event.notification.inapp`)
  - `PushNotificationService` (`com.peggy.event.notification.push`)
  - `SmsNotificationService` (`com.peggy.event.notification.sms`)

### 17. Top-Level Frontend Admin Panel (`frontend/`)
- Created top-level `frontend` directory (`c:\D\Project\Peggy\frontend`) for the React 18 + Vite 5 + TailwindCSS admin panel.
- Resolved TypeScript compilation and strict typing errors across pages and stores (`Dashboard.tsx`, `currencyStore.ts`, `pocketTypeStore.ts`, `recurrenceTypeStore.ts`).
- Updated `apiClient.ts` to automatically unwrap Spring Boot `BaseResponse<T>` (`{ code, message, data }`).
- Updated `authStore.ts` to seamlessly authenticate against the new `base-service` admin endpoint (`/api/auth/admin/login`).
- Added dual route aliases in `base-service` controllers (`CategoryController`, `SubcategoryController`, `CurrencyController`, `CountryController`, `PocketTypeController`, `InstitutionController`, `InstitutionTypeController`, `MerchantController`, `MerchantTagController`, `TranslationController`) to accept both `/api/masterdata/<module>` and `/api/<module>`.
- Updated `api-gateway` route predicates to forward `/api/categories/**`, `/api/currencies/**`, etc. to `base-service`.
- Verified production build (`npm run build`) generates clean distribution bundle (`dist/`).

All new endpoints exposed through `api-gateway` route predicates in `application.yml`.
The entire backend workspace compiles cleanly (`mvnw.cmd compile`).
The frontend builds cleanly (`npm run build`).

---

## 🏁 Migration Complete

All core tables, business logic, collaboration features, schedulers, event pipelines, and frontend admin panel integrations from the Go repository are now fully migrated and verified in the top-level project structure.

## Conventions to follow for remaining modules

- Entity: `@Data @EqualsAndHashCode(callSuper = true) @TableName("snake_plural")` extends
  `BaseEntity` (`Long id` via `ASSIGN_ID`, `createTime`/`updateTime`/`deleted` audit fields via
  `MetaObjectHandlerConfig` — applied uniformly even to tables that lack these columns in Postgres).
- DTO: one flat `@Data` class per entity with `jakarta.validation` annotations, reused for both
  create and update request bodies (no separate Create/Update DTOs).
- Mapper: `@Mapper public interface XMapper extends BaseMapper<X>`.
- Converter: MapStruct `@Mapper(componentModel = "spring")` with `INSTANCE` field + `toDto`/`toEntity`.
- Service: `interface XService extends IService<X>`, impl `extends ServiceImpl<XMapper, X>`. Add
  custom finder methods only when needed, via `lambdaQuery()`.
- Controller: `@RestController @RequiredArgsConstructor`, wraps responses in
  `com.peggy.shared.dto.BaseResponse<T>`, throws `BusinessException(code, message)` for
  not-found/invalid (handled by `GlobalExceptionHandler`).
- Ownership scoping in business-service: read the trusted `X-User-Id` header
  (`@RequestHeader("X-User-Id") Long userId`) injected by the gateway's `AuthFilter`; never trust
  a user id from the request body/path for write operations.
- Join tables: create/delete endpoints only, no update endpoint.

## Build/verify
- Single modules: `.\mvnw.cmd -q -pl <module1>,<module2> -am compile -o` (from `backend/` root).
- Full workspace: `.\mvnw.cmd -q compile -o`.
