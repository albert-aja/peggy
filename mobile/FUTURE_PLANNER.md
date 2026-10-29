# Future Balance & Purchase Planner

Future Planner is a decision-support screen. It does not reserve funds, change pocket balances, create transactions, or execute purchases.

## Shared architecture

- What-If Simulator remains the scenario editor. Future Planner uses its `SimulationScenario` model and monthly delta calculation when the user explicitly hands a scenario over.
- Date projection is handled by `FutureBalanceProjectionService`; `FuturePlannerDataService` adapts pocket balances, dated financial obligations, and recurring transaction rules into dated events.
- Purchase plans and cooling-off history use account-scoped `FlutterSecureStorage` persistence. Timer expiry is determined from persisted timestamps when the planner opens or resumes; no continuously running background timer is used.
- Completing a plan only changes its plan status. It never creates a transaction.

## Projection rules

- Starting balance comes from selected personal IDR pockets. Shared and non-IDR pockets are excluded because the current pocket model has no individual ownership share or exchange-rate conversion for this feature.
- Fulfilled obligations are omitted because their actual transactions are already reflected in current pocket balances. Pending obligations and recurring rules are projected by scheduled date; exact matching entries are deduplicated.
- Transfer-labelled obligations and recurring rules are ignored. Current transaction balances already represent their pocket effects, so transfers are not treated as net income or spending.
- Uncertain expected inflows appear in the expected balance but are excluded from the conservative balance used to assess affordability.
- Savings and goal subpocket balances are protected as reserves when sourced from actual saved envelopes. Pocket-linked allocations from persisted personal goals are also protected; exact-name overlap with an envelope is counted once. Shared, unassigned, and starter sample goals are excluded with warnings. Reading goals does not seed sample records.
- An active recurring rule already overdue contributes one due-now occurrence; future occurrences retain the rule's cadence.
- What-If monthly change is applied at month boundaries after the current date. One-time emergency shocks are applied once at the projection start. These remain hypothetical and do not alter the saved scenario.

## Data quality and limitations

- Empty-pocket bootstrap values are marked illustrative. Purchase affordability returns insufficient data for illustrative balances rather than implying a personalized result.
- Estimates include scheduled obligations and recurring rules only. They do not extrapolate ordinary day-to-day spending, infer future income, or use calendar activities as financial obligations.
- Pocket-specific projections omit obligations without a target pocket and show a warning. Shared pocket owner shares, currencies other than IDR, and liability ownership are not modeled.
- If a What-If handoff lacks recent real income and expense transactions, the hypothetical delta is not applied. The screen states this in estimate assumptions.
- The existing notification service is in-memory and there is no local OS notification scheduler configured. Cooling-off reminders appear in-app when the user returns to the planner; background notifications are not delivered.
- Affordability depends on current balances and user-entered schedules. It is an estimate, never a guarantee.