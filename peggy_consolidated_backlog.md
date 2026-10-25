# Peggy --- Consolidated Engineering and UX Improvement Backlog

**Purpose:** One practical backlog combining the earlier audit/testing
recommendations and the small feature/UI/UX improvements.

**Usage rules** - This is a candidate backlog, not proof that a task is
missing or unimplemented. - Inspect the current repository before
implementing anything; reuse existing screens, components, services,
models, and conventions. - Record status as `Implemented and verified`,
`Implemented but unverified`, `Partial`, `Planned`, or `Blocked`. -
Avoid duplicating existing functionality. Prioritize financial
correctness and sync reliability before expanding financial mutation
flows. - Do not introduce AI dependencies into core transaction
management.

------------------------------------------------------------------------

## 1. Engineering, Audit, and Testing Recommendations

### P0 --- Financial correctness and consistency

-   [ ] **Ledger invariant tests:** Verify pocket balances against
    opening balances, income, expenses, transfers, and supported
    adjustments.
-   [ ] **Atomic failure tests:** Confirm failed transactions/transfers
    cannot leave partial updates or incorrect balances.
-   [ ] **Concurrency and idempotency tests:** Ensure retries, duplicate
    requests, and simultaneous edits do not duplicate transactions or
    apply financial effects twice.
-   [ ] **Offline sync crash-recovery matrix:** Cover interruption
    before upload, after upload but before acknowledgement, during
    conflict resolution, and during reconnect.
-   [ ] **Cross-platform API contract tests:** Ensure Flutter,
    Java/Spring Boot, and React admin agree on payloads, validation,
    errors, and pagination.
-   [ ] **Money precision and currency invariants:** Test rounding,
    zero-decimal currencies, formatting, and invalid cross-currency
    arithmetic.
-   [ ] **Shared-pocket authorization tests:** Verify role, capability,
    and approval rules server-side, not just in the UI.
-   [ ] **Database migration compatibility tests:** Verify upgrades
    preserve data and supported app versions handle schema changes
    safely.
-   [ ] **Historical balance reproducibility:** Confirm backdated edits
    and voids produce correct historical balances and snapshots.

### P1 --- Operational reliability and trust

-   [ ] **CI quality gates:** Run formatters, static analysis,
    unit/integration tests, and build checks.
-   [ ] **Environment and secrets isolation:** Separate development,
    staging, and production; keep secrets out of source control and
    logs.
-   [ ] **Backup restoration drills:** Verify backups can be restored,
    not just created.
-   [ ] **Session/token lifecycle checks:** Cover expiry, refresh,
    logout, revocation, and account changes.
-   [ ] **Complete audit history:** Attribute sensitive transaction,
    pocket, permission, and master-data changes.
-   [ ] **Observability and correlation IDs:** Trace failures across
    client, API, jobs, and database without exposing private data.
-   [ ] **External-provider resilience:** Define behavior for
    unavailable, rate-limited, stale, or malformed FX, price, news, and
    other provider responses.
-   [ ] **Notification delivery guarantees:** Handle retries,
    duplicates, unread state, and delivery failures without hiding
    approval/security alerts.
-   [ ] **Performance baseline:** Measure transaction feeds,
    search/filtering, sync, and large admin tables.
-   [ ] **Privacy lifecycle review:** Review export, retention, account
    deletion, log redaction, and Indonesian UU PDP obligations with
    appropriate expertise.

### P2 --- Additional financial-domain rules

-   [ ] **Pocket/subpocket reconciliation:** Ensure allocations do not
    exceed applicable available balances and are not misclassified as
    expenses.
-   [ ] **Recurring execution guarantees:** Prevent duplicate scheduled
    transactions and expose missed/failed occurrences.
-   [ ] **Shared-pocket lifecycle rules:** Clarify ownership transfer,
    approval behavior, member departure, and audit history.
-   [ ] **Liability and net-worth rules:** Define treatment of
    credit-card liabilities, shared balances, deposits, and investments.
-   [ ] **Reporting-period rules:** Define month boundaries, timezones,
    and backdated transaction treatment consistently across reports and
    exports.

------------------------------------------------------------------------

## 2. Mobile App --- Small Feature and UI/UX Improvements

### P1 --- High-value, low-to-medium scope

-   [ ] **Transaction list date grouping and daily totals:** Group
    entries under Today, Yesterday, or a date; optionally show daily
    income, expense, or net totals. Respect timezone and active filters.
-   [ ] **Duplicate transaction as a starting point:** Prefill merchant,
    category, pocket, and notes; let the user review amount/date;
    generate a new ID and apply financial effects only once.
-   [ ] **Recently used categories and merchants:** Surface a few recent
    choices in transaction entry while retaining access to the full
    picker. No AI required.
-   [ ] **Better empty and no-results states:** Distinguish a new
    account, empty date range, and filters/search with no matches. Offer
    relevant actions such as Add transaction, Clear filters, or Change
    date range.
-   [ ] **Quick-hide balances:** Obscure monetary values on relevant
    screens. Follow existing preference patterns and avoid exposing
    hidden values through previews or accessibility labels where
    applicable.

