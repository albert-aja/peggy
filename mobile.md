# Peggy Mobile Agent Context

## 1. Purpose

Build the **starting mobile architecture** for Peggy, a personal-finance application. Do not attempt to implement the complete master product and feature list.

The output must be a clean, runnable Flutter application that proves real authentication, protected navigation, profile access, and basic Pocket management work through the shared Peggy backend.

## 2. Authoritative Stack

- Flutter and Dart for Android and iOS.
- Riverpod for application state.
- GoRouter for navigation.
- Typed, centralized REST/JSON API client.
- Supabase Auth as the preferred identity provider.
- Flutter test framework.
- Shared theme and reusable UI components.

The mobile app must never connect directly to PostgreSQL and must never contain a Supabase service-role key. It communicates with Spring Boot over HTTPS. The backend owns authorization, data validation, and business rules.

Select mutually compatible stable versions and document the exact installed versions.

## 3. Scope Boundary

### Implement now

- Splash/loading and session restoration.
- Sign-in.
- Registration if supported by the configured Supabase flow.
- Forgot-password flow.
- Authentication error and session-expiry handling.
- Initial profile setup.
- Protected application shell.
- Five-part navigation foundation: Home, Money, Transactions, Insights, More.
- Home placeholder using real available data only.
- Pocket list, creation, detail, editing, and archive confirmation.
- Profile, basic preferences, app information, support information, and sign-out.
- Centralized API and auth integration.
- Loading, empty, validation, success, error, offline/unavailable, and retry states.
- Tests, documentation, formatting, and build instructions.

### Do not implement now

Do not implement the final financial ledger, transaction engine, Subpockets, Allocations, budgets, goals, recurring transactions, credit cards, deposits, shared finances, forecasting, AI insights, health scoring, notifications, education, aquascape, receipt scanning, external integrations, or full offline synchronization.

Transactions and Insights may be navigable placeholders, but they must be clearly identified as not yet implemented. Do not show fake financial records or functional-looking controls that do nothing.

## 4. Repository Location and Structure

```text
peggy/
└── apps/
    └── mobile/
```

Recommended feature-oriented structure:

```text
apps/mobile/lib/
├── app/                    # app bootstrap, router, providers
├── core/
│   ├── api/
│   ├── auth/
│   ├── config/
│   ├── errors/
│   ├── theme/
│   ├── widgets/
│   └── utils/
├── features/
│   ├── authentication/
│   ├── onboarding/
│   ├── home/
│   ├── pockets/
│   ├── transactions/
│   ├── insights/
│   └── settings/
└── main.dart
```

Apply clean separation among presentation, application state/use cases, domain models where they add value, and data/API code. Avoid excessive layers, interfaces, and repositories that merely forward calls.

## 5. Navigation

Use GoRouter with authentication-aware redirects.

Primary application navigation:

1. Home.
2. Money.
3. Transactions.
4. Insights.
5. More.

Earlier concepts used four tabs, Calendar, Pockets, or a central FAB. Treat those as historical design input. The five-section structure above is the default foundation. A future planning/calendar capability can live within the appropriate module without forcing an incompatible root navigation today.

Suggested route inventory:

```text
/splash
/sign-in
/register
/forgot-password
/onboarding/profile
/app/home
/app/money
/app/money/pockets/new
/app/money/pockets/:pocketId
/app/money/pockets/:pocketId/edit
/app/transactions
/app/insights
/app/more
/app/more/profile
/app/more/settings
```

## 6. Authentication and Session Behavior

- Prefer Supabase Auth as the single identity system.
- Store and refresh sessions using the selected supported Supabase client behavior.
- Send access tokens to the backend using its documented contract.
- Let the backend derive the acting user from the verified token.
- Never send a user ID as proof of ownership.
- Handle token expiry, refresh failure, sign-out, and revoked/invalid sessions.
- Distinguish unauthenticated, forbidden, connectivity, validation, and server errors.
- Never silently replace unavailable authentication configuration with fake production auth.

## 7. Initial Screen Inventory

### Authentication and onboarding

- Splash/loading.
- Sign-in.
- Registration where enabled.
- Forgot-password.
- Initial profile setup.
- Authentication failure and expired-session handling.

