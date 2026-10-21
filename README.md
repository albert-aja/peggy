# Peggy

> [!IMPORTANT]
> **Regulatory & Product Disclaimer:**
> Peggy is strictly a **personal money management and financial literacy tool**, **NOT a banking application**, licensed depository institution, or financial custodian.
> - Peggy does not hold, remit, custody, or insure physical fiat funds or deposits.
> - All "pockets", "balances", "allocations", and "transfers" within Peggy are informational accounting representations and budgeting envelopes maintained by the user to track and plan their personal cashflow.
> - Third-party API integrations, QRIS decoders, and data imports serve solely for expense logging, transaction bookkeeping, and economic education simulations.


Peggy is a personal-finance platform designed to evolve from financial tracking into understanding, prediction, and actionable guidance.

This repository contains the starting architecture for three applications:

- **Mobile:** Flutter application for Peggy users.
- **Admin:** React web application for administration and operational support.
- **Backend:** Java/Spring Boot API serving both clients.

> [!IMPORTANT]
> This repository is intentionally a **foundation**, not an implementation of Peggy's complete product roadmap. The first objective is to establish secure authentication, clear architectural boundaries, PostgreSQL persistence, user isolation, basic Pocket management, administration, testing, and reproducible development workflows.

---

## Product Direction

Peggy's long-term product loop is:

```text
Track money
    ↓
Understand financial behavior
    ↓
Predict likely financial outcomes
    ↓
Recommend explainable actions
```

The financial engine must remain the source of truth. Analytics, forecasting, AI, education, and gamification will consume reliable structured financial data. They must not replace or distort the accounting model.

The intended dependency direction is:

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

---

## Foundation Scope

The initial codebase should prove a small set of end-to-end workflows.

### Included in the foundation

- Monorepo structure for mobile, admin, backend, database, and documentation.
- Supabase Auth integration structure.
- Backend token verification and server-side authorization.
- User-profile retrieval and update.
- Basic Pocket creation, listing, viewing, editing, and archiving.
- User ownership and cross-user isolation.
- Basic administrator authentication and authorization.
- Admin dashboard foundation, user list, user detail, and audit-log viewer.
- PostgreSQL schema migrations with Flyway.
- Consistent API validation, errors, pagination, and OpenAPI documentation.
- Environment configuration and reproducible setup documentation.
- Automated tests for core security and foundation workflows.

### Explicitly outside the initial foundation

The following are part of Peggy's future roadmap but must not be presented as implemented unless real working code and contracts have been added:

- Final ledger and balance engine.
- Transactions, transfers, and balance adjustments.
- Subpockets and Allocations.
- Recurring transactions.
- Credit-card workflows.
- Deposits and maturity processing.
- Budgets and financial goals.
- Shared Pockets and collaboration workflows.
- Notifications and background processing.
- Analytics, forecasting, anomaly detection, and scoring.
- AI insights and financial assistant features.
- Education and Aquascape gamification.
- Full offline synchronization.
- External financial integrations.

Unimplemented screens or routes must be visibly marked as **planned**, **unavailable**, or **not implemented**. Do not show fabricated financial data or controls that appear functional but do nothing.

---

## Technology Stack

### Mobile

- Flutter and Dart.
- Riverpod for application state.
- GoRouter for navigation.
- Typed, centralized REST API client.
- Flutter test framework.

### Admin

- React and TypeScript.
- Vite.
- React Router.
- TanStack Query for server state.
- React Hook Form and Zod for forms and validation.
- Vitest and React Testing Library.

### Backend

- Java 21.
- Spring Boot.
- Spring Security.
- MyBatis-Plus.
- Flyway.
- OpenAPI / Swagger UI.
- JUnit 5 and Spring testing support.

### Data and Identity

- Supabase PostgreSQL.
- Supabase Auth as the preferred identity provider.
- HTTPS, REST, and JSON between clients and backend.

### Deliberate exclusions

The foundation must not use:

- JPA or Hibernate.
- H2 as a substitute for PostgreSQL.
- A second, unrelated authentication system.
- Microservices without a demonstrated requirement.
- Redis, RabbitMQ, Kafka, LLM infrastructure, or forecasting infrastructure merely for future possibilities.