### P2 --- Everyday polish

-   [ ] **Transaction change timeline:** Show a readable history of
    changes using existing audit data; distinguish edits from new
    transactions and transfers.
-   [ ] **Available versus allocated balance explanation:** Explain main
    pocket balance, allocated funds, and unallocated amount where
    supported; do not double-count allocations as expenses.
-   [ ] **Goal contribution shortcut:** Link a goal to the existing
    allocation/contribution flow and show remaining target/progress. Do
    not silently create an expense for internal allocation.
-   [ ] **Recurring item next-run preview:** Show the next scheduled
    occurrence and expected action; preview amount, category, and
    destination pocket where supported.
-   [ ] **Calendar quick-add from selected day:** Prefill the selected
    date and preserve calendar position after editing. Do not silently
    convert an activity into a bill or transaction.
-   [ ] **Reminder actions:** Offer suitable Snooze, Mark handled, or
    Open item actions. Marking an activity handled must not create a
    transaction automatically.
-   [ ] **Notification inbox improvements:** Add unread indicators,
    mark-all-as-read, and sensible grouping for low-priority items while
    keeping approval/security alerts actionable.
-   [ ] **FX calculator swap action:** Swap source/target currencies
    without clearing the amount; keep rate direction, precision, and
    formatting clear.
-   [ ] **Linked finance glossary:** Link terms in lessons/news to
    concise definitions, reusing existing educational content.
-   [ ] **Home-screen section customization:** Let users hide/reorder
    existing sections and persist preferences using existing settings
    patterns.

### Additional small mobile interaction improvements

-   [ ] **Undo for safe UI actions:** Offer undo for reversible actions
    such as dismissing a non-critical item. Do not fake undo for
    financial mutations without a proper reversal flow.
-   [ ] **Preserve list state:** Keep search, filters, sorting, and
    scroll position when returning from a detail screen.
-   [ ] **Clear-all filters action:** Show active filters and provide a
    one-step reset.
-   [ ] **Form draft protection:** Warn before discarding meaningful
    unsaved transaction/settings changes.
-   [ ] **Consistent loading/retry states:** Distinguish loading, empty,
    offline, and failed states; offer retry when appropriate.
-   [ ] **Accessible touch targets and labels:** Make important controls
    comfortable to tap and clearly labelled.
-   [ ] **Long-text handling:** Keep long merchant names, notes, and
    category names readable without breaking cards.
-   [ ] **Explicit save/sync feedback:** Distinguish saved locally,
    pending sync, synced, and conflicted states.

------------------------------------------------------------------------

## 3. Admin Panel --- Small Workflow Improvements

-   [ ] **Remember table filters and sorting:** Preserve search,
    filters, sorting, and pagination when opening a record and
    returning.
-   [ ] **Copy ID/reference buttons:** One-click copy for UUIDs, user
    codes, merchant codes, and ticket references, with brief
    confirmation.
-   [ ] **Bulk select with action preview:** Select eligible records,
    preview the action/count, then confirm; explain irreversible
    actions.
-   [ ] **Master-data preview:** Preview how an institution, merchant,
    or category appears in the mobile app before publishing.
-   [ ] **Ticket next/previous navigation:** Move through the current
    queue without repeatedly returning to the list; preserve filters.
-   [ ] **Unsaved-changes warning:** Warn before leaving edited forms,
    but only when there are actual changes.
-   [ ] **Consistent status labels:** Standardize pending, approved,
    rejected, disabled, and archived wording across tables, details, and
    filters.
-   [ ] **Background-job execution history:** Show recent run time,
    outcome, and safe error summary for relevant jobs.
-   [ ] **Feature-flag change history:** Show who changed a flag, when,
    and its old/new value where supported.
-   [ ] **Safe read-only support view:** Prefer tightly controlled,
    audited read-only troubleshooting over unrestricted impersonation.

------------------------------------------------------------------------

## 4. Additional Feature Candidates

These are optional ideas to evaluate, not commitments. Check whether
existing Peggy features already cover them.

### Transaction and data management

-   [ ] **CSV import preview and column mapping:** Preview rows, map
    columns, flag invalid entries, detect likely duplicates, and require
    confirmation before import.
-   [ ] **Reconciliation session:** Compare recorded pocket balance with
    a statement or manually entered real-world balance; review the
    difference before applying an adjustment.
-   [ ] **Global search:** Search transactions, merchants, categories,
    pockets, and notes subject to current data/offline constraints.
-   [ ] **Transaction templates:** Reuse common entry presets without
    confusing them with recurring schedules.
-   [ ] **Custom transaction tags:** Add lightweight labels that
    complement rather than replace categories.
-   [ ] **Data source/freshness labels:** Show source and last-updated
    time for FX rates, commodity prices, and news where useful.
-   [ ] **Data portability summary:** Show export coverage, date range,
    and record counts without exposing private data in logs.

### Admin and operations UX

-   [ ] **Migration status view:** Display deployed schema/application
    migration version and status if safe to expose.