### Application shell

- Bottom navigation.
- Shared page scaffolds.
- Protected-route behavior.
- Consistent loading and error presentation.

### Home

The final Home is Peggy's financial command center, but the foundation must show only implemented, real data. It may display:

- Greeting/profile summary.
- Actual Pocket count or basic Pocket summary if supplied by the backend.
- Clear unavailable/planned cards for unsupported metrics.

Do not fabricate assets, liabilities, net worth, spending, alerts, upcoming transactions, or AI summaries.

Future dashboard direction is semi-dynamic: mandatory core cards, optional/reorderable cards, explicit customization, and no hidden removal of essential financial context. It should eventually answer:

1. Where is my money now?
2. What changed recently?
3. What needs my attention next?

Document this future direction without implementing unsupported calculations.

### Money and Pockets

Pocket foundation screens:

- Pocket list.
- Create Pocket.
- Pocket detail.
- Edit Pocket.
- Archive confirmation.
- Loading, empty, validation, success, and error states.

A Pocket represents a real financial account or financial position, such as a bank account, e-wallet, cash, deposit, credit card, or other liability. For the foundation, implement only the backend-supported basic fields. Do not create final accounting behavior or treat credit as negative cash.

### Transactions and Insights

Provide clearly labeled placeholders and stable navigation boundaries only. Do not invent transaction history, insight scores, recommendations, or charts.

### More, profile, and settings

Foundation:

- Profile details.
- Basic preferences supported by the API.
- Sign-out.
- App version.
- Support information.

Future settings may include language, currency, date/number format, time zone, theme, notifications, PIN/biometrics, sessions, privacy, export/import, backup, and account deletion. Do not pretend unsupported settings persist.

## 8. API Integration

- One centralized typed API client.
- Environment-driven backend base URL.
- Auth-token attachment in one place.
- Consistent request timeout and error normalization.
- Riverpod providers for session and feature state.
- Separate API DTOs from UI/domain models where their responsibilities differ.
- Do not duplicate backend financial rules in Dart.
- Follow backend pagination, validation, and error-envelope contracts.
- Invalidate/reload Pocket queries after successful mutations.
- Provide clear retry behavior for recoverable failures.

## 9. Core Product Model for Future Compatibility

Preserve these definitions:

- **Pocket:** actual financial account or position.
- **Subpocket:** optional logical structure inside a Pocket; not a separate account.
- **Allocation:** purpose assigned to money; not necessarily a transaction category.
- **Transaction category:** classification of an executed transaction.

Future flow examples:

```text
Salary:               Income source → Bank Pocket
Expense:              Bank Pocket → Merchant
Transfer:             Pocket A → Pocket B
Credit purchase:      Credit liability → Merchant
Credit repayment:     Asset Pocket → Credit liability
Deposit funding:      Bank Pocket → Deposit
Deposit maturity:     Deposit → Bank Pocket
```

Future UI must not count transfers as income/expense or credit-card repayment as a second expense. Actual, scheduled, and predicted events must remain visibly distinct.

The internal model may become sophisticated, but beginners should see only useful complexity. For example, internal Pocket → Subpocket → Allocation → Transaction structures need not all appear in the first-use UI.

## 10. Future Mobile Product Direction

Leave clean feature boundaries for:

- Transaction entry, detail, search, filters, receipts, and tags.
- Recurring expected events versus executed transactions.
- Credit cards and repayment.
- Deposits and maturity.
- Budgets and goals.
- Shared Pockets, members, invitations, roles, permissions, approvals, and ownership shares.
- Net worth, cash flow, analytics, comparisons, and financial health.
- Forecasts separating known scheduled events from predictions.
- Anomaly explanations and user feedback.
- Notifications and preferences.
- Education.
- Aquascape gamification.
- Global search.
- Import/export and future integrations.

These are context for extensibility, not current implementation tasks.

## 11. Future Intelligence Presentation

Peggy's future intelligence loop is:

```text
Transaction
→ Pattern Detection
→ Rule Evaluation
→ Context
→ Decision
→ Message
→ Health Score
→ Logs and Feedback
```

