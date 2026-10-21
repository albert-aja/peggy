# Peggy Backend Agent Context

## 1. Purpose

Build Peggy's **foundational backend architecture**, not the entire financial product.

Create one secure, maintainable, runnable Spring Boot application that proves authentication, authorization, persistence, user isolation, basic administration, auditing, and Pocket CRUD work end to end. Future financial intelligence must be able to build on this foundation without requiring a rewrite.

## 2. Authoritative Stack

- Java 21.
- Spring Boot.
- Spring Security.
- MyBatis-Plus.
- PostgreSQL hosted by Supabase.
- Flyway migrations.
- OpenAPI / Swagger UI.
- JUnit 5 and Spring testing utilities.
- REST and JSON over HTTPS.

Do not use JPA, Hibernate, H2, or a second ORM.

Supabase provides PostgreSQL and preferably identity through Supabase Auth. Spring Boot remains the application boundary and must verify tokens, derive identity, enforce authorization, validate input, and own business rules.

Do not introduce Redis, RabbitMQ, Kafka, forecasting services, or LLM integrations for the foundation. Keep extension boundaries where useful, but avoid speculative infrastructure.

## 3. Scope Boundary

### Implement now

- Configuration and environment profiles.
- PostgreSQL connectivity.
- Safe Flyway migrations.
- Supabase access-token verification.
- Server-side user and admin authorization.
- User-profile fetch and update.
- Basic Pocket create, list, view, update, and archive.
- Cross-user isolation.
- Admin dashboard foundation, user list, and basic user detail.
- Basic audit logging.
- Validation, pagination, logging, and consistent error responses.
- OpenAPI documentation.
- Meaningful automated tests.

### Do not implement now

Do not build the final ledger, balance engine, Subpockets, Allocations, transaction processing, recurring execution, credit-card statements, deposits, budgets, goals, shared-finance workflows, notifications, analytics, forecasting, scoring, AI, education, or gamification.

Do not invent accounting rules to make placeholders appear complete. Document extension points instead.

## 4. Deployment and Trust Boundary

```text
Flutter Mobile ─┐
                ├─ HTTPS / REST / JSON ─> Spring Boot ─> PostgreSQL
React Admin ────┘
```

Neither frontend may connect directly to PostgreSQL. The backend owns:

- Authentication verification.
- Acting-user derivation.
- Authorization.
- Record ownership.
- Validation.
- Business rules.
- Audit decisions.
- Public API contracts.

Never authorize using a client-provided user ID. Derive the acting identity from the verified access token.

## 5. Repository and Package Structure

```text
peggy/
├── apps/mobile/
├── apps/admin/
├── backend/
│   ├── pom.xml
│   └── src/
├── database/
│   ├── migrations/
│   ├── seeds/
│   └── README.md
├── docs/
│   ├── ARCHITECTURE.md
│   ├── DATABASE.md
│   ├── API_CONVENTIONS.md
│   ├── AUTHENTICATION.md
│   ├── DEVELOPMENT.md
│   └── DECISIONS.md
├── .env.example
├── README.md
└── AGENTS.md
```

Start as one deployable modular monolith:

```text
backend/src/main/java/com/peggy/
├── PeggyApplication.java
├── config/
├── common/
│   ├── exception/
│   ├── response/
│   ├── validation/
│   └── security/
├── identity/
├── user/
├── pocket/
├── transaction/     # documentation/placeholder only if useful
├── admin/
└── audit/
```

A business module may use:

```text
pocket/
├── controller/
├── service/
├── mapper/
├── entity/
└── dto/
```

Separate controllers, DTOs, business services, MyBatis mappers, and persistence entities. Do not expose entities as API contracts. Do not add interfaces or generic abstractions merely to imitate layering.

## 6. Authentication and Authorization

Use one identity strategy end to end. Prefer Supabase Auth.

- Verify token signature, issuer, audience, expiry, and other required claims according to the configured Supabase project.
- Derive the authenticated subject from the verified token.
- Link `user_profiles` to the Supabase Auth user UUID.
- Explicitly grant and verify administrator access server-side.
- Return 401 for absent/invalid authentication and 403 for authenticated users lacking permission.
- Never create a parallel username/password identity system alongside Supabase Auth.
- Never expose or log access tokens, passwords, service-role keys, or database credentials.
- If credentials are unavailable, implement the real integration structure, document missing configuration, and identify what could not be verified. Do not substitute fake production authentication.

## 7. Initial Database Foundation

Before changing a database, inspect the existing Supabase schema and migration history. Never reset, drop, truncate, or overwrite existing data merely to make generated code work.

