# Peggy Admin Frontend Agent Context

## 1. Purpose

Build the **starting architecture** for Peggy's administrative web application. This is not an instruction to implement the complete product roadmap.

The deliverable must be a secure, maintainable, runnable React application that proves the admin architecture works end to end against the shared Peggy backend.

## 2. Scope Boundary

### Implement now

- Administrator authentication using the selected Supabase Auth flow.
- Protected routes and session-expiry handling.
- Admin application shell with sidebar, top bar, routing, shared layouts, and reusable components.
- Dashboard foundation.
- Paginated user list with search and basic status filters.
- Basic user-detail view.
- Basic audit-log viewer.
- Current administrator profile.
- Access-denied and not-found pages.
- Read-only safe application/environment information.
- Centralized backend API integration.
- Loading, empty, validation, error, and unavailable-data states.
- Tests, formatting, environment documentation, and build instructions.

### Do not implement now

Do not implement the complete product backlog, including full transaction administration, financial master data, deposit products, education CMS, gamification CMS, AI administration, notification orchestration, reports, granular permission design, or feature-flag rollout logic.

Future routes may be visible only when clearly labeled **Planned**, **Unavailable**, or **Not implemented**. Never create fake buttons, fabricated metrics, or apparently functional controls that do nothing.

## 3. Authoritative Architecture

- React with TypeScript.
- Vite.
- React Router.
- TanStack Query for server state.
- React Hook Form with Zod for forms and client-side validation.
- Vitest and React Testing Library.
- HTTPS, REST, and JSON through the Peggy backend.
- API paths should use a consistent prefix such as `/api/v1`.

The admin application must never connect directly to PostgreSQL or use a Supabase service-role key. It communicates with the same Spring Boot backend used by the mobile app. The backend owns authorization, validation, permissions, and business rules.

Select mutually compatible stable dependency versions and record the exact installed versions.

## 4. Repository Location

```text
peggy/
├── apps/
│   └── admin/
├── backend/
├── database/
├── docs/
├── .env.example
├── README.md
└── AGENTS.md
```

Keep admin-specific source code under `apps/admin`.

## 5. Recommended Frontend Structure

Use feature-oriented boundaries without creating unnecessary abstractions.

```text
apps/admin/src/
├── app/                 # bootstrap, providers, router
├── api/                 # API client and generated/typed contracts
├── auth/                # session, guards, auth screens
├── components/          # genuinely shared UI components
├── features/
│   ├── dashboard/
│   ├── users/
│   ├── audit/
│   ├── administration/
│   └── system/
├── layouts/
├── routes/
├── theme/
├── types/
├── utils/
└── test/
```

Avoid a single oversized component library, duplicated fetch logic, and business logic embedded in page components.

## 6. Authentication and Authorization

- Prefer Supabase Auth as the single identity system.
- Send the access token to the backend using the documented authorization header.
- Treat the backend as the authority for administrator access.
- Route guards improve UX but are not security boundaries.
- Handle missing, invalid, and expired sessions explicitly.
- On HTTP 401, follow the documented refresh/sign-in behavior.
- On HTTP 403, render the access-denied experience without pretending the resource is missing.
- Never trust role claims only because they exist in browser state.
- Never expose service-role credentials, database credentials, or backend-only secrets.
- Do not add fake authentication when external credentials are unavailable. Implement the integration boundary and document what remains unverified.

## 7. Initial Routes and Screens

Suggested route inventory:

```text
/sign-in
/forgot-password
/admin
/admin/dashboard
/admin/users
/admin/users/:userId
/admin/audit-logs
/admin/profile
/admin/system
/access-denied
/*
```

### Dashboard

Include:

- Navigation sidebar and top bar.
- Summary-card layout.
- System-status area.
- Recent administrative activity area.
- Time-filter UI only where the API supports it.

Potential future metrics include total users, active users, registrations, transaction volume, failed jobs, AI usage, notification delivery, and important alerts. For the foundation, show only real backend data. Mark unsupported metrics as unavailable; never fabricate values.

### Users

- Server-side pagination.
- Search.
- Supported status filters.
- Registration date.
- Role and account status.
- User detail with identity, user code if available, registration date, last activity if available, Pocket count if supported, and administrative status.
- Financial summaries are read-only and only shown if the backend explicitly supports them.