Select mutually compatible stable dependency versions during implementation and document the exact versions installed.

---

## System Architecture

```text
┌──────────────────────┐
│ Peggy Mobile         │
│ Flutter / Dart       │
└──────────┬───────────┘
           │
           │ HTTPS / REST / JSON
           │
           ▼
┌─────────────────────────────────────┐
│ Peggy Backend                       │
│ Java 21 / Spring Boot               │
│                                     │
│ Authentication verification         │
│ Authorization and ownership         │
│ Business rules and validation       │
│ API contracts and audit decisions   │
└──────────┬──────────────────────────┘
           ▲
           │ HTTPS / REST / JSON
           │
┌──────────┴───────────┐
│ Peggy Admin          │
│ React / TypeScript   │
└──────────────────────┘
           │
           ▼
┌─────────────────────────────────────┐
│ Supabase                             │
│ PostgreSQL and Auth                  │
└─────────────────────────────────────┘
```

Both client applications use the same backend contracts. Neither client may connect directly to PostgreSQL. The backend owns business rules, authorization, record ownership, input validation, and public API behavior.

The backend begins as one deployable **modular monolith**. Domain boundaries should remain clear, but the project must not introduce microservices before operational or scaling requirements justify them.

---

## Repository Structure

```text
peggy/
├── apps/
│   ├── mobile/                   # Flutter mobile application
│   └── admin/                    # React + TypeScript admin application
├── backend/
│   ├── pom.xml
│   └── src/
├── database/
│   ├── migrations/               # Database migration source or references
│   ├── seeds/                    # Explicit, safe development seed data
│   └── README.md
├── docs/
│   ├── ARCHITECTURE.md
│   ├── DATABASE.md
│   ├── API_CONVENTIONS.md
│   ├── AUTHENTICATION.md
│   ├── DEVELOPMENT.md
│   └── DECISIONS.md
├── frontend.md                   # Admin agent context
├── backend.md                    # Backend agent context
├── mobile.md                     # Mobile agent context
├── .editorconfig
├── .env.example
├── .gitignore
├── AGENTS.md
└── README.md
```

The exact generated source tree may evolve, but changes should preserve the boundaries described in this document and the agent-context files.

---

## Agent Context Files

This repository includes separate instructions for agents working on each application:

- [`frontend.md`](./frontend.md): Peggy Admin architecture, scope, routes, security, API integration, tests, and completion requirements.
- [`backend.md`](./backend.md): Spring Boot modular architecture, database rules, security, Pocket APIs, administration, auditing, future invariants, and completion requirements.
- [`mobile.md`](./mobile.md): Flutter architecture, authentication, navigation, Pocket workflows, UX states, testing, and future boundaries.

Before modifying an application, read the corresponding context file and the shared documentation under `docs/`.

When instructions conflict, apply this priority:

1. Security and data-integrity requirements.
2. The latest explicit project decision in `docs/DECISIONS.md`.
3. The relevant agent-context file.
4. This README.
5. Older concept documents or visual references.

Do not silently resolve a conflict that could affect financial integrity, authentication, authorization, or destructive database behavior. Record the decision and request clarification where needed.

---

## Initial Applications

### Mobile application

The foundation includes or is expected to include:

- Splash and session restoration.
- Sign-in, supported registration, and forgot-password flows.
- Initial profile setup.
- Protected application shell.
- Primary navigation:
  - Home.
  - Money.
  - Transactions.
  - Insights.
  - More.
- Home foundation using only real available data.
- Pocket list, create, detail, edit, and archive flows.
- Profile, basic preferences, app information, support information, and sign-out.
- Loading, empty, validation, success, connectivity, server-error, and expired-session states.

Transactions and Insights may initially exist as clearly labeled placeholders.

### Admin application

The foundation includes or is expected to include:

- Administrator sign-in and protected routes.
- Shared sidebar, top bar, layouts, and reusable components.
- Dashboard foundation using real supported metrics only.
- Paginated user table with supported search and filters.
- Basic user-detail view.
- Current administrator profile.
- Basic audit-log viewer.
- Access-denied and not-found experiences.
- Safe read-only application or environment information.
- Loading, empty, validation, error, and unavailable-data states.

Administrator access must be enforced by the backend, not only by hiding UI elements.