Minimum application tables:

- `user_profiles`: Peggy profile/preferences linked to Supabase Auth identity.
- `pockets`: basic financial-account records owned by a user.
- `admin_roles`: administrative roles if required by the chosen authorization model.
- `user_admin_roles`: explicit admin assignments.
- `audit_logs`: relevant administrative and account-management events.

Database conventions:

- UUID primary identifiers.
- Foreign keys, check constraints, uniqueness rules, and appropriate indexes.
- `TIMESTAMPTZ` for timestamps.
- `NUMERIC`, never floating-point, for financial amounts.
- Explicit Flyway migration files.
- Safe sequential migrations.
- Rollback guidance where feasible.
- Soft archive/deletion where integrity or traceability requires preservation.
- Ownership and admin permissions enforced in the backend.

The initial Pocket model is only a foundation. Do not lock the future accounting system into a mutable balance field. Before real transactions are implemented, formally define the interaction among Pocket, Subpocket, Allocation, ledger entries, cached balances, and reconciliation.

## 8. API Conventions

Use versioned REST endpoints such as:

```text
/api/v1/profile
/api/v1/pockets
/api/v1/admin/dashboard
/api/v1/admin/users
/api/v1/admin/audit-logs
```

Define and document:

- Resource naming.
- Request and response DTOs.
- Pagination parameters and envelopes.
- Sorting/filtering rules.
- Validation errors.
- Error codes and correlation/request IDs where appropriate.
- HTTP status behavior.
- Archive semantics.

OpenAPI must match implemented behavior. Do not document endpoints that do not exist.

## 9. Required Foundation Workflows

### Authentication

A real user session can call a protected endpoint. Missing, malformed, invalid, or expired tokens are rejected.

### User profile

The authenticated user can fetch and update allowed profile fields. The user identity comes from the security context, not a request-supplied owner ID.

### Pocket CRUD

An authenticated user can:

- Create a basic Pocket.
- List only their Pockets.
- View only their Pocket.
- Update allowed Pocket fields.
- Archive a Pocket with an auditable state change.

Do not allow one user to infer, read, update, or archive another user's records.

### Administration

An explicitly authorized administrator can:

- Access the basic dashboard API.
- List users with pagination and supported filters.
- View basic user details.
- Read permitted audit entries.

Ordinary users must receive a backend denial even if they manually call the endpoint.

## 10. Validation, Errors, and Logging

- Validate all request bodies, parameters, and supported sort/filter values.
- Use parameterized MyBatis access.
- Keep business rules out of controllers.
- Return a consistent error envelope without stack traces, SQL details, or secrets.
- Distinguish validation, authentication, authorization, not-found, conflict, and unexpected failures.
- Log useful operational context without sensitive identity or financial payload leakage.
- Add request correlation where practical.
- Audit sensitive administrative actions and important account-management changes.

## 11. Core Product Invariants for Future Work

These rules are authoritative when future modules are implemented:

1. A Pocket is an actual financial account or position.
2. A Subpocket is optional logical structure, not a separate account.
3. An Allocation represents the purpose of money and is not necessarily a transaction category.
4. Transfers do not count as income or expense.
5. Credit-card purchases increase liability.
6. Credit-card repayment reduces liability and is not a new expense.
7. Pocket state must remain reconcilable with transaction history.
8. Shared money must not automatically be counted as each member's personal wealth.
9. Actual, expected/scheduled, and predicted transactions are distinct.
10. Administrative changes must be auditable.
11. Deletion must preserve accounting integrity.
12. Financial calculations must be deterministic.
13. AI explains structured data; it is not the calculation engine and cannot directly modify financial records without deterministic validation.

The dependency direction is:

```text
Authentication
  ↓
Financial Accounts
  ↓
Transactions
  ↓
Financial State
  ↓
Analytics
  ↓
Forecasting
  ↓
AI Explanation
  ↓
Advice
```

## 12. Future Domain Boundaries

Preserve conceptual boundaries for:

- Identity and users.
- Pockets, Subpockets, and Allocations.
- Transactions, transfers, and balance adjustments.
- Recurring schedules and executed occurrences.
- Credit accounts, statements, and payments.
- Deposit accounts, products, and maturity.
- Budgets and goals.
- Shared Pockets, ownership, roles, capabilities, invitations, approvals, and audit.
- Analytics, net worth, and cash flow.
- Forecasting and anomaly detection.
- AI insights, recommendations, assistant, feedback, and scoring.
- Notifications.
- Education and gamification.
- Administration, configuration, feature flags, and reports.