-   [ ] **Retention/deletion job status:** Show cleanup/deletion job
    outcomes without exposing deleted content.
-   [ ] **Redacted support diagnostic bundle:** Export safe
    sync/device/app diagnostics with secrets and unnecessary financial
    details excluded.
-   [ ] **Provider status summary:** Show last successful update and
    status for external providers already used.
-   [ ] **Disaster-recovery checklist:** Track recovery steps,
    responsible owners, and last drill date.

------------------------------------------------------------------------

## 5. Product and Design Rules to Preserve

-   [ ] **Separate activity planning from financial obligations.**
    Calendar activities may prompt the user to record a transaction but
    must not automatically become bills, obligations, or expenses.
-   [ ] **Distinguish local save from successful sync.** UI must
    accurately communicate saved-on-device, pending-sync, synced, or
    conflicted states.
-   [ ] **Do not imply payment settlement from QR display or app
    handoff.** A generated QR or opened banking app does not prove
    payment succeeded.
-   [ ] **Preserve ledger rules.** Editing/duplicating transactions must
    not bypass pocket-balance updates, audit history, or transfer rules.
-   [ ] **Reuse existing components and models.** Extend current
    widgets/services/repositories instead of duplicating abstractions.
-   [ ] **Keep optional integrations optional.** AI, OCR, and future
    integrations must not be prerequisites for basic transaction
    management.
-   [ ] **Use evidence-based status.** Distinguish implemented and
    verified, implemented but unverified, partial, planned, and blocked.
-   [ ] **Keep diagnostics privacy-safe.** Never include credentials,
    tokens, or unnecessary personal financial data in logs, screenshots,
    or support bundles.

------------------------------------------------------------------------

## 6. Suggested Implementation Sequence

### Phase A --- Quick UX wins

1.  Better empty and no-results states.
2.  Preserve list filters and state.
3.  Recently used categories and merchants.
4.  Quick-hide balances.
5.  Admin copy-ID buttons and remembered filters.

### Phase B --- Transaction-entry and comprehension

1.  Duplicate transaction as a starting point.
2.  Transaction list date grouping and daily totals.
3.  Available versus allocated balance explanation.
4.  Calendar quick-add and reminder actions.
5.  FX currency swap action.

### Phase C --- Traceability and workflow polish

1.  Transaction change timeline using existing audit history.
2.  Recurring item next-run preview.
3.  Notification inbox improvements.
4.  Master-data preview and ticket navigation.
5.  Home-screen section customization.

### Phase D --- Financial-core assurance

Run alongside or before expanding financial mutation flows: 1. Ledger
invariant and atomicity tests. 2. Offline sync crash-recovery and
idempotency coverage. 3. Shared-pocket authorization tests. 4. Migration
compatibility and historical balance checks. 5. Backup restoration,
session lifecycle, and provider resilience.

------------------------------------------------------------------------

## 7. Suggested Coding-Agent Prompt

> Review this backlog against the current Peggy repository before making
> changes. Identify which items already exist, are partial, missing, or
> blocked. Use evidence from actual source files, screens, services,
> data models, migrations, and tests; do not trust documentation status
> alone.
>
> Recommend a small first batch of independent tasks. For each task,
> state affected files/modules, expected behavior, edge cases,
> acceptance criteria, and relevant tests. Reuse existing architecture
> and UI components. Do not invent endpoints, tables, or services.
>
> For implementation tasks, change only the selected scope and preserve
> behavior outside it. Report exactly what changed and which checks were
> actually run. Never claim a test passed if it was not run. Do not
> include secrets or private financial data in diagnostics. Do not
> perform broad schema or ledger redesign as part of a small UI task.
>
> Prioritize financial correctness, offline/sync behavior, and
> authorization whenever a UX change can mutate financial data. Keep AI
> integrations out of scope unless explicitly requested.

------------------------------------------------------------------------

## 8. Suggested Task Tracker Fields

  -----------------------------------------------------------------------
  Field                               Purpose
  ----------------------------------- -----------------------------------
  Task                                Short, unique task name

  Area                                Mobile UX, Admin UX, Financial
                                      correctness, Sync, Security,
                                      Operations

  Priority                            P0, P1, P2, P3

  Status                              Implemented and verified /
                                      Implemented but unverified /
                                      Partial / Planned / Blocked

  Evidence                            Relevant screen, source file,
                                      service, schema, or test

  Dependencies                        Existing component, API, model, or
                                      prerequisite task

  Acceptance criteria                 Observable completion conditions

  Notes                               Risks, design decisions, or
                                      deferred scope
  -----------------------------------------------------------------------

**Guiding principle:** Peggy should continuously improve through both small, focused enhancements and substantial new features. Small improvements should reduce friction, clarify financial information, and make existing workflows more pleasant. Larger features are equally welcome when they address meaningful user needs, complement Peggy's existing capabilities, and strengthen its vision of helping users track, understand, and predict their financial behavior. Prioritize ideas based on user value, fit with the existing ecosystem, and implementation feasibility—not size alone.