### Backend application

The foundation includes or is expected to include:

- Environment profiles and database connectivity.
- Supabase token verification.
- Server-side user and admin authorization.
- User-profile APIs.
- Basic Pocket CRUD and archive APIs.
- Ownership isolation.
- Admin dashboard, user-list, user-detail, and audit APIs required by the foundation.
- Input validation and consistent error responses.
- Pagination conventions.
- Audit logging.
- OpenAPI documentation.
- Automated security, service, persistence, and authorization tests.

---

## Authentication and Authorization

Peggy should use one identity strategy end to end. The recommended foundation uses Supabase Auth for identity while Spring Security verifies access tokens and authorizes backend requests.

Key rules:

- The backend derives the acting user from the verified token.
- A user ID supplied by a client is never proof of ownership.
- Administrative access is explicitly assigned and verified server-side.
- Missing or invalid authentication returns an authentication failure.
- Authenticated users without permission receive an authorization failure.
- The Supabase service-role key must never be exposed to either frontend.
- Access tokens, passwords, credentials, and sensitive financial payloads must not be logged.
- Fake authentication must never be placed in production paths.

If required identity configuration is unavailable, retain the real integration boundary, document what is missing, and report which behavior could not be verified.

---

## Database Foundation

The initial schema should remain intentionally small:

- `user_profiles`: Peggy profile and preferences linked to the Supabase Auth user ID.
- `pockets`: foundation-level financial account records owned by users.
- `admin_roles`: administrative role definitions where required.
- `user_admin_roles`: explicit administrator assignments.
- `audit_logs`: relevant administrative and account-management actions.

Database conventions:

- Use UUID primary identifiers.
- Use `TIMESTAMPTZ` for timestamps.
- Use PostgreSQL `NUMERIC` for financial values.
- Use foreign keys, check constraints, uniqueness constraints, and appropriate indexes.
- Track schema changes through Flyway migrations.
- Keep migrations safe to apply sequentially.
- Document rollback or recovery guidance where feasible.
- Inspect an existing Supabase project before changing its schema.
- Never reset, drop, truncate, or overwrite existing data simply to make setup easier.

The initial Pocket workflow is not the final accounting model. Do not lock Peggy into a mutable balance design before Pocket balances, Subpockets, Allocations, ledger entries, adjustments, reconciliation, and cached values are formally designed.

---

## Core Financial Invariants

Future implementations must preserve these rules:

1. A **Pocket** is an actual financial account or financial position.
2. A **Subpocket** is optional logical structure, not a separate account.
3. An **Allocation** represents the purpose of money and is not necessarily a transaction category.
4. Transfers do not count as income or expense.
5. Credit-card purchases increase a liability.
6. Credit-card repayments reduce that liability and are not a second expense.
7. Financial state must remain reconcilable with transaction history.
8. Shared money must not automatically become every member's personal wealth.
9. Actual, expected or scheduled, and predicted events are distinct.
10. Administrative changes must be auditable.
11. Deletion must preserve accounting integrity.
12. Financial calculations must be deterministic.
13. AI may explain structured financial data, but it is not the calculation engine and must not directly mutate financial records without deterministic validation.

---

## API Conventions

The backend exposes versioned REST APIs, for example:

```text
/api/v1/profile
/api/v1/pockets
/api/v1/admin/dashboard
/api/v1/admin/users
/api/v1/admin/audit-logs
```

API behavior must be consistent across:

- Resource naming.
- Request and response DTOs.
- Pagination.
- Sorting and filtering.
- Validation errors.
- HTTP status codes.
- Error response structure.
- Archive semantics.
- Authentication and authorization failures.

OpenAPI documentation must describe the endpoints that actually exist. It must not advertise unimplemented behavior.

---

## Environment Configuration

Create a root `.env.example` containing placeholders only. Application-specific examples may also exist within each application when required by its tooling.

Typical variables include:

```dotenv
# Shared / Supabase
SUPABASE_URL=
SUPABASE_ANON_KEY=

# Backend
SPRING_DATASOURCE_URL=
SPRING_DATASOURCE_USERNAME=
SPRING_DATASOURCE_PASSWORD=
SUPABASE_JWT_ISSUER=
SUPABASE_JWT_AUDIENCE=

# Admin
VITE_API_BASE_URL=
VITE_SUPABASE_URL=
VITE_SUPABASE_ANON_KEY=

# Mobile
API_BASE_URL=
MOBILE_SUPABASE_URL=
MOBILE_SUPABASE_ANON_KEY=
```

The implementation may use different names if they are documented consistently.

Never commit:

- Real `.env` files.
- Database passwords.
- Supabase service-role keys.
- Access or refresh tokens.
- Private signing keys.
- Production credentials of any kind.

---

## Local Development

The commands below define the intended workflow. Exact wrapper commands and package scripts must be confirmed against the generated projects.

### Prerequisites

Install:

- Git.
- Java 21.
- Maven, or use the committed Maven Wrapper.
- Flutter SDK compatible with the generated mobile project.
- Node.js compatible with the generated admin project.
- npm, pnpm, or the package manager selected by the repository.
- Access to the intended Supabase project or another explicitly approved PostgreSQL development environment.

### 1. Clone the repository

```bash
git clone <repository-url> peggy
cd peggy
```

### 2. Configure environment variables

```bash
cp .env.example .env
```

Populate only the values needed for your local environment. Do not commit the resulting `.env` file.

Application-specific setup may require copying additional example files:

```bash
cp apps/admin/.env.example apps/admin/.env.local
cp backend/.env.example backend/.env
```

Only run commands for files that exist in the implemented repository.

### 3. Run the backend

Using Maven Wrapper when present:

```bash
cd backend
./mvnw spring-boot:run
```

On Windows:

```powershell
cd backend
.\mvnw.cmd spring-boot:run
```

Flyway should apply approved migrations through the configured application workflow. Inspect the target database and migration history before applying changes to an existing environment.

### 4. Run the admin application

```bash
cd apps/admin
npm install
npm run dev
```

Use the package manager and lockfile committed by the project. Do not generate competing lockfiles.

### 5. Run the mobile application

```bash
cd apps/mobile
flutter pub get
flutter run
```

Select a configured Android emulator, iOS simulator, or connected device. Platform-specific Supabase redirect URLs and deep-link settings must be documented by the implementation.

---

## Build and Test

Run the relevant checks after each meaningful stage. Do not claim success unless the command was executed.

### Backend

```bash
cd backend
./mvnw clean verify
```

Expected coverage includes authentication failures, admin authorization, cross-user Pocket isolation, validation, persistence, migration compatibility, pagination, and audit behavior.

### Admin

```bash
cd apps/admin
npm run lint
npm run test
npm run build
```

Expected coverage includes protected routing, unauthorized and forbidden states, session expiry, user-list behavior, form validation, audit rendering, and normalized API errors.

### Mobile

```bash
cd apps/mobile
flutter format --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk
```

Run the appropriate iOS build command only in a supported macOS/Xcode environment.

### Repository-wide verification

If root scripts are added, document them here. They should orchestrate existing project commands rather than hide failures.

---

## Definition of Done for the Foundation

The foundation is complete only when all of the following are true:

- The Flutter, React, and Spring Boot projects have valid structures and build successfully in supported environments.
- The backend connects to the intended PostgreSQL database.
- Flyway migrations are present, safe, and verified.
- A real authenticated session reaches a protected backend endpoint.
- Invalid or expired tokens are rejected.
- Profile and Pocket changes persist.
- One user cannot read or modify another user's Pocket records.
- Ordinary users cannot access administrator APIs.
- Mobile and admin consume the same backend contracts.
- OpenAPI matches implemented endpoints.
- Relevant automated tests pass.
- A developer can reproduce setup from a clean checkout using documented steps.
- No unsupported functionality is presented as real.
- Unimplemented features and missing external configuration are clearly documented.

Generated files alone do not satisfy this definition.

---

## Development Workflow

Work incrementally:

1. Inspect existing repository files and the target database.
2. Read the relevant agent-context file.
3. Identify configuration requiring human input.
4. Propose a short implementation plan.
5. Implement one verifiable stage.
6. Run the related build, analysis, migration, and tests.
7. Fix discovered failures where practical.
8. Document significant decisions and unresolved limitations.
9. Avoid overwriting existing work without understanding it.
10. Report only results that were actually verified.