Do not create empty packages for every future idea unless they clarify a genuine dependency boundary.

## 13. Future Event and Intelligence Compatibility

Future financial operations should be able to publish domain events through an abstraction, for example `TransactionCreated`, `TransactionUpdated`, `TransactionDeleted`, `PocketCreated`, `BalanceAdjusted`, `DepositMatured`, and `GoalUpdated`. An in-process publisher is sufficient initially. Kafka is not an MVP requirement.

The later intelligence flow is:

```text
Transaction
→ Pattern Detection
→ Event
→ Rule Engine
→ Context Builder
→ Decision Engine
→ Message Engine
→ Health Score
→ Logs and Feedback
```

Future intelligence contracts include:

- Detection events with type, category, amount, metrics, confidence, baseline state, necessity, and timestamp.
- DB-driven rules with conditions, modifiers, action, priority, and a maximum action stack.
- Context containing adjusted confidence, tolerance, strictness, user type, stability, anomaly level, and timing.
- Decision output containing actions, message group/tone, and explainable score impact.
- Feedback such as normal, temporary, or unexpected behavior.
- Message variants with gentle, neutral, and strict tones.

Future priority order:

1. Critical.
2. Protective/fairness.
3. Contextual.
4. Default insight.
5. Optional information.

The intelligence system is a behavior-aware guidance system, not a full financial adviser, investment predictor, or life-planning engine. For the current foundation, document this boundary only; do not implement it.

## 14. Future Background Processing

Later jobs may support recurring transactions, reminders, notifications, deposit maturity, aggregation, forecasts, and AI insights. When implemented, they must support idempotency, execution records, retries, and a clear distinction between scheduled intent and executed financial records.

Do not add job infrastructure now unless required for an implemented foundation workflow.

## 15. Security and Test Requirements

At minimum, test:

- Valid token access.
- Missing, invalid, and expired token rejection.
- Ordinary-user denial from admin endpoints.
- Cross-user Pocket read/update/archive denial.
- DTO validation.
- Pocket persistence and archive behavior.
- Pagination behavior.
- Audit creation for implemented sensitive actions.
- Consistent error mapping.
- Flyway migration compatibility with PostgreSQL.

Do not use H2 to simulate PostgreSQL behavior. Use a documented PostgreSQL-compatible integration-test strategy when integration testing is available.

## 16. Environment and Documentation

Provide placeholder-only configuration documentation for items such as:

```dotenv
SPRING_DATASOURCE_URL=
SPRING_DATASOURCE_USERNAME=
SPRING_DATASOURCE_PASSWORD=
SUPABASE_URL=
SUPABASE_JWT_ISSUER=
SUPABASE_JWT_AUDIENCE=
```

Use the exact names selected by the implementation and document them. Keep secrets out of source control.

Required documentation:

- Architecture.
- Authentication flow.
- Database and migration conventions.
- API conventions.
- Environment variables.
- Local development and production guidance.
- Build, run, migrate, and test commands.
- Significant architectural decisions.

## 17. Working Method

1. Inspect the repository and existing database state.
2. Identify human-supplied configuration.
3. Propose a short plan.
4. Scaffold the modular monolith.
5. Configure PostgreSQL and safe migrations.
6. Implement token verification and authorization.
7. Implement profiles and Pocket CRUD.
8. Implement foundational admin APIs and auditing.
9. Add OpenAPI, tests, and documentation.
10. Execute builds, tests, and migrations where permitted.
11. Fix failures before proceeding when practical.
12. Report verified results without exaggeration.

Never overwrite existing work or destructive-reset a database without understanding the consequences.

## 18. Definition of Done

The backend foundation is complete only when:

- It builds on Java 21.
- It connects to the intended PostgreSQL environment.
- Flyway migrations apply safely and in order.
- A real authenticated request reaches protected APIs.
- Invalid authentication is rejected.
- Profile and Pocket CRUD persist.
- Cross-user access is denied.
- Admin endpoints enforce server-side authorization.
- OpenAPI matches implemented endpoints.
- Relevant tests pass and commands/results are documented.
- Remaining configuration and unimplemented modules are explicit.

## 19. Agent Completion Report

Report:

1. Repository and module structure.
2. Implemented functionality.
3. Architectural decisions.
4. Database changes.
5. Files created or modified.
6. Required environment variables.
7. Commands used to build, run, migrate, and test.
8. Tests actually executed and exact results.
9. Known limitations.
10. Recommended next tasks.

The goal is a reliable financial-system foundation, not broad but unverified feature coverage.