### Audit

The basic viewer should support the implemented API contract. Future audit fields may include actor, action, entity, entity ID, previous value, new value, timestamp, and appropriate device/IP metadata. Do not imply that unavailable fields are captured.

### System

Expose only safe, explicitly approved runtime metadata. Never expose secrets, tokens, connection strings, internal stack traces, or service-role details.

## 8. API Integration

- Maintain one centralized typed API client.
- Keep base URL and auth configuration environment-driven.
- Use TanStack Query for requests, caching, invalidation, pagination, and mutation state.
- Reuse backend DTO contracts where practical, but do not recreate backend business rules in TypeScript.
- Implement consistent handling for 400, 401, 403, 404, 409, 422 if used, and 500-class responses.
- Display validation errors at the relevant fields and preserve a general error summary when needed.
- Do not expose raw server stack traces.
- Follow the backend's pagination and error-envelope conventions exactly.

## 9. UI and Accessibility

- Create a consistent administrative theme and reusable layout primitives.
- Support keyboard navigation, visible focus, semantic landmarks, labels, and usable contrast.
- Every asynchronous screen needs loading, empty, error, and success states.
- Destructive or sensitive actions require clear confirmation when they are eventually implemented.
- Keep future modules visible only when useful for orientation and clearly disabled/labeled.
- Visual references from concept files provide direction, not pixel-perfect requirements.

## 10. Future Product Compatibility

The admin architecture should leave clean extension points for:

- Financial institutions, categories, Pocket types, currencies, countries, frequencies, tags, and notification templates.
- Deposit-product configuration, including configurable tenor such as 14 days.
- Education workflows: Draft → Review → Published → Archived.
- Aquascape creatures, flora, achievements, rewards, and unlock conditions.
- AI rules, message versions, insight logs, scoring configuration, and feedback.
- Notification templates, channels, priorities, schedules, batching, and user controls.
- Feature flags with global, user-specific, and percentage rollout modes.
- Administrative reports and granular roles.

These are future boundaries, not foundation implementation requirements.

## 11. Code Quality and Tests

Add meaningful tests for:

- Protected-route behavior.
- Unauthorized and forbidden responses.
- Session-expiry handling.
- User-list pagination, filtering, loading, empty, and error states.
- Form validation.
- Audit-log rendering.
- API-client error normalization.

Use TypeScript strictly. Configure supported linting and formatting. Do not claim a build or test passed unless it was actually executed.

## 12. Required Environment Documentation

Provide `.env.example` entries with placeholders only, such as:

```dotenv
VITE_API_BASE_URL=
VITE_SUPABASE_URL=
VITE_SUPABASE_ANON_KEY=
```

Never place backend secrets or the Supabase service-role key in `VITE_*` variables.

## 13. Working Method

1. Inspect existing repository files before writing or replacing anything.
2. Identify required external configuration and existing conventions.
3. Propose a short implementation plan.
4. Scaffold the admin application and shared providers.
5. Implement authentication and route protection.
6. Implement dashboard, users, user detail, audit, and system foundations.
7. Integrate real backend APIs.
8. Add tests and documentation.
9. Run build, tests, linting, and formatting checks.
10. Fix failures where practical and report exact results.

Do not overwrite existing work without first understanding it.

## 14. Definition of Done

The admin foundation is complete only when:

- The project builds successfully.
- Real administrator authentication reaches the backend, subject to documented environment configuration.
- Ordinary users are rejected by backend admin APIs.
- Dashboard, user list, user detail, and audit-log routes work against implemented contracts.
- Loading, empty, error, access-denied, and session-expiry states are present.
- No unsupported metric is fabricated.
- Tests and build commands are documented and have been executed where the environment permits.
- Remaining configuration and unimplemented features are clearly documented.

## 15. Agent Completion Report

At completion, report:

1. Implemented functionality.
2. Project structure.
3. Key decisions.
4. Files created or changed.
5. Environment variables.
6. Commands used to install, build, run, lint, and test.
7. Tests actually executed and exact results.
8. Known limitations.
9. Recommended next tasks.

The objective is a foundation the owner can understand and extend, not a polished illusion of the finished Peggy product.