Recommended implementation sequence:

1. Repository scaffolding and documentation.
2. Backend configuration and PostgreSQL connectivity.
3. Authentication and authorization.
4. User-profile and Pocket APIs.
5. Mobile authentication and Pocket integration.
6. Admin authentication, users, dashboard, and audit integration.
7. Automated tests, documentation, and final acceptance verification.

---

## Architectural Decision Records

Significant decisions should be captured in `docs/DECISIONS.md` or as individual Architecture Decision Records.

Record decisions involving:

- Authentication strategy.
- Token verification.
- Database ownership and migration conventions.
- API envelopes and pagination.
- Pocket foundation fields and archive behavior.
- Administrative role assignment.
- Audit retention.
- Dependency selections.
- Any change to the approved stack or repository structure.
- Future ledger and financial-state design.

A decision record should describe the context, selected option, alternatives considered, consequences, and date.

---

## Security Requirements

- Keep secrets out of source control.
- Never expose the Supabase service-role key to either frontend.
- Validate every API input.
- Use parameterized database access.
- Protect administrator endpoints on the server.
- Derive the current user from validated authentication.
- Return safe, consistent errors without stack traces or database details.
- Avoid logging credentials, tokens, or sensitive financial information.
- Audit sensitive administrative and account-management actions.
- Test invalid authentication, unauthorized administration, and cross-user access.
- Use least-privilege credentials for applications and automation.

Report discovered security issues privately through the project's designated process. Do not open a public issue containing credentials or exploitable production details.

---

## Data Safety

Before running migrations or administrative scripts:

- Confirm the target environment.
- Inspect existing migration history.
- Back up important data where required.
- Review destructive SQL explicitly.
- Avoid broad updates without validated ownership and row-count expectations.
- Prefer reversible, auditable changes.
- Never reset a shared or production Supabase project to simplify local setup.

Financial records require strong traceability. Future balance corrections should be represented as auditable adjustment events rather than silent balance mutation.

---

## Future Architecture

Peggy is expected to grow through domain modules rather than immediate service decomposition:

- Identity and users.
- Pockets, Subpockets, and Allocations.
- Transactions, transfers, and adjustments.
- Recurring schedules and executions.
- Credit accounts, statements, and payments.
- Deposits, products, and maturity.
- Budgets and goals.
- Shared finances and collaboration.
- Analytics, net worth, and cash flow.
- Forecasting and anomaly detection.
- AI insights and recommendations.
- Notifications.
- Education and gamification.
- Administration, configuration, feature flags, and reports.

Future financial operations may publish domain events through an abstraction. An in-process implementation is sufficient initially. Message brokers should be introduced only when a real processing, reliability, or scaling requirement exists.

---

## Contributing

Before opening a change:

1. Read this README and the relevant agent-context file.
2. Review existing decisions and API conventions.
3. Keep the change within a clear domain boundary.
4. Add or update tests.
5. Run relevant formatting, analysis, build, and test commands.
6. Update documentation when behavior, configuration, schema, or architecture changes.
7. Clearly identify work that remains unverified because of unavailable external configuration.

Suggested commit style:

```text
feat(backend): add authenticated Pocket creation
fix(admin): handle forbidden user-detail response
test(mobile): cover expired-session redirect
docs(database): document Pocket migration rules
```

---

## Current Project Status

The repository should document its real implementation status here as work progresses.

At the architecture-planning stage:

- Product and domain concepts are defined.
- The foundation scope and technology direction are defined.
- Separate agent-context documents exist for frontend, backend, and mobile.
- Generated applications, builds, integrations, migrations, and tests must not be assumed complete until their commands have been executed and recorded.

Maintain a concise status list or link to the project tracker. Never mark a workflow complete solely because files were scaffolded.

---

## License

No license has been selected in the current project specification. Add a `LICENSE` file and update this section before public distribution.

---

## Project Principle

> Build the financial engine first.

Peggy should become a financial operating system, not merely an expense logger, a decorative chatbot, a gamified finance toy, or a spreadsheet with a prettier interface. Every future capability depends on trustworthy financial data, explicit rules, explainable behavior, and architecture that its owner can confidently maintain.