Mobile will eventually display explainable insights with:

- Title.
- Explanation.
- Supporting data.
- Confidence where appropriate.
- Recommended action.
- Dismiss/ignore or feedback action.
- Tone selected from gentle, neutral, or strict when supported.

The system may ask whether unusual spending was normal, temporary, or unexpected. Do not implement or simulate this in the foundation unless the backend contract genuinely exists.

Peggy is a behavior-aware financial assistant, not a full financial adviser, investment predictor, or life-planning engine.

## 12. Future Notifications

Future notification groups include financial events, recurring events, shared-pocket activity, insights, reminders, support/system events, and optional social/gamification updates. The mobile architecture should allow notification routing and preferences later, but push delivery is not a foundation requirement.

When implemented, notifications must support priority, batching, user control, and smart overrides without overwhelming the user.

## 13. Future Aquascape

Aquascape is optional engagement layered on top of reliable financial records. Future content may include tiered sea creatures, flora, permanent majestic items, special entities, unlocks, learning milestones, and non-collectible events. It must never distort balances, transactions, scores, or accounting records.

Do not implement Aquascape in this foundation.

## 14. Offline and Data Integrity Direction

Full offline-first synchronization is not required now. The initial app should:

- Handle no-network and timeout states clearly.
- Avoid presenting stale data as freshly confirmed.
- Prevent accidental duplicate mutation submission where practical.
- Avoid silently losing user-entered form data after a recoverable error.

Any future offline mutation queue must define idempotency, conflict handling, ordering, retry, and consistency with the backend ledger before implementation.

## 15. UX and Accessibility

- Use a consistent theme and reusable components.
- Keep beginner flows simple.
- Show meaningful validation near relevant fields.
- Use confirmations for archive/destructive actions.
- Support accessible labels, logical focus, sufficient contrast, dynamic text where practical, and adequate touch targets.
- Keep real, unavailable, planned, and predicted information visually distinct.
- Concept images are references, not designs that must be reproduced.

## 16. Testing

Add meaningful tests for:

- Authentication-aware routing.
- Session restoration and expiry handling.
- Pocket list loading, empty, error, and populated states.
- Create/edit validation.
- Successful Pocket mutation and refresh.
- Archive confirmation.
- Cross-feature API error normalization.
- Sign-out.

Use mocks/fakes only at appropriate test boundaries. Do not place fake authentication or fake financial records in production paths.

## 17. Environment Documentation

Provide placeholder-only values such as:

```dotenv
API_BASE_URL=
SUPABASE_URL=
SUPABASE_ANON_KEY=
```

Use the actual configuration mechanism chosen for Flutter and document development and production setup. Never embed service-role or database credentials.

## 18. Working Method

1. Inspect existing files and conventions.
2. Identify required external configuration.
3. Propose a short implementation plan.
4. Scaffold app, routing, theme, API client, and Riverpod providers.
5. Implement authentication and protected navigation.
6. Implement profile and Pocket workflows against real APIs.
7. Add placeholders only where explicitly labeled.
8. Add tests and setup documentation.
9. Run formatting, analysis, tests, and platform builds where available.
10. Fix failures where practical and report exact verified results.

Do not overwrite existing work without understanding it.

## 19. Definition of Done

The mobile foundation is complete only when:

- The Flutter project has valid Android and iOS structure.
- The project analyzes and builds in the available environment.
- Real authentication reaches protected backend endpoints, subject to documented external configuration.
- Invalid or expired sessions are handled.
- Profile and Pocket workflows function end to end.
- No fake financial data is shown as real.
- Loading, empty, validation, success, error, and session states exist.
- Relevant tests pass and commands/results are documented.
- Unimplemented functionality is clearly labeled.

## 20. Agent Completion Report

At completion, report:

1. Implemented functionality.
2. Project structure.
3. Key decisions.
4. Files created or modified.
5. Environment variables.
6. Commands used to format, analyze, build, run, and test.
7. Tests actually executed and exact results.
8. Known limitations.
9. Recommended next tasks.

The goal is a mobile foundation its owner can understand and extend, not an imitation of the finished Peggy product.
