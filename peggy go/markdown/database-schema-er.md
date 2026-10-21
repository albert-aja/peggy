# Database Schema — ER Diagram (Mermaid)

Below is a simplified Entity-Relationship diagram describing the main tables and relationships in the Peggy database. It focuses on the most important tables and FKs for a quick visual overview.

```mermaid
erDiagram
    USERS ||--o{ POCKETS : owns
    USERS ||--o{ TRANSACTIONS : "has"
    POCKETS ||--o{ TRANSACTIONS : "contains"

    CATEGORIES ||--o{ SUBCATEGORIES : "has"
    CATEGORIES ||--o{ MERCHANTS : "category_of"
    SUBCATEGORIES ||--o{ MERCHANTS : "subcategory_of"

    MERCHANTS ||--o{ MERCHANT_TAG_RELATIONS : "tagged"
    MERCHANT_TAGS ||--o{ MERCHANT_TAG_RELATIONS : "has"

    CURRENCIES ||--o{ COUNTRIES : "used_by"
    COUNTRIES ||--o{ MERCHANTS : "located_in"

    TRANSACTIONS ||--o{ TRANSACTION_TAGS : "tagged_with"
    TAGS ||--o{ TRANSACTION_TAGS : "has"

    TRANSACTIONS }|..|{ ENTITIES : "involves"

    USERS ||--o{ BUDGETS : "sets"
    USERS ||--o{ GOALS : "sets"
    USERS ||--o{ RECURRING_RULES : "schedules"
    USERS ||--o{ INTEREST_SOURCES : "configs"
    USERS ||--o{ REMINDERS : "creates"
    USERS ||--o{ EVENTS : "generates"
    USERS ||--o{ RULES : "defines"

    RULES ||--o{ RULE_CONDITIONS : "has"
    RULES ||--o{ RULE_ACTIONS : "has"
    RULES ||--o{ DECISION_LOGS : "produces"
    TRANSACTIONS ||--o{ DECISION_LOGS : "logged_for"

    USERS ||--o{ MERCHANT_PREFERENCES : "stores"
    POCKETS ||--o{ DEPOSITS : "contains"

    %% Optional small legend
    %% Note: this diagram is intentionally simplified; some optional lookup tables and audit fields omitted.

```

Notes:

- The diagram shows cardinalities at a high level (one-to-many relationships primarily).
- For clarity it omits timestamps, JSON metadata fields, and many smaller lookup tables.

If you'd like a more detailed ER with all tables and columns, I can expand this diagram or export it as an image.
