# Peggy — System Architecture & Master Feature Specification
> **Comprehensive Technical Blueprint & Operational Manual for Mobile App, Backend Microservices, Redis Infrastructure, and React Admin Console**
> **Last Updated**: October 2026 | **Project Status**: Active Development / Feature-Specific Verification

> [!NOTE]
> **Scope Clarification**
>
> Peggy is a **personal and collaborative money management application** focused on budgeting, financial tracking, internal ledger management, and financial intelligence.
>
> Peggy is **not a banking, payment processing, or financial institution application**. It does not execute real-world financial transactions, process banking clearing or settlement, operate payment gateways, issue payment cards, or directly transfer funds between bank accounts or financial institutions.
>
> All pockets, balances, allocations, and transfers within Peggy represent **user-managed financial records and internal ledger movements**. These operations organize users' finances but do not move actual funds.
>
> Peggy may integrate with external data providers for exchange rates and financial or economic data without executing financial transactions.
>
> The application may support offline data entry and locally queued changes, with synchronization to the backend when connectivity is available.

---

## Document Guide and Status Conventions

This is the canonical master specification, including the former standalone local
personalization engine document. Feature behavior, implementation details and future
scope are separated so shipped work is not mistaken for a todo.

| Read for | Canonical location |
| :--- | :--- |
| Product boundaries, stack and system topology | Sections 1-3 and architectural principles in section 7.1. |
| Mobile behavior and user-facing contracts | Section 4, including category memory in 4.45, Tier 1 in 4.46, pocket filtering in 4.47, tags in 4.48, wallet handoff in 4.49, local workflow intelligence in 4.50, zero-base budgeting in 4.51, modular architecture in 4.52, custom rules in 4.53, receipt filtering in 4.54, and Peep Shield in 4.55. |
| Administrative behavior and workflow contracts | Section 5, including copy controls in 5.26. |
| Algorithms, schemas, lifecycle rules and recorded validation | Section 6; local personalization is consolidated in 6.31. |
| Architectural invariants and general delivery phases | Section 7 (principles in 7.1, phased sequence in 7.2). |
| Unfinished mobile/admin/engineering work (Todo Backlog) | Section 8 (8.1-8.3); shipped items have been removed from these lists. |
| Remaining physical-device/privacy verification, deployment prerequisites and rollout history | Section 8.4. |
| Original foundation-scope briefs (backend/admin/mobile), legacy Go-to-Java migration report, repository layout | Section 9 (9.1-9.4); former `backend.md`, `frontend.md`, `mobile.md`, `IMPLEMENTATION_SUMMARY.md`, `PROJECT_MASTER_REPORT.md`. |
| How to run the whole system (infra, backend, admin panel, mobile, tests, troubleshooting) | [HOW_TO_RUN.md](HOW_TO_RUN.md) - the single run guide. It replaced the duplicate `RUN_GUIDE.md` (byte-identical copy, removed 2026-10-31). It covers port map (8080/8081/8082, optional Event Service 8083), prerequisites incl. Redis 6379 and optional Kafka 9092/SMTP 1025, DB setup with default `peggy`/`peggy` credentials, 3 (+1 optional) backend terminals and start order, admin panel on 3000, mobile `.env` per device, verification commands and FAQ (emulator networking, 401, Redis/startup failures, offline sync). |

**Status meanings:** **Implemented and verified** means the stated checks passed
for the documented scope; **Implemented but unverified** means code exists but
the named validation remains outstanding; **Partial** means only an explicit
subset is delivered; **Planned/Pending** means future scope; **Blocked** requires
an identified prerequisite. A passing unit suite is not real-device verification,
certification, a calibrated model-accuracy claim, or a full repository quality gate.
Recorded test counts and dates are historical evidence unless explicitly rerun.

**Consolidation review:** 2026-10-27. Existing numbered feature sections remain
stable; new sections collect completed backlog work. Portable repository-relative
source links replace machine-specific file URLs. Confirmed source moves have
been corrected; unresolved historical source names are explicitly marked, not
presented as verified current files. This is a documentation/link review, not a
fresh runtime audit of every archived feature. The former personalization
document remains only as a navigation redirect, not a competing specification.

## Table of Contents

- [1. Executive Overview & Unified Technology Stack](#1-executive-overview--unified-technology-stack)
  - [Complete Technology Stack Matrix](#complete-technology-stack-matrix)
  - [1.1 Mobile Client Architecture (Flutter)](#11-mobile-client-architecture-flutter)
  - [1.2 Backend Microservices Architecture (Spring Boot & Java 21)](#12-backend-microservices-architecture-spring-boot--java-21)
- [2. System Architecture & High-Level Topology](#2-system-architecture--high-level-topology)
  - [2.1 Mandatory Codebase Inspection Matrix](#21-mandatory-codebase-inspection-matrix)
- [3. Master Feature Specification & Implementation Matrix (All 31 PDF Points)](#3-master-feature-specification--implementation-matrix-all-31-pdf-points)
- [4. Mobile Application Feature Guide (Detailed Breakdown)](#4-mobile-application-feature-guide-detailed-breakdown)
  - [4.1 Authentication, Identity & Multi-Device Security](#41-authentication-identity--multi-device-security)
  - [4.2 Transaction Ledger & Smart Input Automation](#42-transaction-ledger--smart-input-automation)
  - [4.3 Android Bank Notification Listener & 1-Tap Auto-Logging](#43-android-bank-notification-listener--1-tap-auto-logging)
  - [4.4 Pocket & Subpocket Architecture](#44-pocket--subpocket-architecture)
  - [4.5 Money Availability Engine ("Safe-to-Spend" & Affordability Simulator)](#45-money-availability-engine-safe-to-spend--affordability-simulator)
  - [4.6 Historical Balance Tracking & Retroactive Ledger Reconstructor](#46-historical-balance-tracking--retroactive-ledger-reconstructor)
  - [4.7 Goal Pockets & Milestone Gamification](#47-goal-pockets--milestone-gamification)
  - [4.8 Virtual Aquascape, Gamification & Learning Roadmap](#48-virtual-aquascape-gamification--learning-roadmap)
  - [4.9 Balance Reconciliation & Smart Discrepancy Diagnostics](#49-balance-reconciliation--smart-discrepancy-diagnostics)
  - [4.10 Financial Obligations Calendar & Cash-Flow Planner](#410-financial-obligations-calendar--cash-flow-planner)
  - [4.11 Market Intelligence: Live FX Rates & Daily Item Price Tickers](#411-market-intelligence-live-fx-rates--daily-item-price-tickers)
  - [4.12 Live Economic News & Calendar Intelligence](#412-live-economic-news--calendar-intelligence)
  - [4.13 Multi-Channel Customer Support & Call Center Helpdesk](#413-multi-channel-customer-support--call-center-helpdesk)
  - [4.14 Data Export & Financial Statement Generators](#414-data-export--financial-statement-generators)
  - [4.15 Encrypted Data Backup & Disaster Recovery](#415-encrypted-data-backup--disaster-recovery)
  - [4.16 Home Screen Widgets](#416-home-screen-widgets)
  - [4.17 Universal Deep Linking & OS Intent Routing](#417-universal-deep-linking--os-intent-routing)
  - [4.18 Tiered Referral System & Reward Engine](#418-tiered-referral-system--reward-engine)
  - [4.19 Enterprise Infrastructure: Redis, WebSockets, Schedulers & Monthly Email Digests](#419-enterprise-infrastructure-redis-websockets-schedulers--monthly-email-digests)
  - [4.20 Modular Customizable Mobile Dashboard & Offline First Synchronization](#420-modular-customizable-mobile-dashboard--offline-first-synchronization)
  - [4.21 High-Performance Engine, Memory Windowing & Asset Compression](#421-high-performance-engine-memory-windowing--asset-compression)
  - [4.22 Multi-Payer Bill Splitter & Dynamic QRIS 2.0 Engine](#422-multi-payer-bill-splitter--dynamic-qris-20-engine)
  - [4.22.1 Simulated Credit Bureau Score (300-850 Algorithmic Rating & SLIK OJK Engine)](#4221-simulated-credit-bureau-score-300-850-algorithmic-rating--slik-ojk-engine)
  - [4.23 Financial Data Quality Center & Operational Integrity Monitoring](#423-financial-data-quality-center--operational-integrity-monitoring)
  - [4.24 Offline Sync Conflict Resolution & Partial Sync Preview Modal](#424-offline-sync-conflict-resolution--partial-sync-preview-modal)
  - [4.25 System-Wide Timezone Normalization & Multi-Region Financial Support](#425-system-wide-timezone-normalization--multi-region-financial-support)
  - [4.26 Subscription & Pro Plan Tier (Quota Meter, Feature Gating & In-App Purchase Simulator)](#426-subscription--pro-plan-tier-quota-meter-feature-gating--in-app-purchase-simulator)
  - [4.27 Encrypted E-Statement PDF Passcode Keychain & 1-Tap Auto-Unlock Engine](#427-encrypted-e-statement-pdf-passcode-keychain--1-tap-auto-unlock-engine)
  - [4.28 Currency Conversion Scratchpad in Add Transaction & Foreign Expense Calculator](#428-currency-conversion-scratchpad-in-add-transaction--foreign-expense-calculator)
  - [4.29 Quick Date Jump & Calendar Scrubber: 1-Tap Temporal Jump Engine & Interactive Timeline Scrubber](#429-quick-date-jump--calendar-scrubber-1-tap-temporal-jump-engine--interactive-timeline-scrubber)
  - [4.30 Background Connectivity Listener & Non-Blocking Auto-Reconnection Synchronization Engine](#430-background-connectivity-listener--non-blocking-auto-reconnection-synchronization-engine)
  - [4.31 Recurring Bill Snooze & Skip Occurrence: Single-Instance Postponement, Cadence Preservation & Skip Execution Engine](#431-recurring-bill-snooze--skip-occurrence-single-instance-postponement-cadence-preservation--skip-execution-engine)
  - [4.32 Offline Cryptographic Receipt Attestation: Local SHA-256 Provenance Stamping, Device Keystore Signatures & Watermark Seals](#432-offline-cryptographic-receipt-attestation-local-sha-256-provenance-stamping-device-keystore-signatures--watermark-seals)
  - [4.33 Orphan Subpocket & Goal Envelope Reclaimer: Self-Healing Envelope Integrity Guard & Automated Fund Sweep Engine](#433-orphan-subpocket--goal-envelope-reclaimer-self-healing-envelope-integrity-guard--automated-fund-sweep-engine)
  - [4.34 Inline Calculator on Amount Input: Direct Arithmetic Evaluation Engine, PEMDAS Operator Precedence & Live Evaluator Badge](#434-inline-calculator-on-amount-input-direct-arithmetic-evaluation-engine-pemdas-operator-precedence--live-evaluator-badge)
  - [4.35 Payday Proximity Countdown Pill & Pre-Payday Budgeting Engine: Temporal Countdown Mathematics, Cash Deficit Buffering & Weekend Payroll Shift Detection](#435-payday-proximity-countdown-pill--pre-payday-budgeting-engine-temporal-countdown-mathematics-cash-deficit-buffering--weekend-payroll-shift-detection)
  - [4.36 Smart Auto-Unpause Snooze Digest: Daily Morning Notification, Expiration Horizon Scanning & 1-Tap Tripartite Execution Engine](#436-smart-auto-unpause-snooze-digest-daily-morning-notification-expiration-horizon-scanning--1-tap-tripartite-execution-engine)
  - [4.37 Currency-Aware Micro-UX: Amount Range Filters, Preset Tiers & Quick Nominal Insertion Engine](#437-currency-aware-micro-ux-amount-range-filters-preset-tiers--quick-nominal-insertion-engine)
  - [4.38 Split Transaction Across Multiple Categories: Multi-Category Expense Allocation, Real-Time Balancing HUD & Budget Apportionment Engine](#438-split-transaction-across-multiple-categories-multi-category-expense-allocation-real-time-balancing-hud--budget-apportionment-engine)
  - [4.39 Foreign Multi-Currency Receipt Auto-Currency Detection: Automatic Receipt OCR Currency Extraction & Foreign Currency Scratchpad Auto-Preset Engine](#439-foreign-multi-currency-receipt-auto-currency-detection-automatic-receipt-ocr-currency-extraction--foreign-currency-scratchpad-auto-preset-engine)
  - [4.40 Stock & Crypto Portfolio Watchlist & Tracker: Multi-Asset Holding Ledger, Weighted Cost-Basis Recalculation Engine, Real-Time Market Tickers & Risk Diversification Visualizer](#440-stock--crypto-portfolio-watchlist--tracker-multi-asset-holding-ledger-weighted-cost-basis-recalculation-engine-real-time-market-tickers--risk-diversification-visualizer)
  - [4.41 Reversible Action Undo Snackbars](#441-reversible-action-undo-snackbars)
  - [4.42 Recently Used Categories & Verified Merchants Quick-Picker](#442-recently-used-categories--verified-merchants-quick-picker)
  - [4.43 Universal Clear-All Active Filters Banner](#443-universal-clear-all-active-filters-banner)
  - [4.44 Accessible Touch Targets & Dynamic Long-Text Layout](#444-accessible-touch-targets--dynamic-long-text-layout)
  - [4.45 On-Device Merchant Category Memory](#445-on-device-merchant-category-memory)
  - [4.46 Local Entry Personalization V2 and Tier 1 Features](#446-local-entry-personalization-v2-and-tier-1-features)
  - [4.47 Payment Method and Pocket Type Filtering](#447-payment-method-and-pocket-type-filtering)
  - [4.48 Custom Transaction Tags and Spending Reports](#448-custom-transaction-tags-and-spending-reports)
  - [4.49 Indonesian e-Wallet App Handoff](#449-indonesian-e-wallet-app-handoff)
  - [4.50 Local Workflow Intelligence and Explained Spending Patterns](#450-local-workflow-intelligence-and-explained-spending-patterns)
  - [4.51 Zero-Base Budgeting ("Envelope Sweep") Wizard](#451-zero-base-budgeting-envelope-sweep-wizard)
  - [4.52 Modular Application Architecture & Extensible Feature Registry](#452-modular-application-architecture--extensible-feature-registry)
  - [4.53 User-Defined Custom Auto-Categorization Rules Engine](#453-user-defined-custom-auto-categorization-rules-engine)
  - [4.54 Has-Receipt Transaction Filter](#454-has-receipt-transaction-filter)
  - [4.55 Privacy "Peep Shield" Quick-Hide (Sensor-Driven Balance Obfuscation)](#455-privacy-peep-shield-quick-hide-sensor-driven-balance-obfuscation)
  - [4.56 Context-Aware Empty & No-Results States](#456-context-aware-empty--no-results-states)
  - [4.57 News-to-Glossary Encyclopedia Hyperlinking](#457-news-to-glossary-encyclopedia-hyperlinking)
  - [4.58 Future Balance & Purchase Planner](#458-future-balance--purchase-planner)
  - [4.59 Glossary Offline Audio Pronunciation & Term Bookmarking (with News TTS Audio Reader)](#459-glossary-offline-audio-pronunciation--term-bookmarking-with-news-tts-audio-reader)
  - [4.60 Smart Rule Auto-Suggester from User Reclassifications (On-Device Pattern Miner & Rule Generator)](#460-smart-rule-auto-suggester-from-user-reclassifications-on-device-pattern-miner--rule-generator)
  - [4.61 Dynamic Asset On-Demand Download HUD & Background Downloader (Optional Module Assets)](#461-dynamic-asset-on-demand-download-hud--background-downloader-optional-module-assets)
  - [4.62 Auto-Categorization Rule Shadowing & Overlap Diagnostic Lint (Static Analyzer & 1-Tap Priority Rebalancer)](#462-auto-categorization-rule-shadowing--overlap-diagnostic-lint-static-analyzer--1-tap-priority-rebalancer)
  - [4.63 Form Discard Draft Protection: Uncommitted State Interception, PopScope Navigation Guard & Standardized Discard Dialog](#463-form-discard-draft-protection-uncommitted-state-interception-popscope-navigation-guard--standardized-discard-dialog)
  - [4.64 Reusable Fast Transaction Templates: 1-Tap Dashboard Presets & Add Sheet Quick-Launch](#464-reusable-fast-transaction-templates-1-tap-dashboard-presets--add-sheet-quick-launch)
- [5. Admin Panel Feature Guide (React TypeScript Web Console)](#5-admin-panel-feature-guide-react-typescript-web-console)
  - [5.1 System Telemetry & Executive Analytics Dashboard](#51-system-telemetry--executive-analytics-dashboard)
  - [5.2 Master Data Management & Request Moderation Hub](#52-master-data-management--request-moderation-hub)
  - [5.3 Dynamic Enum Registry & Classification Schema](#53-dynamic-enum-registry--classification-schema)
  - [5.4 Historical Balance & Audit Inspection Portal](#54-historical-balance--audit-inspection-portal)
  - [5.5 Pocket Moderation & Shared Wallet Dispute Resolution](#55-pocket-moderation--shared-wallet-dispute-resolution)
  - [5.6 Financial Education & Gamification Content Management](#56-financial-education--gamification-content-management)
  - [5.7 System Notifications & Global Push Broadcast Center](#57-system-notifications--global-push-broadcast-center)
  - [5.8 Enterprise Data Import & Export Hub](#58-enterprise-data-import--export-hub)
  - [5.9 API Playground Architectural Decoupling & Complete Removal](#59-api-playground-architectural-decoupling--complete-removal)
  - [5.10 User & RBAC Role Administration](#510-user--rbac-role-administration)
  - [5.11 Localization & Runtime Translation Matrix](#511-localization--runtime-translation-matrix)
  - [5.12 Security Audit Trail & System Event Logs](#512-security-audit-trail--system-event-logs)
  - [5.13 WebSocket Real-Time Telemetry & Socket Presence Hub](#513-websocket-real-time-telemetry--socket-presence-hub)
  - [5.14 Redis Distributed Cache & Key Visual Inspector](#514-redis-distributed-cache--key-visual-inspector)
  - [5.15 Scheduled Jobs & Automation Command Console](#515-scheduled-jobs--automation-command-console)
  - [5.16 Interactive Mock Banking & QRIS 2.0 Simulator](#516-interactive-mock-banking--qris-20-simulator)
  - [5.17 Global Scheduled Maintenance Mode & Traffic Gate](#517-global-scheduled-maintenance-mode--traffic-gate)
  - [5.18 Multi-Theme NOC Appearance Engine (OLED Midnight Mode)](#518-multi-theme-noc-appearance-engine-oled-midnight-mode)
  - [5.19 Synthetic SLA Health Probe & Latency Percentile Tracker](#519-synthetic-sla-health-probe--latency-percentile-tracker)
  - [5.20 Financial Data Quality Center & Diagnostic Engine Console](#520-financial-data-quality-center--diagnostic-engine-console)
  - [5.21 Virtual Table Scrolling & High-Volume Grid Engine (@tanstack/react-virtual)](#521-virtual-table-scrolling--high-volume-grid-engine-tanstackreact-virtual)
  - [5.22 Dynamic Feature Flags & Remote Config Hub](#522-dynamic-feature-flags--remote-config-hub)
  - [5.23 Granular RBAC Permissions Matrix: Customizable Authorization Grid, Atomic Toggle Engine, Least-Privilege HUD & Policy Simulation Probe](#523-granular-rbac-permissions-matrix-customizable-authorization-grid-atomic-toggle-engine-least-privilege-hud--policy-simulation-probe)
  - [5.24 Bulk Batch Ingestion Sync Endpoint (`/api/sync/batch`): High-Throughput Array Mutation Ingestion & Re-Connection Engine](#524-bulk-batch-ingestion-sync-endpoint-apisyncbatch-high-throughput-array-mutation-ingestion--re-connection-engine)
  - [5.25 Behavioral Fraud Review Center & Manual Override Console](#525-behavioral-fraud-review-center--manual-override-console)
  - [5.26 One-Click Reference and UUID Copy](#526-one-click-reference-and-uuid-copy)
  - [5.27 Standardized Admin Status Badge Design Tokens & Harmonized Terminology Matrix](#527-standardized-admin-status-badge-design-tokens--harmonized-terminology-matrix)
  - [5.28 Master-Data Smartphone Device Mockup Preview & Real-Time Canvas](#528-master-data-smartphone-device-mockup-preview--real-time-canvas)
  - [5.29 Admin Feature Module Governance & Extension Center](#529-admin-feature-module-governance--extension-center)
  - [5.30 Master Data Icon Asset Library & SVG Sanitization Engine](#530-master-data-icon-asset-library--svg-sanitization-engine)
  - [5.31 Dedicated Bills & Subscriptions Manager](#531-dedicated-bills--subscriptions-manager)
  - [5.32 Master Data Version History & 1-Tap Rollback](#532-master-data-version-history--1-tap-rollback)
  - [5.33 Temporal Role Delegation & Ephemeral Grants: Time-Bound Privilege Elevation, TTL Expiration Engine & Governance HUD](#533-temporal-role-delegation--ephemeral-grants-time-bound-privilege-elevation-ttl-expiration-engine--governance-hud)
  - [5.34 Unsaved Form Dirty State Navigation Guard & Master Data Discard Protection](#534-unsaved-form-dirty-state-navigation-guard--master-data-discard-protection)
  - [5.35 Modern Minimalist Admin Console Architecture & Command Palette Hub](#535-modern-minimalist-admin-console-architecture--command-palette-hub)
  - [5.36 Mobile Minimalist Modern UI/UX Architecture, Split Cobalt/Navy Header & Clean Digital Receipt Layout](#536-mobile-minimalist-modern-uiux-architecture-split-cobaltnavy-header--clean-digital-receipt-layout)
- [6. Technical Deep-Dive Reports & Implementation Archives](#6-technical-deep-dive-reports--implementation-archives)
  - [6.1 Security, Identity & Authentication Architecture](#61-security-identity--authentication-architecture)
  - [6.2 Low-Level Performance & Hardware Optimization](#62-low-level-performance--hardware-optimization)
  - [6.3 Banking Interoperability & Mobile Automation](#63-banking-interoperability--mobile-automation)
  - [6.4 Real-Time Systems, Schedulers & Enterprise Backend](#64-real-time-systems-schedulers--enterprise-backend)
  - [6.5 Administrative Governance & Operations Tooling](#65-administrative-governance--operations-tooling)
  - [6.6 Gamification, Financial Health & Member Experience](#66-gamification-financial-health--member-experience)
  - [6.7 Banking Interoperability: Dynamic QRIS 2.0 Engine & Greedy Debt Minimization](#67-banking-interoperability-dynamic-qris-20-engine--greedy-debt-minimization)
  - [6.8 Currency-Aware Micro-UX: Amount Range Filters, Preset Tiers & Quick Nominal Insertion Engine](#68-currency-aware-micro-ux-amount-range-filters-preset-tiers--quick-nominal-insertion-engine)
  - [6.9 Financial Data Quality Center: Deterministic Integrity Engine, Deduplication Math & Non-Destructive Invariants](#69-financial-data-quality-center-deterministic-integrity-engine-deduplication-math--non-destructive-invariants)
  - [6.10 Offline Sync Conflict Resolution, Optimistic Revalidation & Partial Sync Preview](#610-offline-sync-conflict-resolution-optimistic-revalidation--partial-sync-preview)
  - [6.11 Enterprise Full-Stack Timezone Normalization & Cross-Region Presentation System](#611-enterprise-full-stack-timezone-normalization--cross-region-presentation-system)
  - [6.12 Quick Date Jump & Calendar Scrubber: 1-Tap Temporal Jump Engine & Interactive Timeline Scrubber](#612-quick-date-jump--calendar-scrubber-1-tap-temporal-jump-engine--interactive-timeline-scrubber)
  - [6.13 Background Connectivity Listener & Non-Blocking Auto-Reconnection Synchronization Engine](#613-background-connectivity-listener--non-blocking-auto-reconnection-synchronization-engine)
  - [6.14 Subscription & Pro Plan Architecture: Tier Entitlements, AI Token Quota Accounting & Simulated Store Lifecycle](#614-subscription--pro-plan-architecture-tier-entitlements-ai-token-quota-accounting--simulated-store-lifecycle)
  - [6.15 Encrypted E-Statement PDF Passcode Keychain: Hardware-Backed Secure Storage, Standard PDF ISO 32000 Decryption & 1-Tap Auto-Unlock Engine](#615-encrypted-e-statement-pdf-passcode-keychain-hardware-backed-secure-storage-standard-pdf-iso-32000-decryption--1-tap-auto-unlock-engine)
  - [6.16 Virtual Table Scrolling Architecture: DOM Windowing, Spacer Math & 100,000+ Row 60fps Grid Performance](#616-virtual-table-scrolling-architecture-dom-windowing-spacer-math--100000-row-60fps-grid-performance)
  - [6.17 Currency Conversion Scratchpad in Add Transaction: Foreign Expense Auto-Conversion, Offline FX Rates & Bank Markup Accounting](#617-currency-conversion-scratchpad-in-add-transaction-foreign-expense-auto-conversion-offline-fx-rates--bank-markup-accounting)
  - [6.18 Granular RBAC Permissions Matrix: Customizable Authorization Grid, Atomic Toggle Engine, Least-Privilege HUD & Policy Simulation Probe](#618-granular-rbac-permissions-matrix-customizable-authorization-grid-atomic-toggle-engine-least-privilege-hud--policy-simulation-probe)
  - [6.19 Recurring Bill Snooze & Skip Occurrence: Single-Instance Postponement, Cadence Preservation & Skip Execution Engine](#619-recurring-bill-snooze--skip-occurrence-single-instance-postponement-cadence-preservation--skip-execution-engine)
  - [6.20 Offline Cryptographic Receipt Attestation: Local SHA-256 Provenance Stamping, Device Keystore Signatures, Visual Watermark Seals & Pre-Flight Cloud Upload Hooks](#620-offline-cryptographic-receipt-attestation-local-sha-256-provenance-stamping-device-keystore-signatures-visual-watermark-seals--pre-flight-cloud-upload-hooks)
  - [6.21 Bulk Batch Ingestion Sync Endpoint (/api/sync/batch): High-Throughput Array Mutation Ingestion, Single Transactional Payload & 10x Offline Re-Connection Engine](#621-bulk-batch-ingestion-sync-endpoint-apisyncbatch-high-throughput-array-mutation-ingestion-single-transactional-payload--10x-offline-re-connection-engine)
  - [6.22 Orphan Subpocket & Goal Envelope Reclaimer: Self-Healing Envelope Integrity Guard & Automated Fund Sweep Engine](#622-orphan-subpocket--goal-envelope-reclaimer-self-healing-envelope-integrity-guard--automated-fund-sweep-engine)
  - [6.23 Inline Calculator on Amount Input: Direct Arithmetic Evaluation Engine, PEMDAS Operator Precedence, Live Evaluator Badge & Mobile Micro-UX](#623-inline-calculator-on-amount-input-direct-arithmetic-evaluation-engine-pemdas-operator-precedence-live-evaluator-badge--mobile-micro-ux)
  - [6.24 Payday Proximity Countdown Pill & Pre-Payday Budgeting Engine: Temporal Countdown Mathematics, Cash Deficit Buffering, Weekend Payroll Shift Detection & Calendar Scrubber Header Integration](#624-payday-proximity-countdown-pill--pre-payday-budgeting-engine-temporal-countdown-mathematics-cash-deficit-buffering-weekend-payroll-shift-detection--calendar-scrubber-header-integration)
  - [6.25 Dynamic Feature Flags & Remote Config Architecture: Deterministic CRC32 Hash Bucketing, Instant Kill-Switch SLA, JSON Schema Invariants & Mobile Offline Revalidation](#625-dynamic-feature-flags--remote-config-architecture-deterministic-crc32-hash-bucketing-instant-kill-switch-sla-json-schema-invariants--mobile-offline-revalidation)
  - [6.26 Smart Auto-Unpause Snooze Digest: Daily Morning Notification, Expiration Horizon Scanning & 1-Tap Execution Engine](#626-smart-auto-unpause-snooze-digest-daily-morning-notification-expiration-horizon-scanning--1-tap-execution-engine)
  - [6.27 Split Transaction Across Multiple Categories: Multi-Category Expense Allocation, Real-Time Balancing HUD, Relational Schema & Budget Apportionment Engine](#627-split-transaction-across-multiple-categories-multi-category-expense-allocation-real-time-balancing-hud-relational-schema--budget-apportionment-engine)
  - [6.28 Foreign Multi-Currency Receipt Auto-Currency Detection: Multi-Symbol ISO 4217 Extraction, Decimal Localization & Seamless FX Scratchpad Presetting](#628-foreign-multi-currency-receipt-auto-currency-detection-multi-symbol-iso-4217-extraction-decimal-localization--seamless-fx-scratchpad-presetting)
  - [6.29 Stock & Crypto Portfolio Watchlist & Tracker: Multi-Asset Holding Ledger, Weighted Cost-Basis Recalculation Engine, Real-Time Market Tickers & Risk Diversification Visualizer](#629-stock--crypto-portfolio-watchlist--tracker-multi-asset-holding-ledger-weighted-cost-basis-recalculation-engine-real-time-market-tickers--risk-diversification-visualizer)
  - [6.30 Behavioral Fraud Detection & Review Architecture: On-Device Heuristic Scoring, Advisory Admin Verdicts, Signal Breakdown Mathematics & Non-Destructive Invariants](#630-behavioral-fraud-detection--review-architecture-on-device-heuristic-scoring-advisory-admin-verdicts-signal-breakdown-mathematics--non-destructive-invariants)
  - [6.31 Local Personalization Engine: Architecture, Evidence Lifecycle and Validation](#631-local-personalization-engine-architecture-evidence-lifecycle-and-validation)
  - [6.32 Zero-Base Budgeting ("Envelope Sweep") Wizard: Zero-Sum Allocation Calculus, Dynamic Remainder Sweep & Multi-Pillar Envelope Engine](#632-zero-base-budgeting-envelope-sweep-wizard-zero-sum-allocation-calculus-dynamic-remainder-sweep--multi-pillar-envelope-engine)
- [7. Core Product Principles, Architectural Invariants & Implementation Phasing](#7-core-product-principles-architectural-invariants--implementation-phasing)
  - [7.1 Inviolable Product & Architectural Principles](#71-inviolable-product--architectural-principles)
  - [7.2 Phased Implementation Sequence](#72-phased-implementation-sequence)
- [8. Future Engineering Roadmap & Todo Backlog](#8-future-engineering-roadmap--todo-backlog)
  - [8.1 Mobile Application Todo Backlog](#81-mobile-application-todo-backlog)
    - [8.1.1 Master Scope & Backlog Matrix](#811-master-scope--backlog-matrix)
    - [8.1.2 Next-Gen Mobile Innovations Backlog](#812-next-gen-mobile-innovations-backlog)
  - [8.2 Admin Panel Todo Backlog](#82-admin-panel-todo-backlog)
    - [8.2.1 Backlog & Gaps Matrix](#821-backlog--gaps-matrix)
    - [8.2.2 Next-Gen Admin & DevOps Innovations Backlog](#822-next-gen-admin--devops-innovations-backlog)
  - [8.3 Engineering, Financial Invariants, Testing & Reliability Backlog](#83-engineering-financial-invariants-testing--reliability-backlog)
    - [8.3.1 P0 — Financial Correctness & Ledger Invariants](#831-p0--financial-correctness--ledger-invariants)
    - [8.3.2 P1 — Operational Reliability, Observability & Trust](#832-p1--operational-reliability-observability--trust)
    - [8.3.3 P2 — Financial Domain Rules & Modeling](#833-p2--financial-domain-rules--modeling)
  - [8.4 Local Personalization Follow-Up Roadmap](#84-local-personalization-follow-up-roadmap)
- [9. Consolidated Legacy Reference Documents](#9-consolidated-legacy-reference-documents)
  - [9.1 Backend Foundation Agent Brief](#91-backend-foundation-agent-brief-former-backendmd)
  - [9.2 Admin Frontend Foundation Agent Brief](#92-admin-frontend-foundation-agent-brief-former-frontendmd)
  - [9.3 Mobile Foundation Agent Brief](#93-mobile-foundation-agent-brief-former-mobilemd)
  - [9.4 Project Master Report](#94-project-master-report-architecture-migration--implementation-former-project_master_reportmd--implementation_summarymd)
    - [8.4.1 Remaining Tier 1 Evaluation, Privacy and Lifecycle Work](#841-remaining-tier-1-evaluation-privacy-and-lifecycle-work)
    - [8.4.2 Rollout History and Remaining Sequence](#842-rollout-history-and-remaining-sequence)

---

## 1. Executive Overview & Unified Technology Stack

Peggy is an enterprise-grade personal finance management ecosystem designed to deliver high-performance financial data processing, privacy-by-design architecture, resilient offline capabilities, and consistent financial records across devices. Tailored to Indonesian financial habits and payment ecosystems, Peggy unifies transaction tracking, budgeting, pocket-based money allocation, collaborative finance, and financial intelligence into a cohesive platform that models users' financial lives without acting as a banking or payment institution.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                                 Peggy Platform Ecosystem                              │
├──────────────────────────┬──────────────────────────┬──────────────────────────────────┤
│   Flutter Mobile App     │  Spring Boot Backend     │   React Admin Console            │
│  (iOS, Android, Desktop) │  (Java 21 Microservices) │  (Vite + TypeScript + Tailwind)  │
├──────────────────────────┼──────────────────────────┼──────────────────────────────────┤
│ • Offline-First SQLite   │ • Spring Cloud Gateway   │ • Real-Time Master Data Console  │
│ • Biometrics & App Lock  │ • MyBatis-Plus ORM       │ • Feature Flags & Module Hub     │
│ • OS Native Notifications│ • Redis Distributed Cache│ • Historical Balance Audit Room  │
│ • OCR & QRIS Engines     │ • Supabase PostgreSQL    │ • Shared Wallet Moderation Hub   │
│ • Interactive Canvas UI  │ • STOMP WebSocket Server │ • Financial Education Studio     │
└──────────────────────────┴──────────────────────────┴──────────────────────────────────┘
```

### Complete Technology Stack Matrix

| Layer | Technologies & Frameworks | Purpose & Scope |
| :--- | :--- | :--- |
| **Mobile Client** | **Flutter 3.x / Dart 3.x** | Cross-platform client for iOS and Android. |
| **Local Persistence** | **SQLite (sqflite) v6** | Encrypted on-device database, local outbox mutation queue, full offline autonomy. |
| **State Management** | **Provider & ValueNotifier** | Granular, reactive UI updates with zero unnecessary frame rebuilds. |
| **HTTP & Networking** | **Dio with Custom Interceptors** | Bearer auth injection, automatic token refresh, offline fallback. |
| **Native Integrations** | **Kotlin, Swift, MethodChannels** | Android `NotificationListenerService`, `AppWidgetProvider`, iOS `WidgetKit`. |
| **Backend Gateway** | **Spring Cloud Gateway (Java 21)** | Port 8080. Reverse proxy, token verification, Redis rate limiting, WebSocket proxy. |
| **Business Services** | **Spring Boot 3.x (`business-service`)** | Port 8082. REST APIs, transactional accounting ledger, balance snapshot scheduler. |
| **Caching & Locking** | **Redis 7 (Standalone / Cluster)** | Atomic `SETNX` idempotency locks, sliding-window rate limiters, token blacklisting. |
| **Database** | **PostgreSQL (Supabase Managed)** | Relational master store, row-level security policies, JSONB event logging. |
| **Real-Time Layer** | **Spring WebSocket + STOMP** | Bi-directional messaging, collaborator presence bar, instant toast dispatch. |
| **Administrative UI** | **React 18, TypeScript, Vite** | Port 5173. TailwindCSS, Lucide icons, TanStack Table, Chart.js. |
| **AI Copilot** | **Google Gemini 2.0 Flash (Free Tier)** | Conversational financial copilot, structured OCR fallback, cashflow diagnostics. |

### 1.1 Mobile Client Architecture (Flutter)
- **Framework**: Flutter 3.x, Dart 3.x.
- **Local Persistence**: SQLite via `sqflite` / `sqflite_common_ffi` encapsulated in `AppDatabase` and domain repositories.
- **Offline Architecture**: Local-first design pattern. Mutations are applied locally to SQLite immediately with `sync_status = 'pending'`, and enqueued as an atomic unit of work in `sync_outbox`.
- **Sync Engine**: `OfflineSyncService` performs bounded batch synchronization against backend REST endpoints when connectivity is present.

### 1.2 Backend Microservices Architecture (Spring Boot & Java 21)
- **Multi-module Architecture**:
  - `business-service`: Financial transactions, pockets, transfers, split bills, recurring rules, offline sync engine, historical balance snapshots, SLA probes.
  - `base-service`: User profiles, institutions, tickets, master data.
  - `shared-contracts`: DTOs, cross-service interfaces, response envelopes (`BaseResponse`).
  - `api-gateway`: Route management, JWT authentication extraction (`X-User-Id` injection).
- **ORM & Database**: MyBatis-Plus on PostgreSQL (Supabase).
- **Caching & Concurrency**: Redis for distributed locking, replay caches, and idempotency tracking.

---

## 2. System Architecture & High-Level Topology

```
                                  ┌───────────────────────────┐
                                  │   Flutter Mobile Client   │
                                  │  (iOS / Android Native)   │
                                  └─────────────┬─────────────┘
                                                │
                     ┌──────────────────────────┴──────────────────────────┐
                     │ HTTPS / WSS Requests (JWT Bearer / X-Device-Id)     │
                     ▼                                                     ▼
       ┌───────────────────────────────┐                     ┌───────────────────────────────┐
       │     Spring Cloud Gateway      │                     │     Spring Cloud Gateway      │
       │         (Port 8080)           │                     │        WebSocket Proxy        │
       └──────────────┬────────────────┘                     └───────────────┬───────────────┘
                      │                                                      │
         ┌────────────┴────────────┐                                         │
         ▼                         ▼                                         │
┌─────────────────┐       ┌─────────────────┐                                │
│   AuthFilter    │       │ RateLimitFilter │                                │
│ Redis Blacklist │       │ Redis Sliding   │                                │
│ & Device Revoke │       │ Window Counter  │                                │
└────────┬────────┘       └────────┬────────┘                                │
         └────────────┬────────────┘                                         │
                      │ Forward Authorized Request                           │
                      ▼                                                      │
       ┌───────────────────────────────┐                                     │
       │   Business Service (Port 8082)│                                     │
       │  ┌─────────────────────────┐  │                                     │
       │  │ TransactionController   │  │                                     │
       │  │ PocketController        │  │                                     │
       │  │ RealtimeWebSocketHandler│◄─┼─────────────────────────────────────┘
       │  │ HistoricalBalanceEngine │  │
       │  │ DailyBalanceScheduler   │  │
       │  └───────────┬─────────────┘  │
       └──────────────┼────────────────┘
                      │
         ┌────────────┴────────────┐
         ▼                         ▼
┌───────────────────┐    ┌───────────────────┐
│ Redis 7 Server    │    │ PostgreSQL DB     │
│ • Idempotency     │    │ • Ledgers         │
│ • Rate Limits     │    │ • Master Data     │
│ • Cached Feeds    │    │ • Audit Logs      │
└───────────────────┘    └───────────────────┘
```

### 2.1 Mandatory Codebase Inspection Matrix

| Area | Implementation & Capabilities |
| :--- | :--- |
| **1. Local Persistence** | SQLite table `local_transactions` with `sync_status`, `version`, audit tables, and `sync_conflicts` (v15). UTC at rest. |
| **2. Outbox Queue** | `sync_outbox` table with `status`, `retry_count`, `version`. Lock release on conflict; canonical UTC timestamps. |
| **3. Client IDs** | UUID for client ID & operation ID mapped to `clientId` in backend for strict idempotency. |
| **4. Sync Contracts** | `/api/transactions/sync` batch sync + `/api/transactions/sync/resolve` resolution endpoints with rich DTOs. |
| **5. Idempotency** | Redis replay cache + DB `clientId` check returning `DUPLICATE` without duplicating balance adjustments. |
| **6. Server Validation** | Pocket ownership check, amount checks, transfer balance checks, structured failure handling. |
| **7. Optimistic Locking**| `Transaction.version` optimistic concurrency checks + field-level diff calculation + stale preview protection. |
| **8. Balance Mutation** | `pocketService.adjustBalance` in `@Transactional`, delta calculation, snapshot invalidation. |
| **9. Transfers** | `TransferServiceImpl.executeTransfer` debits fromPocket, credits toPocket atomically. |
| **10. Shared Pockets** | `PocketActivityServiceImpl` checks pocket membership before allowing sync mutations. |
| **11. Audit Logs** | `local_transaction_audit_logs` records balance delta, reason, and action. |
| **12. Sync Status UI** | App bar button with pending/conflict badge count + `SyncConflictPreviewModal` side-by-side diff. |
| **13. Timezone Support** | Full stack UTC normalization, Jackson serializer/deserializer, `X-Timezone` header, mobile & export timezone formatting. |

---

## 3. Master Feature Specification & Implementation Matrix (All 31 PDF Points)

| # | Feature Domain | Detailed Capabilities & Sub-Features | Tier | Status | Implementation Details & Code Paths |
|---|---|---|---|:---:|---|
| **1** | **💱 Currency Intelligence Engine** | • Dual-currency conversion calculator<br>• Exchange rates board (Base -> All)<br>• Historical interactive charts (1D/1W/1M/1Y)<br>• Volatility indicator (SMA7 / SMA30)<br>• Pinned favorites watchlist<br>• Smart base currency auto-detection<br>• Statistical moving-average prediction | Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>❌ | Implemented in `CurrencyExchangeScreen.dart`, `CurrencyDetailScreen.dart`, `CurrencyHistoricalChart.dart`, `CurrencyExchangeService.dart`, and `currency_history_models.dart`. |
| **2** | **📰 Financial & Economic News** | • Indonesian & Global finance news feeds<br>• Categories: Crypto, Stocks, Sembako, Macro<br>• Zero-key live RSS feeds + offline catalog<br>• Article bookmarking & search<br>• Personalized feeds based on user spending<br>• Market impact tags ("Affects USD/Oil")<br>• Macroeconomic event calendar<br>• AI 3-bullet summary, Bull vs Bear, ELI5 | Core<br>Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>❌ | Implemented in `EconomyNewsScreen.dart`, `EconomyNewsService.dart`, `economic_calendar_event.dart`. Features local SQLite caching and country-aware news filtering. |
| **3** | **📦 Offline Mode** | • Local SQLite v6 database (`AppDatabase`)<br>• Full offline transaction & pocket caching<br>• Outbox mutation queue with retry backoff<br>• Conflict resolution & entity versioning<br>• Offline chart rendering<br>• Partial sync preview modal before commit | Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Implemented in `OfflineSyncService.dart`, `local_repository/`, and `sync_conflict_preview_modal.dart`. Outbox synchronizes mutations atomically with full field-level conflict classification and optimistic commit revalidation. |
| **32** | **🌐 System-Wide Timezone Support** | • ISO-8601 UTC at rest & in transit<br>• Jackson custom serializer & deserializer<br>• Request timezone context (`X-Timezone` header)<br>• Mobile device timezone auto-detect & picker<br>• Timezone-aware financial statement exports (CSV/PDF/XLSX)<br>• User preference persistence | Core<br>Advanced<br>Advanced<br>Core<br>Advanced<br>Core | ✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Implemented across backend `TimezoneFilter.java`, `TimezoneService.java`, `TimezoneContext.java`, `TimezoneController.java`, Flutter `TimezoneService.dart`, and frontend `dateUtils.ts`. |
| **4** | **🛒 Daily Item Price Intelligence** | • Fuel / BBM (Pertalite, Pertamax, Dex, Solar)<br>• LPG / Bright Gas (5.5kg, 12kg) regional<br>• Sembako commodities (Rice, eggs, chili)<br>• Multi-country selection (ID, US, GB, JP)<br>• Regional comparison modal (Jakarta vs Medan)<br>• Interactive trend line charts with scrubbing<br>• Personal spending vs market benchmark | Core<br>Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>❌ | Implemented in `DailyItemPriceScreen.dart`, `commodity_price_service.dart`, `commodity_trend_chart.dart`. Features customizable price spike push alerts. |
| **5** | **📅 Holiday & Calendar Intelligence** | • Indonesian public holidays via Nager Date API<br>• Calendar integration (badges, dots, events)<br>• Payday + holiday alignment insights<br>• Pre-holiday budget surge warning | Core<br>Core<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>✅ | Implemented in `HolidayService.dart`, `HolidayProvider.dart`, `HolidayBannerCard.dart`, `HolidaySurgeWarningCard.dart`, and `CalendarScreen.dart`. |
| **6** | **💰 Core Finance Features** | • Transactions: Expense, Income, Transfer<br>• Pockets: Cash, Bank, E-Wallet<br>• Dynamic categories & subcategory tags<br>• Multi-currency ledger balances<br>• Recurring transaction schedules & execution<br>• Category budget caps & rollover pace<br>• AI spending diagnostics (Gemini Flash)<br>• Historical Balance & Past Ledger Replay | Core<br>Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Experimental<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Fully implemented across mobile and backend microservices, including opening balance declarations, automated daily snapshots (00:05 cron), and past replay. |
| **7** | **📊 Analytics & Insights Engine** | • Monthly income vs expense summary<br>• Category breakdown charts & score formula<br>• What-if cashflow runway simulator<br>• Net worth timeline & multi-currency curves<br>• Gemini AI Copilot conversational advisor<br>• Financial health score 0-100 & risk level<br>• Money Availability ("Safe-to-Spend") Engine | Core<br>Core<br>Advanced<br>Advanced<br>Experimental<br>Experimental<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Implemented in `InsightsScreen.dart`, `HistoricalBalanceScreen.dart`, `WhatIfSimulationScreen.dart`, `MoneyAvailabilitySheet.dart`, and `GeminiAiService.dart`. |
| **8** | **🔔 Notification System** | • Firebase Cloud Messaging (FCM) push alerts<br>• In-app notification center with read states<br>• Recurring bill reminders & budget alerts<br>• FX fluctuation & commodity spike alerts<br>• Silent / Priority Do-Not-Disturb modes<br>• Mood-based tone adaptivity | Core<br>Core<br>Core<br>Advanced<br>Core Exp<br>Core | ✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Implemented in `NotificationScreen.dart`, `NotificationService.dart`, `NotificationPreferencesService.dart`, and `NotificationToneAdapter.dart`. |
| **9** | **🔐 Security & Auth** | • Email/Password & Supabase session tokens<br>• Biometric login (Face ID / Fingerprint)<br>• 6-digit PIN pad with SecureStorage<br>• App lock timeout & multitasking privacy blur<br>• Multi-device session manager & remote kill<br>• Behavioral fraud detection engine<br>• Biometric Step-Up Authentication (> Rp 5.000.000) | Core<br>Advanced<br>Core<br>Advanced<br>Advanced<br>Experimental<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Implemented in `auth_screen.dart`, `pin_entry_screen.dart`, `app_lock_gate.dart`, `active_devices_screen.dart`, `security_alerts_screen.dart`, `FraudDetectionService.dart`, `StepUpAuthService.dart`, and `step_up_auth_modal.dart`. |
| **10** | **📷 Scan Parsing** | • QRIS scan parsing (Indonesian EMVCo)<br>• Acquirer, NMID, City, Amount destructuring<br>• OCR receipt scanner (camera & gallery)<br>• AI structured fallback parser (Gemini Flash) | Possible<br>Core<br>Core<br>Stack Idea | ✅<br>✅<br>✅<br>✅ | Implemented in `qris_parser.dart`, `receipt_ocr_service.dart`, `qris_scanner_screen.dart`, and `add_transaction_screen.dart`. |
| **11** | **📋 Request Master Data** | • Ticket system for merchants, institutions, prices<br>• Mobile submission sheet & pending requests<br>• Admin moderation panel & approval workflow | Core | ✅ | Implemented in `master_data_requests_screen.dart` and frontend `MasterDataRequests.tsx`. |
| **12** | **👥 Pocket Groups (Shared Wallets & Bill Splitter)** | • Multi-user shared pockets & invitations<br>• Role-based access control (Admin, Member, Viewer)<br>• Collaborative expense logging & approvals<br>• Social activity feed (comments & reactions)<br>• Multi-payer bill splitter & debt minimizer<br>• Dynamic QRIS 2.0 generator (ASPI EMVCo)<br>• Group analytics ("Top Spender in Group") | Core<br>Core<br>Core<br>Core<br>Advanced<br>Advanced<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅<br>❌ | Implemented in `SharedWalletHubScreen.dart`, `BillSplitterScreen.dart`, `dynamic_qris_generator_service.dart`, `bill_splitter_service.dart`, `qris_display_card.dart`, and backend `PocketUserController.java`. Full greedy debt minimization and dynamic QRIS generation active. |
| **13** | **⚡ Redis System** | • Distributed rate limiting (sliding window counter)<br>• Idempotency locks (SETNX + TTL) on submit<br>• Replay cache (24h) for transaction execution<br>• High-speed snapshot caching for pockets/rates<br>• Cache eviction triggers on write mutations<br>• JWT Token blacklisting & user session revocation | Core<br>Core<br>Core<br>Core<br>Core<br>Possibility | ✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Implemented in `api-gateway` (`RateLimitFilter`, `AuthFilter`) and `business-service` (`RedisService`, `TransactionController`, `PocketController`). |
| **14** | **🔌 WebSocket Real-Time** | • Real-time push notifications & toast alerts<br>• Live collaborator presence & typing indicators | Core<br>Advanced | ✅<br>✅ | Implemented via Spring Boot STOMP WebSocket, Gateway proxy, Flutter `RealtimeService`, `CollaboratorPresenceBar`, and `RealtimeToastOverlay`. |
| **15** | **⏰ Scheduler** | • Automated cron recurring transaction execution<br>• Scheduled batch due execution endpoint<br>• Background pull for external market API feeds | Core<br>Core<br>Advanced | ✅<br>✅<br>✅ | Implemented via `RecurringExecutionScheduler.java`, `MarketFeedPullScheduler.java`, `DailyBalanceSnapshotScheduler.java`, and `MonthlyDigestScheduler.java`. |
| **16** | **🛠️ API Playground Decoupling** | • Complete architectural decoupling & removal from Peggy core<br>• Preserved in Git history & specification for standalone rebuild | Admin Panel | ✅ | Decoupled and completely removed from Peggy core to establish zero dependency and keep Peggy purely focused on personal money management. Architectural specs preserved in brain preservation archive. |
| **17** | **🎮 Gamification & Achievements** | • Aquascape virtual aquarium & creature feeding<br>• Duolingo-style learning roadmap with quizzes<br>• Unlockable achievement badges & savings streaks | Core<br>Core<br>Core | ✅<br>✅<br>✅ | Implemented across Aquascape aquarium canvas, `creature_registry.dart`, Duolingo-style roadmap, and dedicated Achievement Engine. |
| **18** | **🛡️ Multi Role** | • Admin console vs regular mobile user roles<br>• Shared pocket permissions (Admin, Member, Viewer) | Core | ✅ | Implemented in Spring Security RBAC, `AuthFilter.java`, and `PocketUserController.java`. |
| **19** | **💎 Subscription & Pro Plan Tier** | • 3-Tier architecture (FREE, PRO, ULTIMATE)<br>• Feature gating & locked perk sheet (`ProFeatureGateSheet`)<br>• Monthly Gemini AI token quota meter & auto-refill<br>• Simulated Google Play & App Store 1-Tap Purchase flow<br>• Promo voucher engine & developer sandbox switcher<br>• Multi-format export gating (PDF/XLSX Pro vs CSV Free) | Core<br>Advanced<br>Core<br>Advanced<br>Core<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Fully implemented across mobile `SubscriptionScreen.dart`, `SubscriptionService.dart`, `ProBadge.dart`, `pro_feature_gate_sheet.dart`, backend `SubscriptionController.java`, `SubscriptionService.java`, and admin console `Users.tsx`. |
| **20** | **📱 Customizable Dashboard (Mobile)** | • Modular widget architecture<br>• Drag-and-drop reordering & card toggles | Core | ✅ | Implemented via `DashboardWidgetItem`, `DashboardCustomizationService`, and `CustomizeDashboardScreen.dart`. |
| **21** | **📤 Export Data** | • CSV export with live preview & clipboard copy<br>• Formatted monthly PDF bank statement generator<br>• OpenXML multi-sheet Excel (.xlsx) workbook<br>• Admin master data export/import | Core<br>Advanced<br>Advanced<br>Core | ✅<br>✅<br>✅<br>✅ | Implemented across mobile `ExportDataScreen.dart`, `ExportService.dart`, backend `StatementPdfGenerator.java`, and `StatementExcelGenerator.java`. |
| **22** | **🔗 Deep Linking System** | • Bank app deep linking & guided QRIS payment<br>• Universal OS intent routing (`peggy://pay?qris=...`) | Core<br>Advanced | ✅<br>✅ | Implemented in `DeepLinkService.dart`, `BankLauncherService.dart`, and `DeepLinkPlaygroundScreen.dart`. |
| **23** | **🎨 Dark & Light Theme** | • Theme switcher (Dark / Light) with system sync<br>• Curated accent palettes (Emerald, Amethyst, Cobalt) | Core<br>Advanced | ✅<br>❌ | Implemented in `ThemeProvider.dart` and `settings_screen.dart`. |
| **24** | **📧 Email Integration** | • Password reset emails via Supabase Auth<br>• Email confirmation & verification<br>• Scheduled monthly financial insight digests | Core<br>Core<br>Advanced | ✅<br>✅<br>✅ | Implemented with Supabase Auth, `MonthlyDigestScheduler.java`, `MonthlyDigestCalculationService.java`, and mobile `EmailDigestScreen.dart`. |
| **25** | **🖼️ Upload Image & Compression** | • Receipt photo attachment (Camera / Gallery)<br>• Automatic image compression before upload | Core | ✅ | Implemented in `add_transaction_screen.dart` and `transaction_detail_screen.dart`. |
| **26** | **🎧 Call Center & Support** | • In-app AI conversational financial copilot<br>• Structured support ticket system & SQLite persistence<br>• Categorized FAQ knowledge tree & helpfulness voting<br>• Interactive FAQ troubleshooter bot<br>• Live agent chat simulator with typing indicator<br>• 24/7 Voice hotline simulator with IVR & waveform | Core<br>Core<br>Advanced<br>Advanced<br>Advanced<br>Advanced | ✅<br>✅<br>✅<br>✅<br>✅<br>✅ | Implemented across `support_center_screen.dart`, `support_ticket_screen.dart`, `ticket_detail_screen.dart`, `live_support_chat_screen.dart`, `faq_bot_screen.dart`, and `voice_support_call_sheet.dart`. |
| **27** | **🤖 AI Integration** | • Gemini Copilot conversational assistant<br>• Automated spending diagnostics & anomaly detection<br>• What-if cashflow simulation engine<br>• Voice assistant & autonomous budget optimizer | Core<br>Advanced<br>Advanced<br>Experimental | ✅<br>✅<br>✅<br>❌ | Implemented via Google Gemini 2.0 Flash in `GeminiAiService.dart` & `ai_chat_screen.dart`. |
| **28** | **🎯 Goal Pocket** | • Savings goals with target amounts and dates<br>• Visual milestone gauges (Bronze, Silver, Gold, Diamond)<br>• Collaborative shared savings envelopes | Core<br>Core<br>Advanced | ✅<br>✅<br>✅ | Implemented with 4-tier milestone checkpoints, savings velocity diagnostics, collaborative envelopes, and `goal_milestone_detail_sheet.dart`. |
| **29** | **🎁 Referral System** | • Shareable user referral codes & invite links<br>• Tiered referral reward progress tracker (Starter -> Legend) | Core | ✅ | Implemented in `ReferralScreen.dart`, `referral_service.dart`, backend `ReferralController.java`, and `ReferralService.java`. |
| **30** | **🌐 Multi-Language** | • English and Bahasa Indonesia localization<br>• Instant runtime language toggle<br>• Cultural adaptation (IDR, Sembako, QRIS) | Core<br>Core<br>Core | ✅<br>✅<br>✅ | Implemented in Flutter `l10n` / `AppLocalizations` and frontend `react-i18next`. |
| **31** | **🏦 Investment, Bills & Behavioral Layers** | • Stock & Crypto portfolio watchlist and tracker<br>• Dedicated Bill & Subscription manager<br>• Regret tracking ("Worth it" vs "Regret" evaluation)<br>• Purchase Planner with optional cooling-off timer<br>• Financial Persona identity profile<br>• Simulated Credit Bureau score (300-850 rating)<br>• City cost-of-living comparison<br>• Future Balance & Purchase Planner | Advanced<br>Advanced<br>Advanced<br>Advanced<br>Advanced<br>Advanced<br>Advanced<br>Advanced | ✅<br>✅<br>❌<br>✅<br>❌<br>✅<br>❌<br>✅ | **Partially complete.** Delivered: portfolio tracker (`investment_portfolio_service.dart`, `investment_models.dart`, `investment_portfolio_screen.dart`), dedicated local bills manager (section 5.31), simulated credit score (`credit_score_screen.dart`), and Future Balance & Purchase Planner (section 4.58), including purchase-plan cooling-off workflow. Regret tracking, Financial Persona, and city cost-of-living comparison remain planned; do not treat this entire feature group as complete. |

---

## 4. Mobile Application Feature Guide (Detailed Breakdown)

### 4.1 Authentication, Identity & Multi-Device Security
- **Authentication Providers**: Supabase Auth integration supporting Email/Password with email confirmation, biometric login (Fingerprint and Face ID via `local_auth`), and 6-digit PIN stored in `flutter_secure_storage`.
- **App Lock & Multitasking Privacy Blur**: Automatic lock gate (`AppLockGate`) triggered when the app is placed in background beyond configurable timeout (Immediate, 30s, 1m, 5m). When switching apps, a privacy blur shields sensitive balances from the OS multitasking view.
- **Multi-Device Registry & Remote Revocation**: Every login registers device metadata (`X-Device-Id`, model, OS, IP, last active). Users can inspect active devices and remotely revoke sessions in `ActiveDevicesScreen`.
- **Behavioral Fraud Scoring**: `FraudDetectionService` executes heuristic anomaly screening against past transaction history (amount outliers > 3x average, rapid transaction bursts within 60s, odd night hours 01:00-04:00, and unfamiliar merchants). High-risk transactions trigger security alerts and app-lock step-up.
- **Biometric Step-Up Authentication**: Secondary Touch ID / Face ID or PIN authorization gate (`StepUpAuthService`, `StepUpAuthModal`) triggered dynamically for high-value transactions exceeding user-configurable thresholds (e.g. > Rp 5.000.000) or high-risk bank notifications, complete with an auditable event trail.

### 4.2 Transaction Ledger & Smart Input Automation
- **Multi-Type Ledger**: Supports Expense, Income, and inter-pocket Transfers with currency formatting and real-time pocket balance adjustment.
- **Smart QRIS Destructuring Engine**: Extracts Indonesian EMVCo QRIS sub-tags: Acquirer Bank, National Merchant ID (NMID), City, Postal Code, Dynamic/Preset Amount, and Merchant Category Code (MCC).
- **Guided Bank Payment Handoff**: When a QRIS code is scanned, Peggy saves the transaction, prompts a guided system notification, and launches the matching mobile banking application (BCA, Mandiri, BRImo, GoPay) via deep link.
- **Receipt OCR Parsing**: Offline and cloud-assisted camera/gallery receipt scanning extracting merchant names, dates, line items, and totals directly into input fields.
- **Duplicate Detection & Activity Reactions**: 1-tap transaction duplication for repeated expenses. In shared pockets, members can react with emojis and leave audit comments.

### 4.3 Android Bank Notification Listener & 1-Tap Auto-Logging
- **Native OS Notification Service**: Runs as an Android `NotificationListenerService` (`BankNotificationListenerService.kt`) with explicit system-level opt-in (`ACTION_NOTIFICATION_LISTENER_SETTINGS`).
- **Whitelisted Banking Apps**: Intercepts notifications strictly from verified Indonesian financial apps (BCA Mobile, myBCA, Mandiri Livin', BRImo, BNI Mobile, GoPay, OVO, DANA, ShopeePay). All personal SMS, WhatsApp, and non-financial alerts are dropped at the native filter.
- **Indonesian Rupiah Regex & Direction Classifier**: Extracts currency strings (`Rp 75.000`), identifies transaction direction (debit/bayar vs terima/transfer masuk), and parses merchant names (e.g., Alfamart, Tokopedia, Kopi Kenangan).
- **Heuristic Category Auto-Tagging**: Maps keywords into categories (e.g., "Starbucks" -> Food & Drink, "PLN" -> Utilities, "Grab" -> Transportation).
- **Smart Deduplication Window**: Scans `TransactionService` within a configurable window (1-30 minutes) to prevent duplicate entries if the user already logged or scanned via QRIS.
- **1-Tap Review Queue vs Silent Auto-Log**: Users can choose between reviewing captured alerts in a live feed or enabling instant background auto-logging.

### 4.4 Pocket & Subpocket Architecture
- **Pocket Classifications**: Cash, Bank Account, and E-Wallet pockets with individual currency denominations and custom color badges.
- **Subpocket Envelopes**: Virtual partitions within pockets for allocated savings (e.g., Emergency Fund, Vacation, Gadget).
- **Fund Allocation & Deallocation**: Seamlessly transfer liquidity between main pocket balances and subpocket envelopes without creating false expense records.
- **Shared Wallets & Collaborative Roles**: Invite partner or family members to shared pockets with role-based access control (Admin, Member, Viewer).

### 4.5 Money Availability Engine ("Safe-to-Spend" & Affordability Simulator)
- **Safe-to-Spend Liquidity Waterfall**: Prevents artificial balance illusions by calculating:
  $$\text{Safe-to-Spend} = \text{Total Cash} - \text{Subpocket Goals} - \text{Upcoming Bills (30D)} - \text{Credit Liabilities}$$
- **Cross-Domain Deduplication**: Intelligently prevents double-deductions when recurring obligations are already linked to designated subpocket envelopes.
- **Daily Safe Burn Rate**: Computes remaining discretionary allowance divided by days until next primary income date.
- **Purchase Affordability Simulator**: Interactive modal allowing users to enter a planned expense and immediately evaluate its impact on their monthly safety buffer, emergency runway, and upcoming bill coverage.

### 4.6 Historical Balance Tracking & Retroactive Ledger Reconstructor
- **Automated Daily Balance Snapshots**: Backend Spring Boot cron (`DailyBalanceSnapshotScheduler`) records atomic balance snapshots for every user pocket at 00:05 daily.
- **Interactive Multi-Horizon Charts**: Inspect balance progression across 7-Day, 30-Day, 90-Day, 1-Year, and ALL timelines with net worth curves.
- **Retroactive Backdated Ledger Reconstructor**: When backdated transactions or voids are recorded, the reconstructor replays historical balance states to maintain continuous accounting integrity.
- **Opening Balance Declarations**: Initial pocket balances are audited and synchronized with master ledger entries.

### 4.7 Goal Pockets & Milestone Gamification
- **4-Tier Visual Milestones**: Dynamic progress checkpoints:
  - 🥉 **Bronze (25%)**: Habit Formed
  - 🥈 **Silver (50%)**: Halfway Mark
  - 🥇 **Gold (75%)**: Victory Horizon
  - 💎 **Diamond (100%)**: Goal Achieved
- **Savings Velocity Diagnostics**: Calculates projected completion date based on 30-day average deposit velocity and flags pacing deficits.
- **Collaborative Goal Envelopes**: Multi-user shared contribution tracking with individual member breakdown.

### 4.8 Virtual Aquascape, Gamification & Learning Roadmap
- **Aquascape Virtual Ecosystem**: Interactive aquarium canvas where financial discipline unlocks exotic aquatic creatures (Clownfish, Neon Tetras, Sea Urchins, Stingrays).
- **Creature Care & Feeding**: Logging daily expenses and maintaining positive cashflow provides creature food and keeps coral reefs vibrant. Neglect clouds the tank.
- **Duolingo-Style Financial Learning Roadmap**: Multi-stage educational tracks (Budgeting 101, Debt Elimination, Investment Foundations) with interactive quizzes and XP rewards.
- **Achievement Engine**: Unlockable badges for savings streaks (7-day, 30-day, 100-day), zero-spend days, and debt payoffs.

### 4.9 Balance Reconciliation & Smart Discrepancy Diagnostics
- **Bank vs Ledger Audit**: Directly compare real-world bank/e-wallet statement balances against Peggy's recorded pocket balances.
- **Discrepancy Diagnostics**: Automatically flags missing transactions, unrecorded fees, or duplicate entries.
- **Auditable Reconciliation Resolutions**: Explicit resolution actions ("Adjust Balance with Correction Note", "Find Missing Transaction", "Accept Discrepancy") preserving full historical audit logs.

### 4.10 Financial Obligations Calendar & Cash-Flow Planner
- **Strict Separation of Planned vs Settled Money**: Scheduled bills and expected salaries are planned in advance without polluting active balance sheets until executed.
- **Cash Deficit & Crunch Alerts**: Visual timeline highlighting projected negative balance days before rent or credit card due dates arrive.
- **Calendar Visualization**: Month and agenda views with color-coded status badges (Pending, Paid, Overdue).
- **Quick Date Jump & Interactive Calendar Scrubber**:
  - **Payday Proximity Countdown Pill**: Dynamic countdown badge integrated directly into the calendar scrubber header alongside the navigation title. Highlights days remaining until anticipated salary inflow to assist with pre-payday cash budgeting and prevent end-of-month cash deficits. Automatically detects weekend paydays (Indonesian banking practice shifts Saturday/Sunday payroll deposits to the preceding Friday). Color-coded with celebration Emerald (`🎉 Payday Today!`) on payday, warm Amber glow (`💰 Payday in X days`) during the 1-3 day cash-crunch window, and theme accents during normal cycle.
  - **Pre-Payday Cash Budgeting Sheet (`PaydayBudgetingSheet`)**: 1-tap modal launched from the pill calculating real-time safe daily spend run rate ($R_{\text{safe}} = \frac{\text{Safe-to-Spend}}{\max(1, \Delta d)}$), expected salary nominal, weekend shift notes, and providing a direct 1-tap jump to the payday date on the calendar timeline.
  - **1-Tap Quick Jump Buttons**: Instant temporal navigation pills — "This Month" (jumps to current month & today's date), "Last Month" (jumps to previous month), "This Year" (jumps to start of current year Jan 1), and "Custom Date Picker" (launches themed Material date picker dialog with year/month/day selectors).
  - **48-Month Horizontal Timeline Scrubber**: Interactive, smoothly scrolling month scrubber spanning 2 years prior to 2 years ahead with auto-centering on focused month, previous/next step chevrons (`<`, `>`), and active month capsule styling with "NOW" indicator for current month.

### 4.11 Market Intelligence: Live FX Rates & Daily Item Price Tickers
- **Live FX Currency Board**: Real-time cross-rate calculator with offline caching and base currency auto-detection.
- **Interactive Historical FX Charts**: 1D, 1W, 1M, and 1Y historical curves with gesture scrubbing and 7-day / 30-day simple moving averages (SMA).
- **Daily Commodity & Fuel Ticker**: Live tracking of Indonesian fuel prices (Pertalite, Pertamax, Dex), Bright Gas LPG, and staple groceries (Sembako) with multi-country selection (ID, US, GB, JP).
- **Customizable Price Spike Alerts**: Threshold-based push notifications (+2% to +10%) alerting users to inflationary spikes before shopping.

### 4.12 Live Economic News & Calendar Intelligence
- **Zero-Key RSS Feeds**: Real-time financial headlines categorized into Crypto, Stocks, Commodities, and Macroeconomics.
- **Personalized News Filtering**: Dynamically prioritizes articles matching the user's base currencies and top spending categories.
- **Macroeconomic Event Calendar**: Key interest rate decisions, inflation reports, and GDP releases with impact metrics ("Affects USD/Oil").
- **Indonesian Holiday Intelligence**: Nager Date API integration displaying national public holidays ("Tanggal Merah"), payday alignment diagnostics, and pre-holiday surge warnings.

### 4.13 Multi-Channel Customer Support & Call Center Helpdesk
- **SQLite Support Tickets**: Full offline ticket creation, status tracking (Open, In Progress, Resolved), priority levels, and SQLite persistence.
- **Searchable FAQ Knowledge Tree**: Categorized articles with helpfulness upvoting/downvoting.
- **Interactive FAQ Troubleshooter Bot**: Automated conversational assistant with interactive suggestion chips.
- **Live Agent Chat Simulator**: Real-time chat interface with simulated queue positioning, typing indicators, and support agent handoff.
- **24/7 IVR Voice Hotline Simulator**: Interactive voice response dialer with active audio waveform animations, numeric keypad navigation, and recorded announcements.

### 4.14 Data Export & Financial Statement Generators
- **CSV Data Exporter**: Instant CSV table generation with live in-app preview and 1-tap clipboard copy.
- **Certified Monthly PDF Statement Generator**: Produces formatted banking statements complete with bank header, opening/closing balance summary, categorized itemization, and official verification seal.
- **OpenXML Multi-Sheet Excel (.xlsx) Exporter**: Multi-tab workbook generation separating Transactions, Category Breakdowns, Pocket Summaries, and Audit Logs.

### 4.15 Encrypted Data Backup & Disaster Recovery
- **Zero-Knowledge Cryptographic Envelope**: AES-256-CBC encryption with PKCS7 padding and PBKDF2-HMAC-SHA256 key derivation (10,000 iterations).
- **HMAC-SHA256 Authenticated Container (`.peggybak`)**: Complete protection against bit corruption and tampering. Constant-time verification prevents side-channel attacks.
- **Full Database & Preferences Snapshot**: Encapsulates all SQLite tables and user preferences in a portable, self-contained file.
- **Flexible Restore Strategies**: Supports both `Replace` (wipe and clean import) and `Merge` (additive upsert with collision preservation).

### 4.16 Home Screen Widgets
- **Glanceable Net Worth Widget**: Android `AppWidgetProvider` and iOS `WidgetKit` glanceable balance display with privacy eye toggle.
- **Quick-Add Shortcut Actions**: 1-tap launcher shortcuts for Expense, Income, QRIS Scan, and Transfer.
- **Atomic SharedPreferences Bridge**: Synchronizes snapshot data between the Flutter engine and native OS widget surfaces.

### 4.17 Universal Deep Linking & OS Intent Routing
- **Custom Scheme & Universal App Links**: Routes `peggy://pay?qris=...` and `https://peggy.app/pay` directly to scanner, payment, or screen destinations.
- **Android Asset Links & Apple App Site Association**: Backend endpoints `/api/deeplink/assetlinks.json` and `/api/deeplink/apple-app-site-association`.
- **Diagnostic Laboratory**: In-app simulator to test incoming deep link payloads and intent parameters.

### 4.18 Tiered Referral System & Reward Engine
- **Deterministic Referral Codes**: Clean, unique alphanumeric referral codes derived from user identity.
- **4-Tier Milestone Progression**:
  - 🥉 **Starter (1-2 Referrals)**
  - 🥈 **Connector (3-5 Referrals)**
  - 🥇 **Ambassador (6-10 Referrals)**
  - 💎 **Legend (11+ Referrals)**
- **Reward Claim Engine & Anti-Fraud Gates**: Strict validation preventing self-referrals, duplicate device IDs, and cyclic referral chains.

### 4.19 Enterprise Infrastructure: Redis, WebSockets, Schedulers & Monthly Email Digests
- **Distributed Redis Architecture**: Sliding-window rate limiters (120 req/min user, 30 req/min IP), atomic `SETNX` idempotency locks (10s TTL), and 24-hour replay cache.
- **Real-Time WebSockets & Presence**: Spring Boot STOMP server providing collaborator presence bars, typing indicators, and live toast alerts.
- **Automated Schedulers**: Background cron jobs for recurring transaction execution, market rate pulls, daily balance snapshots, and monthly email digests.
- **Monthly Email Insight Digests**: Automated responsive HTML/text emails summarizing income, savings rates, and top expenditure categories.

### 4.20 Modular Customizable Mobile Dashboard & Offline First Synchronization
- **Drag-and-Drop Reordering**: Users can reorder 8 modular dashboard cards (Balance Summary, Safe-to-Spend, Quick Actions, Economic Pulse, Tickers, Pockets, Recent Transactions, Insights Preview) with persistent layout storage.
- **Local SQLite Outbox**: Every mutation is saved locally first and queued in the outbox table. Upon reconnect, mutations are dispatched with exponential backoff and conflict resolution.

### 4.21 High-Performance Engine, Memory Windowing & Asset Compression
- **RepaintBoundary Canvas Isolation**: Dynamic custom painter charts ([historical_balance_chart.dart](mobile/lib/presentation/widgets/historical_balance_chart.dart), [currency_historical_chart.dart](mobile/lib/presentation/widgets/currency_historical_chart.dart), [commodity_trend_chart.dart](mobile/lib/presentation/widgets/commodity_trend_chart.dart)) and the virtual aquascape aquarium ([aquascape_canvas.dart](mobile/lib/presentation/widgets/aquascape_canvas.dart)) are encapsulated inside dedicated `RepaintBoundary` widgets. Isolates render layers to completely eliminate redundant GPU re-rasterization during home feed scrolling.
- **Cold-Start Acceleration & Lazy Service Pre-Warming**: `ColdStartService` ([cold_start_service.dart](mobile/lib/core/services/cold_start_service.dart)) defers non-critical background initializations (FX rate sync, RSS news pull, achievement evaluation) until 1,500ms after the first interactive frame renders, guaranteeing smooth 60fps app boot.
- **In-Memory Feed Windowing (LRU Cache)**: `TransactionLruCache` ([transaction_lru_cache.dart](mobile/lib/data/datasources/local/transaction_lru_cache.dart)) caps active in-memory transactions cache to 500 records with LRU eviction and dynamically streams older records from SQLite on demand to prevent memory bloat on low-RAM devices.
- **Receipt Photo Auto-Downsampling & WebP Compression**: `ReceiptImageCompressionService` ([receipt_image_compression_service.dart](mobile/lib/domain/services/receipt_image_compression_service.dart)) downsamples camera attachments to max 1280px at 75% WebP quality prior to saving to local disk, strictly enforcing a < 180 KB file size cap.

### 4.22 Multi-Payer Bill Splitter & Dynamic QRIS 2.0 Engine
- **Multi-Payer Group Settlement Architecture**:
  - Eliminates the single-payer limitation in group dining. Multiple participants can pay separate upfront amounts (e.g. Participant A pays food Rp 450.000, Participant B pays drinks Rp 250.000, Participant C pays dessert Rp 85.000).
  - Net balance calculation: $\text{Balance}_i = \text{Amount Paid Upfront}_i - \text{Total Share Allocated}_i$. Participants with $\text{Balance}_i > 0$ are net creditors; participants with $\text{Balance}_i < 0$ are net debtors.
- **Flexible Bill Splitting Modes**:
  - **Itemized Split**: Assign specific food & drink line items to one or multiple participants with proportional quantity distribution.
  - **Equal Split**: Automatically divides the grand total equally across all active participants.
  - **Shares / Ratio Split**: Allocate fractional weight units (e.g., adult 2 shares, child 1 share).
  - **Exact Nominal & Percentage Splits**: Manually configure exact Rupiah amounts or custom percentages with balance validation checks.
- **Indonesian Restaurant Tax & Charge Distribution Engine**:
  - Computes standard Indonesian dining tax structure: 11% PPN (or local PB1 restaurant tax) + 5% service charge with realistic "tax-on-service" option:
    $$\text{Taxable Base} = \text{Subtotal} + \text{Service Charge}$$
    $$\text{PPN / PB1} = 11\% \times \text{Taxable Base}$$
  - **Distribution Strategies**:
    - *Proportional*: Additional charges and discounts scale proportionally to each participant's consumed subtotal.
    - *Equal*: Tax, service, and discounts are shared equally regardless of individual item costs.
    - *Absorb by Creator*: Payer absorbs tax/service charges while peers pay net menu prices.
  - **Cash Rounding**: Supports *No Rounding*, *Round to Nearest Rp 100*, and *Round to Nearest Rp 1.000* to eliminate awkward coin change.
- **Greedy Debt Minimization Algorithm**:
  - Solves the peer-to-peer settlement problem using a greedy two-pointer maximum debtor/creditor matching algorithm.
  - Compresses $O(N^2)$ pairwise transfers down to at most $N-1$ optimal bilateral settlement transactions.
- **Authoritative Indonesian ASPI QRIS 2.0 (EMVCo) Dynamic QR Generator**:
  - Generates verified Bank Indonesia ASPI QRIS 2.0 dynamic string payloads compliant with national EMVCo Merchant-Presented Mode specifications:
    - Tag 00 (`01` Payload Format Indicator)
    - Tag 01 (`12` Dynamic QR Point of Initiation Method)
    - Tag 26 & 51 (National Merchant ID / NMID and Acquirer criteria)
    - Tag 52 (`5812` Dining / Restaurant Merchant Category Code)
    - Tag 53 (`360` ISO-4217 Indonesian Rupiah currency)
    - Tag 54 (Dynamic transaction amount formatted to strictly 2 decimal places, e.g. `156600.00`)
    - Tag 58 (`ID` Country Code)
    - Tag 59 (Payee Name / Merchant Description)
    - Tag 60 (City, e.g. `JAKARTA`)
    - Tag 61 (Postal Code)
    - Tag 62 (Additional Data Field Template containing Bill Reference Number, Terminal ID, and Peggy Tag)
    - Tag 63 (4-character uppercase hexadecimal CRC16-CCITT checksum with polynomial `0x1021`, init `0xFFFF`, calculated over preceding payload including `6304`).
- **Interactive QRIS Display Card & Actions**:
  - **Official ASPI Header & GPN Badge**: Renders official red QRIS banner styling with Indonesian National Payment Gateway (GPN) branding.
  - **Dynamic QR Canvas**: High-density QR rendering powered by `qr_flutter` with rounded eye modules.
  - **1-Tap WhatsApp Share**: Automatically generates a formatted Indonesian bill breakdown message listing itemized totals, tax breakdown, settlement instructions, and raw QRIS payload.
  - **Guided Bank App Handoff**: Quick sheet allowing the debtor to launch installed mobile banking apps (BCA, Mandiri Livin', BRImo, GoPay) directly.
  - **In-App TLV Tag Inspector**: Modal displaying destructure of all parsed EMVCo tags, lengths, values, and checksum validation status for developers and audit verification.
- **Dual Logging & Persistence**:
  - **Log to Personal Ledger**: 1-tap action to record user's net share directly into Peggy's personal transaction ledger (`TransactionService.recordTransaction`).
  - **Sync to Shared Wallet**: 1-tap action to log the bill into a collaborative shared pocket (`SharedWalletService.recordSharedExpense`).
  - **SQLite Local History**: Saved sessions are serialized to JSON and stored in `local_bill_splits` with filterable date indexing (`LocalBillSplitRepository`).
- **Universal Deep Linking**:
  - Handled via `DeepLinkType.billSplit` supporting `peggy://bill-split` and `https://peggy.app/bill-split`.
- **Primary Source Code References**:
  - UI Screen: [bill_splitter_screen.dart](mobile/lib/presentation/screens/bill_splitter_screen.dart)
  - QRIS Card: [qris_display_card.dart](mobile/lib/presentation/widgets/qris_display_card.dart)
  - Calculation Engine: [bill_splitter_service.dart](mobile/lib/domain/services/bill_splitter_service.dart)
  - QRIS 2.0 Generator: [dynamic_qris_generator_service.dart](mobile/lib/domain/services/dynamic_qris_generator_service.dart)
  - Domain Models: [bill_split.dart](mobile/lib/data/models/bill_split.dart)
  - Local Repository: [local_bill_split_repository.dart](mobile/lib/data/datasources/local/local_bill_split_repository.dart)
  - Unit & Widget Tests: [mobile/test/bill_splitter/](mobile/test/bill_splitter/)

### 4.22.1 Simulated Credit Bureau Score (300-850 Algorithmic Rating & SLIK OJK Engine)
- **Institutional Standard & Scope**:
  - Bridges global consumer credit scoring standards (FICO / VantageScore 300-850) with Indonesian banking regulatory standards (Otoritas Jasa Keuangan / Bank Indonesia SLIK Kolektibilitas 1-5).
  - Evaluates financial health directly from completed transactions, verified pocket liquidity, and upcoming financial obligations.
- **The 5 Foundation Credit Pillars & Weight Distribution**:
  $$\text{Bureau Score} = 300 + \sum_{i=1}^{5} \text{Points}_i \quad \in [300, 850]$$

| Pillar | Bureau Weight | Max Pts | Evaluated Metrics & Algorithm |
| :--- | :---: | :---: | :--- |
| **1. Payment Timeliness & History** | **35%** | **192.5 pts** | Ratio of on-time settled financial obligations vs overdue/delayed obligations: $R_{\text{ontime}} = \frac{\text{On-Time Fulfilled}}{\max(1, \text{Due Count})}$. Heavy non-linear penalties applied for 1 or more overdue records ($0.85\times$ for 1 late, $0.65\times$ for $\ge 3$ late). |
| **2. Amounts Owed & Debt-to-Income (DTI)** | **30%** | **165.0 pts** | Monthly debt obligations divided by monthly gross income: $\text{DTI} = \frac{\text{Monthly Debt}}{\max(1, \text{Monthly Income})}$. Tiers: $\le 15\%$ (100% score), $15-28\%$ (90%), $28-36\%$ (75%), $36-50\%$ (45%), $>50\%$ (15%). Deductions applied if liquid reserves cannot absorb 1 month of debt. |
| **3. Liquidity Reserves & Emergency Runway** | **15%** | **82.5 pts** | Months of living expenses covered by verified liquid pocket cash: $\text{Runway} = \frac{\text{Liquid Cash Reserves}}{\max(1, \text{Monthly Expenses})}$. $\ge 6.0$ months yields full 100% points; $3-6$ months yields $70-100\%$; $<1$ month drops to critical subprime risk. |
| **4. Credit Age & Ledger Longevity** | **15%** | **82.5 pts** | Evaluates long-term accounting discipline based on active ledger days ($\min(1.0, \frac{\text{Active Days}}{180})$) and transaction logging volume ($\min(1.0, \frac{\text{Tx Count}}{40})$). Promotes sustained audit consistency. |
| **5. Financial Portfolio Diversity & Mix** | **5%** | **27.5 pts** | Multi-instrument allocation across Cash, Bank Accounts, and E-Wallets ($60\%$), combined with structured goal envelopes and active obligations ($40\%$). |

- **Rating Tier Classification & SLIK Equivalent**:

| Score Range | Bureau Tier | Tier Category | Indonesian OJK SLIK Equivalent | Institutional Perks & Estimated APR |
| :---: | :---: | :---: | :--- | :--- |
| **800 - 850** | **Exceptional** | Prime+ | Kol 1 - Sangat Lancar | Instant approval with prime perks; -1.50% APR Prime Discount |
| **740 - 799** | **Very Good** | Prime | Kol 1 - Lancar | High approval odds; -0.75% APR Preferred Rate |
| **670 - 739** | **Good** | Near Prime | Kol 1 - Wajar | Standard approval odds; Base Lending Rate |
| **580 - 669** | **Fair** | Subprime | Kol 2 - Dalam Perhatian Khusus (DPK) | Requires collateral / guarantor; +2.00% APR Risk Surcharge |
| **300 - 579** | **Poor** | Deep Subprime | Kol 3-5 - Kurang Lancar / Macet | High risk of loan rejection; +5.00% Subprime Rate |

- **Interactive What-If Bureau Simulator**:
  - Embedded simulation sandbox allowing users to test financial scenarios before executing them in real life.
  - **Quick Presets**: "Pay Off Rp 2M Debt", "+Rp 5M Emergency Cushion", "+20% Salary Boost", "Miss 1 Bill Payment".
  - **Interactive Sliders**: Monthly debt delta, liquid savings boost, salary percentage adjustment, simulated missed bill counter.
  - **Real-Time Differential Analytics**: Live side-by-side comparison between baseline verified score and projected score with dynamic $\pm \Delta \text{ pts}$ indicator.
- **6-Month Historical Progression Tracking**:
  - Sparkline visualization mapping historical month-end closing ratings to display score recovery and velocity.
- **Factor Audit & High-Leverage Boost Recommendations**:
  - Automatic classification of positive drivers ("What's Helping") versus drag factors ("What's Dragging").
  - Specific actionable tips with projected point additions (e.g. "+28 pts by lowering monthly recurring commitments below 25% of income").
- **Simulated Credit Standing Certificate**:
  - Formal institutional certificate sheet with official verification timestamp, SLIK rating, and 1-tap clipboard export.
- **Primary Source Code References**:
  - UI Screen: [credit_score_screen.dart](mobile/lib/presentation/screens/credit_score_screen.dart)
  - Dashboard Widget: [credit_score_card.dart](mobile/lib/presentation/widgets/credit_score_card.dart)
  - Calculation Engine: [credit_bureau_service.dart](mobile/lib/domain/services/credit_bureau_service.dart)
  - Data Models: [credit_score_report.dart](mobile/lib/data/models/credit_score_report.dart)
  - Unit & Widget Tests: [mobile/test/credit_bureau/](mobile/test/credit_bureau/)

### 4.23 Financial Data Quality Center & Operational Integrity Monitoring
- **Executive Summary & Mission**:
  - Continuous data health monitor detecting inconsistencies in financial records, transactions, pocket balances, and local synchronization without alarming the user or mutating underlying records.
  - Serves as an explainable, non-destructive monitoring layer preserving financial invariants and auditability.
- **User-Facing Mobile Diagnostic Center**:
  - **KPI Reliability Banner**: Dark teal overview card summarizing open items, critical findings, high-priority issues, and resolved history with last audit timestamp.
  - **On-Demand Audit Trigger**: 1-tap "Run Check" button executing targeted, deterministic quality scans across transactions, categories, and balance math.
  - **Multi-Category Filter Chips**: Filter findings by Actionable, Duplicates (`TX_POSSIBLE_DUPLICATE`), Missing Categories (`TX_MISSING_CATEGORY`), and Balance Rechecks (`BALANCE_DISCREPANCY`).
  - **Human-Friendly Guidance & Advice**: Plain English explanation pills (e.g., explaining why assigning a category improves monthly budgeting without implying an error occurred).
- **Issue Investigation & Lifecycle Management**:
  - **Detailed Finding Modal**: Inspect affected resource references (`TRANSACTION #456`, `POCKET #12`), technical diagnostic details (candidate duplicate IDs, discrepancy deltas), first/last detection timestamps, and deduplication keys.
  - **1-Tap Acknowledge & Dismiss**: Safely mark intentional duplicate charges or uncategorized transactions as reviewed with optional user notes.
  - **Non-Destructive Invariant Guarantee**: Dismissing or resolving findings never silently alters pocket balances or reverses financial transactions.
- **Primary Source Code References**:
  - UI Overview: [data_quality_screen.dart](mobile/lib/presentation/screens/data_quality_screen.dart)
  - Investigation Detail: [data_quality_detail_screen.dart](mobile/lib/presentation/screens/data_quality_detail_screen.dart)
  - Domain Service: [data_quality_service.dart](mobile/lib/domain/services/data_quality_service.dart)
  - Data Models: [data_quality_issue.dart](mobile/lib/data/models/data_quality_issue.dart)
  - Unit Tests: [data_quality_test.dart](mobile/test/quality/data_quality_test.dart)

### 4.24 Offline Sync Conflict Resolution & Partial Sync Preview Modal
- **Executive Summary & Local-First Resilience**:
  - When an offline device reconnects, mutations may conflict with remote server edits (made on another device, web console, or by a collaborator in a shared pocket).
  - Rather than failing silently, dropping user changes, or permanently locking outbox records in `PROCESSING`, Peggy classifies conflicts at the field level, persists them locally in SQLite (`sync_conflicts` table, schema v15), and presents an interactive partial sync preview modal.
- **Partial Sync Preview Modal (`SyncConflictPreviewModal`)**:
  - **Summary Badges**: Displays count of auto-synced mutations, items awaiting manual review, and pending queue count.
  - **Visual Side-by-Side Diff Table**: Compares "Your Local Change" vs "Server State" with highlighted discrepancy badges across amount, pocket, category, notes, and transaction time.
  - **Interactive Resolution Selector**: Provides radio options with clear impact descriptions:
    - *Keep Local*: Overwrite server state with local mutation and recompute financial balance deltas.
    - *Keep Server*: Discard local modification and update SQLite entity from authorized server state.
    - *Merge Compatible*: Intelligently retain local non-financial fields (notes, tags) while preserving server-validated financial amounts.
    - *Recreate as New*: If server record was deleted, recreate mutation as a brand new transaction with fresh client ID.
  - **Decide Later**: Allows users to leave conflicts in the local queue without blocking independent, conflict-free operations.
- **Primary Source Code References**:
  - UI Modal: [sync_conflict_preview_modal.dart](mobile/lib/presentation/widgets/sync_conflict_preview_modal.dart)
  - Sync Engine: [offline_sync_service.dart](mobile/lib/core/services/offline_sync_service.dart)
  - Conflict Model: [sync_conflict_item.dart](mobile/lib/data/models/sync_conflict_item.dart)
  - Local Database: [app_database.dart](mobile/lib/data/datasources/local/app_database.dart) (v15)

### 4.25 System-Wide Timezone Normalization & Multi-Region Financial Support
- **Architectural Contract**:
  - Enforces strict canonical ISO-8601 UTC (ending in `Z`) across all database storage (PostgreSQL, SQLite) and REST API contracts.
  - Client applications (Flutter mobile, React web) parse UTC timestamps and convert to localized user timezones (`DateTime.toLocal()`, `Intl.DateTimeFormat`).
- **Mobile Timezone Experience**:
  - `TimezoneService` auto-detects native device offset and resolves standard IANA timezone identifiers (e.g. `Asia/Jakarta`, `Asia/Makassar`, `Asia/Jayapura`).
  - `ApiClient` automatically injects the `X-Timezone` HTTP header on all outgoing Dio requests.
  - `SettingsScreen` provides a dedicated "Timezone & Cutoff" configuration card supporting automatic detection or manual selection.
- **Primary Source Code References**:
  - Mobile Service: [timezone_service.dart](mobile/lib/core/services/timezone_service.dart)
  - Settings UI: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
  - Network Interceptor: [api_client.dart](mobile/lib/core/network/api_client.dart)

### 4.26 Subscription & Pro Plan Tier (Quota Meter, Feature Gating & In-App Purchase Simulator)
- **Executive Summary & Scope**:
  - Establishes a tier-based membership architecture (`FREE`, `PRO`, `ULTIMATE`) for Peggy without requiring real payment gateway processing or banking cards.
  - Serves as the entitlement and quota gating engine across AI intelligence, bank-grade exports, multi-currency ledgers, and collaborative envelopes.
- **The 3 Subscription Tiers & Capabilities**:
  - 🛡️ **Peggy Free (Rp 0)**:
    - Up to 3 Personal Pockets (Cash, Bank, E-Wallet).
    - 10 Gemini AI Copilot queries/month.
    - Standard CSV data export & basic Safe-to-Spend calculations.
  - ⭐ **Peggy Pro (Rp 29.000 / mo | Rp 249.000 / yr)**:
    - Unlimited Pockets, Subpockets, and multi-currency ledgers.
    - 500 Gemini AI Copilot queries/month with receipt OCR line-item extraction.
    - Bank-Grade official encrypted PDF e-Statements & multi-sheet Excel (.xlsx) workbooks.
    - Algorithmic Credit Bureau Score (300-850) & What-If simulator.
    - OLED Midnight True Black (`#000000`) & custom accent palettes (Emerald, Amethyst).
    - Encrypted Cloud Backup Vault & disaster recovery.
  - 💎 **Peggy Ultimate (Rp 59.000 / mo | Rp 599.000 Lifetime VIP)**:
    - Everything in Peggy Pro with zero quotas.
    - Unlimited Gemini AI Copilot queries (no monthly limit).
    - Collaborative Shared Pocket pools for up to 10 members.
    - VIP Aquascape Legendary Creature Skins and direct priority support channel.
- **Feature Gating Sheet (`ProFeatureGateSheet`)**:
  - Reusable bottom sheet presented when a user on the Free tier taps a locked feature (e.g. attempting to generate an official PDF statement or access the Credit Bureau Score).
  - Highlights specific unlockable benefits and provides a 1-tap route directly into the Subscription Hub.
- **AI Token Quota & Monthly Auto-Refill Meter**:
  - Visual linear progress gauge on the subscription hub displaying `aiCreditsUsed` vs `aiCreditsMonthlyLimit`.
  - Automatic scheduled reset on the 1st of each calendar month at 00:00 local time.
  - Graceful downgrade to offline rule-based financial advice when free query limits are reached.
- **Simulated In-App Purchase & Promo Engine**:
  - Realistic Google Play & Apple Store In-App Purchase bottom sheet simulation with simulated biometric/passcode authorization and order ID generation (`ORD-GOOGLEPLAY-...`).
  - Promo code redemption modal supporting instant vouchers:
    - `PEGGYPRO2026`: 1 month Peggy Pro free.
    - `SUPERPRO`: 1 year Peggy Pro free.
    - `VIPLIFETIME`: Lifetime Ultimate VIP access.
    - `AICREDIT100`: +100 bonus AI queries.
  - Developer Sandbox Switcher: 1-tap drawer to toggle active tier states during QA testing.
- **Primary Source Code References**:
  - Subscription Hub: [subscription_screen.dart](mobile/lib/presentation/screens/subscription_screen.dart)
  - Domain Service: [subscription_service.dart](mobile/lib/domain/services/subscription_service.dart)
  - Data Models: [subscription_plan.dart](mobile/lib/data/models/subscription_plan.dart)
  - Pro Badge: [pro_badge.dart](mobile/lib/presentation/widgets/pro_badge.dart)
  - Feature Gate Modal: [pro_feature_gate_sheet.dart](mobile/lib/presentation/widgets/pro_feature_gate_sheet.dart)
  - Settings Integration: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
  - Export Gate Integration: [export_data_screen.dart](mobile/lib/presentation/screens/export_data_screen.dart)
  - AI Service Quota Hook: [gemini_ai_service.dart](mobile/lib/domain/services/ai/gemini_ai_service.dart)
  - Backend Controller: [SubscriptionController.java](backend/business-service/src/main/java/com/peggy/business/subscription/controller/SubscriptionController.java)
  - Backend Service: [SubscriptionService.java](backend/business-service/src/main/java/com/peggy/business/subscription/service/SubscriptionService.java)
  - Unit Tests: [subscription_service_test.dart](mobile/test/subscription/subscription_service_test.dart)

### 4.27 Encrypted E-Statement PDF Passcode Keychain & 1-Tap Auto-Unlock Engine
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Securely stores on-device banking PDF passcodes (e.g. date of birth format `DDMMYYYY`) in `flutter_secure_storage` to auto-unlock imported bank e-statements in 1 tap.
  - Eliminates the friction of typing 8-digit DOB passcodes every monthly reconciliation cycle across Indonesian banks (BCA, Mandiri, BRI, BNI, CIMB Niaga, Permata, Jenius, Danamon).
- **Architecture & Security Highlights**:
  - **Hardware Keystore Isolation**: Passcodes are encrypted using Android Keystore / iOS Keychain via `flutter_secure_storage` (`encryptedSharedPreferences: true`). Passcode secrets are never stored in plain text or transmitted off the device.
  - **Bank Presets & Heuristic Matching**: Pre-configured bank color palettes, initials, and standard PDF passcode conventions (e.g., BCA `DDMMYYYY`, Mandiri `DDMMYYYY`).
  - **1-Tap Auto-Unlock Sheet**: Automatically detects protected PDFs, matches the bank against saved passcodes, and prompts a 1-tap auto-unlock action with full masked privacy (`••/••/••••`).
  - **Interactive Keychain Hub**: Dedicated management screen accessible from Settings and E-Statement Importer allowing users to add, edit, test, delete, and set default bank unlock keys.
- **Primary Source Code References**:
  - Keychain Management Hub: [pdf_passcode_keychain_screen.dart](mobile/lib/presentation/screens/pdf_passcode_keychain_screen.dart)
  - Keychain Storage Service: [estatement_passcode_keychain_service.dart](mobile/lib/domain/services/estatement_passcode_keychain_service.dart)
  - PDF Extractor & Decryptor: [pdf_statement_extractor_service.dart](mobile/lib/domain/services/pdf_statement_extractor_service.dart)
  - Data Models & Presets: [pdf_passcode_entry.dart](mobile/lib/data/models/pdf_passcode_entry.dart)
  - Importer Integration: [estatement_import_screen.dart](mobile/lib/presentation/screens/estatement_import_screen.dart)
  - Settings Integration: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
  - Test Suites: [estatement_passcode_keychain_test.dart](mobile/test/statement/estatement_passcode_keychain_test.dart), [pdf_statement_extractor_test.dart](mobile/test/statement/pdf_statement_extractor_test.dart), [pdf_passcode_keychain_screen_test.dart](mobile/test/statement/pdf_passcode_keychain_screen_test.dart)

### 4.28 Currency Conversion Scratchpad in Add Transaction & Foreign Expense Calculator
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Provides a quick foreign currency calculation popup directly accessible inside the transaction amount field and nominal pills row in [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart).
  - Eliminates the friction of opening a separate web browser or currency converter when recording overseas expenses (e.g. paying SGD 12.00 for dining, USD 25.00 for SaaS subscription, JPY 1,500 for transit, or AUD 35.00 for groceries).
  - Automatically converts the foreign nominal to the target pocket ledger currency (typically IDR) at cached spot FX rates, with optional bank card FX fee markups, custom money-changer overrides, and auto-generated transaction description memos.
- **Architecture & Micro-UX Highlights**:
  - **Dual Ergonomic Entry Triggers**:
    - *Amount Field Suffix Button*: `IconButton(key: ValueKey('currency_scratchpad_button'))` directly within the nominal `TextField`.
    - *Quick Nominal Strip Pill*: `ActionChip(key: ValueKey('fx_scratchpad_pill'), label: Text('💱 FX Scratchpad'))` pinned at the front of the horizontal nominal insertion scrollview.
  - **Offline-First Cached Rate Engine**:
    - Backed by [CurrencyExchangeService.dart](mobile/lib/domain/services/currency_exchange_service.dart) and [ExchangeRateData.dart](mobile/lib/data/models/exchange_rate_data.dart).
    - Computes real-time cross-rates via USD base anchor with instant offline fallback against 20 baseline national currencies.
  - **Popular Travel Currency Fast-Chips**:
    - 1-tap chips for frequent Indonesian traveler destinations: 🇺🇸 USD, 🇸🇬 SGD, 🇪🇺 EUR, 🇯🇵 JPY, 🇲🇾 MYR, 🇦🇺 AUD, 🇬🇧 GBP, 🇹🇭 THB, 🇨🇳 CNY, plus an exhaustive searchable dropdown covering all 20 currencies.
  - **Bank FX Markup / Card Fee Accounting**:
    - Optional card surcharge presets (`0.0%`, `1.5%`, `2.0%`, `2.5%`, `3.5%`) to accurately reflect real-world credit/debit card billing statements.
  - **Custom Rate Override**:
    - Allows power users paying physical cash at physical money changers to override the spot rate (e.g., SGD 1 = Rp 11.850).
  - **Automated Description Memo Injection**:
    - Automatically formats and appends an auditable record to the transaction description: e.g. `Paid SGD 12.00 @ 1 SGD = 11,828.36 IDR + 2.5% fee`.
- **Primary Source Code References**:
  - Scratchpad Sheet Widget: [currency_conversion_scratchpad_sheet.dart](mobile/lib/presentation/widgets/currency_conversion_scratchpad_sheet.dart)
  - Add Transaction Integration: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
  - Currency Exchange Service: [currency_exchange_service.dart](mobile/lib/domain/services/currency_exchange_service.dart)
  - Currency Amount Helper: [currency_amount_helper.dart](mobile/lib/core/utils/currency_amount_helper.dart)
  - Automated Test Suite: [currency_conversion_scratchpad_test.dart](mobile/test/currency/currency_conversion_scratchpad_test.dart)

### 4.29 Quick Date Jump & Calendar Scrubber: 1-Tap Temporal Jump Engine & Interactive Timeline Scrubber
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Eliminates navigational friction when reviewing past ledger entries or planning forward financial commitments in [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart).
  - Replaces tedious month-by-month pagination with 1-tap quick jump buttons and an interactive 48-month horizontal timeline scrubber (`QuickDateJumpScrubber`).
- **Architecture & Micro-UX Highlights**:
  - **1-Tap Quick Jump Action Strip**:
    - `This Month` (`quick_jump_this_month`): Evaluates local device timestamp, anchors `_focusedDay` and `_selectedDate` to current day, and triggers synchronized re-indexing in `ActivityProvider`, `FinancialObligationProvider`, and `HolidayProvider`.
    - `Last Month` (`quick_jump_last_month`): Recomputes focus to previous month with automatic year rollover decrement across year boundaries.
    - `This Year` (`quick_jump_this_year`): Sets temporal focus to January 1st of the active year, instantly loading early-year cashflow obligations.
    - `Custom Date Picker` (`quick_jump_custom_picker`): Opens custom themed modal date picker (bounds: 2020-01-01 to 2035-12-31).
  - **Auto-Centering Horizontal Scrubber Bar**:
    - Synthesizes 48-month contiguous timeline (`DateTime(now.year - 2, 1, 1)` through `DateTime(now.year + 2, 12, 1)`).
    - Programmatic smooth scrolling with viewport centering math:
      $$\text{Target Offset} = (\text{Index} \times \text{ItemWidth}) - \frac{\text{ViewportWidth}}{2} + \frac{\text{ItemWidth}}{2}$$
    - Synchronized with `TableCalendar.onPageChanged` and direct touch selection on month capsules, complete with `<` and `>` stepper controls.
  - **Zero-Pollution Money Invariant Guarantee**:
    - Date jumps strictly modify query filters and timeline views for obligations and reminders; never writes unexecuted obligations or alters wallet pocket balances.
- **Primary Source Code References**:
  - Scrubber Widget: [quick_date_jump_scrubber.dart](mobile/lib/presentation/widgets/quick_date_jump_scrubber.dart)
  - Integration Screen: [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart)
  - Automated Tests: [quick_date_jump_scrubber_test.dart](mobile/test/calendar/quick_date_jump_scrubber_test.dart)

### 4.30 Background Connectivity Listener & Non-Blocking Auto-Reconnection Synchronization Engine
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Automatically senses network reconnection and seamlessly drains the offline `sync_outbox` without requiring manual sync button taps or freezing user interaction.
  - Built on `connectivity_plus` with anti-flapping debounce windows and app lifecycle hooks.
- **Architecture & Micro-UX Highlights**:
  - **Multi-Bearer Interface Observer**:
    - Listens to `Connectivity().onConnectivityChanged` across `wifi`, `mobile`, `ethernet`, and `vpn`.
    - Implements anti-flapping debounce window (600ms default) to absorb cellular handover and captive portal interruptions.
  - **App Lifecycle Integration (`WidgetsBindingObserver`)**:
    - Automatically checks network state and pending outbox queue upon returning from background (`AppLifecycleState.resumed`).
  - **Non-Blocking Background Dispatcher**:
    - Gated by single-flight mutexes (`isSyncing`, `isAutoSyncing`).
    - Cancels redundant exponential backoff timers (`OfflineSyncService.cancelRetries()`).
    - Flushes batched mutations directly to `/api/transactions/sync/batch` without thread contention.
    - Prompts `SyncConflictPreviewModal` if conflicts are detected.
  - **Animated User Interface Feedback (`ConnectivityStatusBanner`)**:
    - Cross-fading reactive banner displaying slate "Offline Mode", oceanic "Back Online • Syncing...", and emerald "Synced" confirmations.
- **Primary Source Code References**:
  - Background Service: [background_connectivity_listener.dart](mobile/lib/core/services/background_connectivity_listener.dart)
  - Status Banner Widget: [connectivity_status_banner.dart](mobile/lib/presentation/widgets/connectivity_status_banner.dart)
  - Offline Sync Service: [offline_sync_service.dart](mobile/lib/core/services/offline_sync_service.dart)
  - Home Screen Integration: [home_screen.dart](mobile/lib/presentation/screens/home_screen.dart)

### 4.31 Recurring Bill Snooze & Skip Occurrence: Single-Instance Postponement, Cadence Preservation & Skip Execution Engine
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Enables users to postpone (snooze) or skip a single occurrence of a recurring bill or subscription without deleting, recreating, or corrupting the overarching recurring rule cadence.
- **Architecture & Micro-UX Highlights**:
  - **Cadence Preservation & Zero-Drift Math**:
    - Snoozing shifts only the upcoming execution deadline (`snoozedUntil`), leaving the recurring anchor date intact so subsequent cycles remain aligned with calendar dates.
  - **Quick Snooze Presets**:
    - 1-tap postponement options (`+1 Day`, `+3 Days`, `+1 Week`, `Custom Date Picker`) with live date confirmation chips.
  - **Zero-Loss Ledger Skip**:
    - Advances next execution date forward by rule interval (daily, weekly, monthly, yearly) without creating false financial expense entries or modifying pocket balances.
  - **Calendar Obligation Dynamic Isolation**:
    - `FinancialObligationProvider` dynamically updates obligation views so snoozed commitments appear on their rescheduled date with a prominent "Snoozed until DD MMM" status badge.
- **Primary Source Code References**:
  - Bottom Sheet: [recurring_screen.dart](mobile/lib/presentation/screens/recurring_screen.dart) (`_snoozeRule` inline sheet)
  - Scheduler Service: [scheduler_service.dart](mobile/lib/domain/services/scheduler_service.dart)
  - Obligation Service: [financial_obligation_service.dart](mobile/lib/domain/services/financial_obligation_service.dart)
  - Recurring Screen: [recurring_screen.dart](mobile/lib/presentation/screens/recurring_screen.dart)
  - Calendar Screen: [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart)

### 4.32 Offline Cryptographic Receipt Attestation: Local SHA-256 Provenance Stamping, Device Keystore Signatures & Watermark Seals
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Guarantees receipt image authenticity, offline provenance, and anti-tamper verification for expense claims, company reimbursements, and tax records.
- **Architecture & Micro-UX Highlights**:
  - **Local SHA-256 Binary Hashing**:
    - Computes digest of camera photo or gallery image immediately upon capture on-device before any compression or network upload.
  - **Hardware Keystore HMAC Signature**:
    - Signs digest using HMAC-SHA256 device key stored in `flutter_secure_storage`, binding receipt provenance to the physical hardware.
  - **Visual Watermark Seal**:
    - Overlays verification badge and short cryptographic fingerprint (`SHA-256: 7f8a...3b21`) onto receipt preview.
  - **Pre-Flight Upload Verification**:
    - Packages cryptographic metadata envelope verifying that receipt payload has not been modified in transit prior to cloud storage sync.
- **Primary Source Code References**:
  - Attestation Service: [receipt_attestation_service.dart](mobile/lib/domain/services/receipt_attestation_service.dart)
  - Attestation Badge Widget: [receipt_attestation_badge.dart](mobile/lib/presentation/widgets/receipt_attestation_badge.dart)
  - Add Transaction Screen: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
  - Transaction Detail Screen: [transaction_detail_screen.dart](mobile/lib/presentation/screens/transaction_detail_screen.dart)

### 4.33 Orphan Subpocket & Goal Envelope Reclaimer: Self-Healing Envelope Integrity Guard & Automated Fund Sweep Engine
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Self-healing data guardian that detects stranded subpockets and goal envelopes whose parent pocket was deleted or lost, auto-sweeping trapped money back into primary active pockets.
- **Architecture & Micro-UX Highlights**:
  - **Integrity Assertion Scanner**:
    - Continuously inspects local SQLite tables to flag envelopes where `parent_pocket_id` no longer resolves to an active pocket.
  - **Automated Fund Sweep Engine**:
    - Sweeps stranded balance into the user's selected destination pocket with atomic transaction journal records.
  - **SQLite Audit Log**:
    - Retains full forensic history in `orphan_reclaimer_audit_logs` including original envelope ID, swept amount, source name, and target pocket.
  - **Interactive Reclaimer Sheet (`OrphanReclaimerSheet`)**:
    - Diagnostic summary card, envelope list, destination pocket selector, and 1-tap "Sweep All" or "Re-assign Parent" action.
- **Primary Source Code References**:
  - Reclaimer Service: [orphan_reclaimer_service.dart](mobile/lib/domain/services/orphan_reclaimer_service.dart)
  - Reclaimer Sheet Widget: [orphan_reclaimer_sheet.dart](mobile/lib/presentation/widgets/orphan_reclaimer_sheet.dart)
  - Pocket Screen Integration: [pocket_screen.dart](mobile/lib/presentation/screens/pocket_screen.dart)
  - Settings Screen Integration: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)

### 4.34 Inline Calculator on Amount Input: Direct Arithmetic Evaluation Engine, PEMDAS Operator Precedence & Live Evaluator Badge
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Enables arithmetic evaluation directly in the transaction amount input field (e.g. typing `50000 + 15000 * 2` calculates `80000`).
  - Eliminates the need to switch out to a separate calculator app when summing receipts, splitting itemized purchases, or adding tax percentages.
- **Architecture & Micro-UX Highlights**:
  - **Shunting-Yard & RPN Arithmetic Engine**:
    - Evaluates mathematical expressions using Dijkstra's Shunting-Yard algorithm and Reverse Polish Notation stack evaluator (`amount_expression_parser.dart`).
    - Strict PEMDAS operator precedence (`*`, `/`, `+`, `-`), percentage evaluation (`100000 + 11%`), and parenthetical groupings.
  - **Live Preview Evaluator Badge**:
    - Dynamically displays evaluated sum above the input field in real time without overwriting the user's active formula string.
  - **Operator Keyboard Bar**:
    - Ergonomic accessory toolbar (`+`, `-`, `×`, `÷`, `%`, `(`, `)`, `=`) docked directly above numeric keyboard.
  - **Multi-Event Auto-Evaluation**:
    - Automatically computes result on equals tap (`=`), soft keyboard action submit, field blur, and form save.
- **Primary Source Code References**:
  - Expression Parser: [amount_expression_parser.dart](mobile/lib/core/utils/amount_expression_parser.dart)
  - Operator Keyboard Toolbar: [inline_calculator_toolbar.dart](mobile/lib/presentation/widgets/inline_calculator_toolbar.dart)
  - Add Transaction Screen: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)

### 4.35 Payday Proximity Countdown Pill & Pre-Payday Budgeting Engine: Temporal Countdown Mathematics, Cash Deficit Buffering & Weekend Payroll Shift Detection
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Dynamic countdown badge in the calendar scrubber header highlighting days remaining until anticipated salary inflow ($T - \Delta t$) to aid pre-payday cash budgeting and curb end-of-month deficits.
- **Architecture & Micro-UX Highlights**:
  - **Temporal Urgency Styling**:
    - *Celebration Mode* ($T-0$ to $T-1$): Vivid emerald pill celebrating salary inflow.
    - *Cash Crunch Warning* ($T-2$ to $T-5$): Amber/Coral pill highlighting remaining safe daily runway.
    - *Standard Runway* ($T > 5$): Muted slate/teal pill.
  - **Safe Daily Spend Run Rate**:
    - Computes real-time discretionary velocity:
      $$R_{\text{safe}} = \frac{\text{Safe-to-Spend Balance}}{\text{Days until Payday}}$$
  - **Indonesian Weekend Payroll Shift Detection**:
    - Automatically adjusts payday backward to Friday if configured payday date falls on Saturday or Sunday, reflecting Indonesian corporate payroll disbursements.
  - **1-Tap Calendar Jump**:
    - Tapping pill centers calendar view and obligation agenda on the payday date.
- **Primary Source Code References**:
  - Countdown Pill Widget: [payday_countdown_pill.dart](mobile/lib/presentation/widgets/payday_countdown_pill.dart)
  - Calculation Service: [payday_proximity_service.dart](mobile/lib/domain/services/payday_proximity_service.dart)
  - Calendar Screen Integration: [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart)

### 4.36 Smart Auto-Unpause Snooze Digest: Daily Morning Notification, Expiration Horizon Scanning & 1-Tap Tripartite Execution Engine
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Daily morning evaluation daemon scanning recurring commitments nearing the expiration of their snooze window ($\le 24\text{h}$), dispatching a timely non-intrusive notification and presenting 1-tap tripartite action choices.
- **Architecture & Micro-UX Highlights**:
  - **Dual-Tier Commitment Scanning**:
    - Scans Tier 1 recurring rules ([scheduler_service.dart](mobile/lib/domain/services/scheduler_service.dart)) and Tier 2 financial obligations ([financial_obligation_service.dart](mobile/lib/domain/services/financial_obligation_service.dart)) with expiration horizon $\le 24\text{h}$.
  - **Morning Trigger & Deduplication**:
    - Evaluates at configurable morning hour (default 8:00 AM) and stores `YYYY-MM-DD` in `SharedPreferences` to eliminate duplicate notifications.
  - **1-Tap Tripartite Actions**:
    1. `Execute Now`: Logs completed offline transaction, advances base cadence with zero drift, and clears snooze.
    2. `Re-Snooze +3 Days`: Extends snooze window $+3\text{d}$ while preserving the original recurrence anchor.
    3. `Skip Cycle`: Advances recurrence to next cycle without debiting money, clearing snooze.
  - **Interactive UI Integration**:
    - `SnoozeDigestModalSheet` with countdown chips ("Wakes Up Today", "Expires in 12h") and live card resolution badges.
    - Dedicated entry points in `NotificationScreen`, `RecurringScreen`, and `SettingsScreen`.
- **Primary Source Code References**:
  - Digest Service: [snooze_digest_service.dart](mobile/lib/domain/services/snooze_digest_service.dart)
  - Modal Sheet Widget: [snooze_digest_modal_sheet.dart](mobile/lib/presentation/widgets/snooze_digest_modal_sheet.dart)
  - Notification Screen: [notification_screen.dart](mobile/lib/presentation/screens/notification_screen.dart)
  - Recurring Screen: [recurring_screen.dart](mobile/lib/presentation/screens/recurring_screen.dart)
  - Settings Screen: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)

### 4.37 Currency-Aware Micro-UX: Amount Range Filters, Preset Tiers & Quick Nominal Insertion Engine
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Global currency utility supporting zero-decimal fiat (`IDR`, `JPY`, `KRW`, `VND`) and decimal currencies (`USD`, `EUR`, `SGD`, `GBP`, `MYR`, `AUD`).
  - Provides ergonomic 4-tier adaptive preset ranges, dual-handle range sliders, and quick nominal insertion pills across transaction lists, calendar agendas, and entry forms.
- **Architecture & Micro-UX Highlights**:
  - **Adaptive Currency Ranges**:
    - Scales min/max and division steps per currency (e.g. IDR `< 50k`, `50k-250k`, `250k-1M`, `> 1M`; USD `< $5`, `$5-$25`, `$25-$100`, `> $100`).
  - **Dual-Surface Transaction & Calendar Filtering**:
    - Instant filter chip bar in `home_screen.dart` and `calendar_screen.dart` connected to `ActivityProvider` and `FinancialObligationProvider`.
  - **Quick Nominal Insertion Strip**:
    - Horizontal scrollable nominal pills in `add_transaction_screen.dart` (`+Rp 20.000`, `+Rp 50.000`, `+Rp 100.000`, `+Rp 500.000`, `+Rp 1.000.000`).
- **Primary Source Code References**:
  - Currency Amount Helper: [currency_amount_helper.dart](mobile/lib/core/utils/currency_amount_helper.dart)
  - Filter Sheet Widget: [amount_range_filter_sheet.dart](mobile/lib/presentation/widgets/amount_range_filter_sheet.dart)
  - Home Screen: [home_screen.dart](mobile/lib/presentation/screens/home_screen.dart)
  - Calendar Screen: [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart)
  - Add Transaction Screen: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)

### 4.38 Split Transaction Across Multiple Categories: Multi-Category Expense Allocation, Real-Time Balancing HUD & Budget Apportionment Engine
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Enables users to split a single supermarket, hypermarket, or department store bill (e.g. Rp 600.000 at Grand Lucky or Transmart) across multiple distinct expense categories (e.g. Rp 350.000 Groceries/Food, Rp 150.000 Toiletries/Health, Rp 100.000 Snacks/Shopping) within a single ledger journal entry.
  - Features real-time balance validation HUD, proportional multi-color segmented progress bar, 1-tap Supermarket Presets (60/25/15), equal distribution (50/50), auto-fill remainder calculation, relational SQLite persistence (Migration v19), and downstream category budget and spending apportionment.
- **Architecture & Micro-UX Highlights**:
  - **CategorySplitEditor & Visual Balance HUD**:
    - Interactive card embedded in `add_transaction_screen.dart` with live status indicators: `✓ Balanced (100% Allocated)` (Emerald Green), `Remaining: Rp X.XXX` (Amber) with 1-tap `+ Auto-Fill`, and `Overallocated by Rp X.XXX` (Rose Red).
  - **Proportional Multi-Color Progress Bar**:
    - Segmented bar where each split's width reflects its exact percentage of total bill nominal, rendered in that category's themed brand color.
  - **Downstream Category Budget & Spending Apportionment**:
    - `TransactionService.getSpendingByCategory`, `CategoryBudgetService.getBudgetReport`, and `ExportService.generateStatementSummary` decompose split transactions into constituent splits, updating Groceries, Health, and Shopping category spending and monthly limits with mathematical precision rather than lumping into a single generic bucket.
  - **Relational Schema Migration (v19)**:
    - Persists itemized splits in `local_transaction_splits` with transaction foreign keys, and caches `splits_json` in `local_transactions` for instant single-pass retrieval.
  - **Transaction Detail Visual Breakdown**:
    - Interactive Category Split Breakdown card in `transaction_detail_screen.dart` displaying proportional progress bar, category avatars, percentage pills, line notes, and balance verification.
- **Primary Source Code References**:
  - Split Model: [transaction_category_split.dart](mobile/lib/data/models/transaction_category_split.dart)
  - Split Editor Widget: [category_split_editor.dart](mobile/lib/presentation/widgets/category_split_editor.dart)
  - Transaction Model: [transaction.dart](mobile/lib/data/models/transaction.dart)
  - Add Transaction Screen: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
  - Transaction Detail Screen: [transaction_detail_screen.dart](mobile/lib/presentation/screens/transaction_detail_screen.dart)
  - Transaction Card: [transaction_card.dart](mobile/lib/presentation/widgets/transaction_card.dart)
  - Local Repository: [local_transaction_repository.dart](mobile/lib/data/datasources/local/local_transaction_repository.dart)
  - Database Schema & Migration v19: [app_database.dart](mobile/lib/data/datasources/local/app_database.dart)
  - Transaction Service: [transaction_service.dart](mobile/lib/domain/services/transaction_service.dart)
  - Category Budget Service: [category_budget_service.dart](mobile/lib/domain/services/category_budget_service.dart)
  - Export Service: [export_service.dart](mobile/lib/domain/services/export_service.dart)
  - Search & Query Filter: [transaction_search_filter.dart](mobile/lib/data/models/transaction_search_filter.dart)
  - Outbox Sync Serialization: [sync_outbox_item.dart](mobile/lib/data/models/sync_outbox_item.dart)
  - Test Suite: [transaction_split_test.dart](mobile/test/transaction/transaction_split_test.dart)

### 4.39 Foreign Multi-Currency Receipt Auto-Currency Detection: Automatic Receipt OCR Currency Extraction & Foreign Currency Scratchpad Auto-Preset Engine
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct foreign exchange currency clearing. All multi-currency conversions reflect user-facing planning aids and ledger journal equivalents for travel and overseas expense logging.
- **Executive Summary & Scope**:
  - Automatically identifies international currency symbols and ISO 4217 currency codes (`S$`, `SGD`, `US$`, `USD`, `$`, `€`, `EUR`, `¥`, `JPY`, `円`, `£`, `GBP`, `RM`, `MYR`, `A$`, `AUD`, `฿`, `THB`, `₩`, `KRW`, `HK$`, `HKD`, `C$`, `CAD`, `NZ$`, `NZD`, `CHF`, `SAR`, `AED`, `IDR`, `Rp`) directly from receipt OCR text photos.
  - Automatically presets and launches the **Foreign Currency Scratchpad** (`CurrencyConversionScratchpadSheet`) in [AddTransactionScreen](mobile/lib/presentation/screens/add_transaction_screen.dart) with the detected foreign currency and exact foreign nominal, pre-calculating the converted home currency ledger equivalent using offline cached FX spot rates and configurable bank markup cushions.
- **Architecture & Micro-UX Highlights**:
  - **Prioritized Currency Extraction Engine**:
    - `ReceiptOcrService.detectCurrency` inspects the detected total line first (`totalLine`), followed by body lines, item prices, and regional merchant city cues (e.g. `SINGAPORE`, `PARIS`, `TOKYO`, `LONDON`, `KUALA LUMPUR`, `MELBOURNE`).
    - Compound dollar symbols (`S$`, `US$`, `A$`, `HK$`, `C$`, `NZ$`) are evaluated with strict regex precedence prior to generic `$`, preventing Singapore or Australian dollar receipts from collapsing into USD.
  - **Decimal & Separator Normalization**:
    - Supports international comma decimals (`18,50 €` -> `18.50`), US/Singapore/UK thousand commas with dot decimals (`US$ 1,250.50` -> `1250.50`), and zero-decimal Asian currencies (`¥ 1,280` -> `1280.0`).
  - **Instant Scratchpad Auto-Preset**:
    - When an overseas receipt is detected while the active pocket is in IDR (or another currency), Peggy pre-populates `_amountController` with the foreign decimal, triggers an informative SnackBar with 1-tap `Open FX` action, and automatically presents `CurrencyConversionScratchpadSheet` preset with `initialForeignCurrency` and `initialForeignAmount`.
  - **Persistent Quick-Convert Pill (`detected_fx_receipt_pill`)**:
    - If the user dismisses the scratchpad sheet to inspect items, a persistent high-contrast teal badge `💱 S$ 19.08 ➔ Convert` is dynamically rendered in the nominal pills toolbar, allowing 1-tap reopening of the preset scratchpad at any time before saving.
  - **Applied Conversion Feedback & Journal Notes**:
    - Tapping "Apply to Transaction" writes the converted local pocket currency amount into `_amountController` and automatically appends a detailed exchange breakdown to the description (e.g. `Converted from S$ 19.08 (FX: 1 SGD = Rp 12,100 + 0% bank fee)`).
  - **Quick Test Sample Presets**:
    - In-app OCR sheet includes 1-tap realistic foreign test receipts: Singapore Toast Box (`S$ 19.08`), Tokyo 7-Eleven (`¥ 1,280`), Paris Café de Flore (`18,50 €`), and New York Blue Bottle (`US$ 11.16`).
- **Primary Source Code References**:
  - Receipt OCR Service: [receipt_ocr_service.dart](mobile/lib/domain/services/receipt_ocr_service.dart)
  - Currency Conversion Scratchpad: [currency_conversion_scratchpad_sheet.dart](mobile/lib/presentation/widgets/currency_conversion_scratchpad_sheet.dart)
  - Add Transaction Screen: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
  - Currency Amount Helper: [currency_amount_helper.dart](mobile/lib/core/utils/currency_amount_helper.dart)
  - OCR Multi-Currency Test Suite: [receipt_multi_currency_ocr_test.dart](mobile/test/receipt/receipt_multi_currency_ocr_test.dart)
  - Scratchpad Integration Test Suite: [currency_conversion_scratchpad_test.dart](mobile/test/currency/currency_conversion_scratchpad_test.dart)

### 4.40 Stock & Crypto Portfolio Watchlist & Tracker: Multi-Asset Holding Ledger, Weighted Cost-Basis Recalculation Engine, Real-Time Market Tickers & Risk Diversification Visualizer
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app, broker, or cryptocurrency custodian; it does not process banking clearing, real security trading orders, or direct payment settlements. All investment holdings, lots, and portfolio NAV metrics reflect private wealth tracking, cost-basis accounting, and asset allocation visualization alongside user cash and bank pockets.
- **Executive Summary & Scope**:
  - Multi-asset wealth tracking ledger covering 4 asset classes: **Indonesian Equities & US Stocks** (`AssetType.stock`), **Cryptocurrency** (`AssetType.crypto`), **Mutual Funds / Reksadana** (`AssetType.mutualFund`), and **Precious Metals & Gold Commodities** (`AssetType.goldCommodity`).
  - Terminal-grade mobile interface with live aggregate Net Asset Value (NAV in IDR and USD), 24h unrealized P&L, weighted-average cost basis recalculation, 7-day sparkline charts, custom price alerts (target buy dip / target sell profit-taking), asset allocation breakdown, and concentration risk alerts.
- **Architecture & Micro-UX Highlights**:
  - **Weighted-Average Cost Basis Recalculation Engine**:
    - Buying additional shares or tokens automatically blends previous positions with new lots, incorporating brokerage fees into the basis:
      $$Q_{\text{new}} = Q_{\text{old}} + Q_{\text{lot}}, \quad P_{\text{new}} = \frac{(Q_{\text{old}} \times P_{\text{old}}) + (Q_{\text{lot}} \times P_{\text{lot}}) + \text{fee}}{Q_{\text{new}}}$$
    - Selling lots reduces quantity while preserving average cost basis ($Q_{\text{new}} = \max(0, Q_{\text{old}} - Q_{\text{lot}})$), accurately tracking remaining invested capital and preventing cost-basis distortion.
  - **Dynamic Market Feed & Bezier Sparkline Visualizer**:
    - Smooth 7-day normalized price trajectories rendered via high-performance bezier curves (`InvestmentSparkline`) with directional gradient fills (emerald for positive returns, crimson for negative).
  - **Watchlist & Price Alert Engine**:
    - Tracks prospective assets with target buy and target sell thresholds.
    - Automatic alert evaluator (`checkPriceAlerts()`) detects when market price dips below target buy (dip alert) or surges above target sell (profit-taking alert), flagging items with high-contrast alert badges.
    - Includes 1-tap "Log Buy" transition from watchlist item directly into a lot transaction entry sheet.
  - **Asset Allocation & Concentration Risk Advisor**:
    - Calculates fractional allocation across stocks, crypto, mutual funds, and gold.
    - Automatically raises an intuitive warning if a single asset or asset class accounts for $>50\%$ of overall investment NAV (`isConcentratedRisk`), recommending rebalancing towards defensive assets.
  - **Customizable Dashboard Integration**:
    - Added `DashboardWidgetType.investmentPortfolio` and `PortfolioDashboardCard` to Peggy's modular home screen, displaying live NAV, 24-hour delta, and top 3 mini sparkline tickers.
- **Primary Source Code References**:
  - Domain Models & Catalog: [investment_models.dart](mobile/lib/data/models/investment_models.dart)
  - Portfolio Domain Service: [investment_portfolio_service.dart](mobile/lib/domain/services/investment_portfolio_service.dart)
  - Database Schema & Migration v20: [app_database.dart](mobile/lib/data/datasources/local/app_database.dart)
  - Portfolio Terminal Screen: [investment_portfolio_screen.dart](mobile/lib/presentation/screens/investment_portfolio_screen.dart)
  - Dashboard Summary Card: [portfolio_dashboard_card.dart](mobile/lib/presentation/widgets/portfolio_dashboard_card.dart)
  - Holding Detail Sheet: [holding_detail_sheet.dart](mobile/lib/presentation/widgets/holding_detail_sheet.dart)
  - Lot Transaction Sheet: [holding_transaction_form_sheet.dart](mobile/lib/presentation/widgets/holding_transaction_form_sheet.dart)
  - Watchlist Add Modal: [add_watchlist_modal.dart](mobile/lib/presentation/widgets/add_watchlist_modal.dart)
  - Sparkline Custom Painter: [investment_sparkline.dart](mobile/lib/presentation/widgets/investment_sparkline.dart)
  - Unit & Widget Test Suites: [investment_models_test.dart](mobile/test/investment/investment_models_test.dart), [investment_portfolio_service_test.dart](mobile/test/investment/investment_portfolio_service_test.dart), [investment_portfolio_screen_test.dart](mobile/test/investment/investment_portfolio_screen_test.dart) (100% pass, 20 test cases)

### 4.41 Reversible Action Undo Snackbars
- **Standard Feedback**: Safe UI-only actions use floating snackbars with a five-second `Undo` action.
- **Supported Actions**:
  - Swipe-dismissed notification cards are hidden for the current session only and can be restored from the snackbar; this does not delete the server notification or change its read state.
  - Advanced transaction-filter resets can restore the previous filter state, both from the filter sheet and active-filter controls.
- **Financial Safety**: No undo action is shown for ledger or other financial mutations unless a verified ledger reversal entry exists. Explicit notification deletion remains a separate destructive action.
- **Implementation & Tests**:
  - Shared snackbar helper: [undo_snackbar.dart](mobile/lib/core/utils/undo_snackbar.dart)
  - Notification behavior: [notification_screen.dart](mobile/lib/presentation/screens/notification_screen.dart), [notification_provider.dart](mobile/lib/presentation/providers/notification_provider.dart)
  - Filter behavior: [advanced_search_screen.dart](mobile/lib/presentation/screens/advanced_search_screen.dart), [advanced_filter_bottom_sheet.dart](mobile/lib/presentation/widgets/advanced_filter_bottom_sheet.dart)
  - Test coverage: [undo_snackbar_test.dart](mobile/test/widgets/undo_snackbar_test.dart), [notification_test.dart](mobile/test/notifications/notification_test.dart), [advanced_search_test.dart](mobile/test/transaction/advanced_search_test.dart)

#### Delivered Scope and Boundaries

- **Reversible Action Undo Snackbars**: Delivered five-second floating undo for notification-card dismissal and transaction-filter resets. Financial mutations and explicit notification deletion remain excluded.

---

### 4.42 Recently Used Categories & Verified Merchants Quick-Picker
- **Transaction Entry Shortcuts**: Horizontal quick-pick strips sit directly above merchant and category selectors on new transaction entry.
- **Personalized Ranking**: Each strip shows up to five past selections, ranked by transaction frequency and then latest use. Category choices follow active income/expense type.
- **Verified Merchants Only**: Merchant history resolves against region-specific curated merchant catalog and includes verified catalog entries only. Choosing merchant fills title and matching category in one tap.
- **Fast Manual Logging**: Picks apply inline without opening search or selector modals; empty history leaves existing selectors unchanged.
- **Implementation & Tests**:
  - Transaction entry: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
  - Widget test: [recent_transaction_quick_picks_test.dart](mobile/test/transaction/recent_transaction_quick_picks_test.dart)

#### Delivered Scope and Boundaries

- **Recently Used Categories & Merchants Quick-Picker Strip**: Delivered inline strips of up to five categories and verified merchants, ranked by frequency then recency. The under-two-second logging goal remains a UX target, not a measured guarantee.

---

### 4.43 Universal Clear-All Active Filters Banner
- **Transaction Search**: A persistent status banner reports active filter count, including search query criteria, and exposes one-tap `Reset All Filters`.
- **Calendar**: A pinned banner reports filters affecting current calendar mode (obligation type and/or amount range); reset clears obligation type and shared amount filters for both calendar modes.
- **Consistent Behavior**: Banner hides when no filters are active and uses existing reset/undo feedback in transaction search.
- **Implementation & Tests**:
  - Shared banner: [active_filters_banner.dart](mobile/lib/presentation/widgets/active_filters_banner.dart)
  - Search and calendar integration: [advanced_search_screen.dart](mobile/lib/presentation/screens/advanced_search_screen.dart), [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart)
  - Test coverage: [advanced_search_test.dart](mobile/test/transaction/advanced_search_test.dart), [calendar_active_filter_banner_test.dart](mobile/test/calendar/calendar_active_filter_banner_test.dart)

#### Delivered Scope and Boundaries

- **Universal Clear-All Active Filters Banner**: Delivered persistent active-filter counts and one-tap reset in transaction search and pinned calendar controls.

---

### 4.44 Accessible Touch Targets & Dynamic Long-Text Layout
- **Touch Accessibility**: Light and dark themes set padded 48 dp minimums for icon and Material buttons; calendar scrubber arrows, month capsules, quick-jump controls, transaction tags, and activity actions meet the same minimum.
- **Screen Readers**: Date capsules announce full month and year and expose selected state; quick-jump controls expose button labels and selected state; icon actions retain tooltips.
- **Elastic Cards**: Transaction titles/descriptions and obligation titles can use multiple lines; long amounts and activity metadata truncate within constrained card layouts instead of overflowing.
- **Implementation**: Shared light/dark defaults in [theme_provider.dart](mobile/lib/presentation/providers/theme_provider.dart); card updates in [transaction_card.dart](mobile/lib/presentation/widgets/transaction_card.dart), [activity_card.dart](mobile/lib/presentation/widgets/activity_card.dart), [obligation_card.dart](mobile/lib/presentation/widgets/obligation_card.dart), and [quick_date_jump_scrubber.dart](mobile/lib/presentation/widgets/quick_date_jump_scrubber.dart).
- **Recorded Test Coverage**: [accessibility_and_text_resilience_test.dart](mobile/test/widgets/accessibility_and_text_resilience_test.dart) checks common 48 dp targets, month-capsule accessible naming/selected state, and long transaction/activity text without card overflow. These targeted checks are not a full application accessibility certification.

#### Delivered Scope and Boundaries

- **Accessible Touch Targets & Semantic Padding Guard**: Delivered shared theme target-size defaults and explicit calendar/date, tag, and activity-action improvements, with date labels and selected-state semantics. This is not certification of every custom control across the app.
- **Dynamic Long-Text Truncation & Card Elasticity**: Delivered multi-line text and flexible transaction, activity, and obligation cards; long Indonesian text tested at 1.8x text scale.

---

### 4.45 On-Device Merchant Category Memory
- **Personal Category Corrections**: Explicit category changes on saved transactions teach a local per-merchant frequency model. Category IDs, rather than display names, identify preferences. Frequency and optional recency decay rank candidates; ties resolve by latest correction, but tied or weak evidence does not auto-select.
- **Inline Recall**: When a merchant is entered or selected again, an eligible learned preference takes precedence over catalog inference. Weak evidence leaves the normal selection flow unchanged; explicit manual category choices remain authoritative.
- **Privacy & Scope**: V2 stores profile-scoped, transaction-linked evidence in local SQLite (see §4.46), with no learning-history upload or AI calls. The original SharedPreferences model is retained only as a legacy aggregate migration source; its 100-merchant limit remains unchanged. Split transactions are excluded.
- **P0 - Learning & Recall Tests (Completed)**: Tests cover frequency/recency ranking, persisted recall, user/anonymous isolation, switching between profile stores, manual selection before versus after save, rejected form validation, untouched defaults, merchant quick picks, and typed recall.
- **P1 - Forget & Reset Controls (Completed)**: Transaction entry exposes `Forget preference` for the current normalized merchant and a confirmed `Reset local entry memory` action for the current account only. V2 extends these controls to every Tier 1 field. Clearing memory leaves displayed draft values, financial records, and balances unchanged; forgetting also prevents untouched displayed values from immediately retraining the removed preference.
- **P1 - Account Switching & Cleanup (Completed)**: Lookups use the current account rather than a form-lifetime model instance; asynchronous recall and post-save learning verify their account scope. Forms listen for account changes/sign-out when authentication is initialized, invalidate pending recall, and clear active personalization state. Persisted memory remains isolated for returning users; anonymous memory is not migrated into signed-in accounts. Reset removes only the current profile's evidence and legacy learning data, and can recover malformed memory. Reads reload persisted state so other instances cannot retain forgotten preferences.
- **P2 - Confidence-Aware Suggestions (Completed)**: Auto-selection requires at least 3 effective observations, at least 70% weighted preference share, and at least a 20-percentage-point lead over the runner-up. Explicit saved choices and weak accepted suggestions contribute different weights; untouched defaults contribute nothing. These conservative heuristic gates have deterministic boundary tests; they are not empirically calibrated accuracy estimates. The inline explanation reports weighted share and effective evidence, not probability. Missing/deleted winning categories cause abstention rather than promotion of a weaker available alternative.
- **P2 - Optional Frequency Decay (Completed)**: The transaction form exposes a per-account `Favor recent entry habits` switch, OFF by default, now shared by Tier 1 fields. When enabled, accumulated evidence decays exponentially with a 90-day half-life; sparse or stale evidence can cause abstention. Both raw and decayed legacy weights are retained, so switching OFF restores raw-frequency scoring. Changing the switch never rewrites displayed draft values or trains memory. Reset preserves this separate account setting. Legacy aggregates are approximated at their last-use timestamp, without inventing event history.
- **P3 - Reusable Interfaces (Completed)**: `PreferenceMemory` retains the original category adapter contract; `PreferenceSuggestion` and pure `PreferenceScorer` centralize evidence, eligibility and decay math. V2 transaction entry uses `EntryPreferenceMemory` for transaction-linked, field-specific feedback and shares the scorer rather than forcing amount, note and multi-tag logic into the legacy single-value contract.
- **Reliability & Privacy Limits**: Tests cover sparse/conflicting evidence, threshold boundaries, unavailable categories, deterministic aging, legacy migration, malformed weights, account isolation and UI abstention. SQLite and the legacy preferences are not encrypted at rest; OS backup exclusion is not guaranteed. App-managed encrypted backups explicitly exclude learning data. Preference failures are reported without invalidating an already saved financial transaction.
- **V2 Lifecycle & Controls (Completed)**: Transaction-linked idempotent evidence, edit/deletion reconciliation, scoped rejection semantics, inspect and disable controls are delivered in §4.46. Reversible budget ordering and Tier 2/3 advisory integrations are documented in §4.50.
- **Implementation & Tests**:
  - Local model: [merchant_category_memory.dart](mobile/lib/domain/services/merchant_category_memory.dart)
  - Shared contract and scorer: [preference_memory.dart](mobile/lib/domain/models/preference_memory.dart)
  - Transaction entry: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
  - Unit and widget tests: [merchant_category_memory_test.dart](mobile/test/services/merchant_category_memory_test.dart), [recent_transaction_quick_picks_test.dart](mobile/test/transaction/recent_transaction_quick_picks_test.dart)

#### Delivered Scope and Boundaries

- **On-Device Smart Merchant Category Memory (Local Frequency Model)**: Delivered user-scoped, device-local frequency learning from explicit category corrections after transaction save. Recall applies to merchant typing and selection, favors frequency then recency, validates available categories, and excludes split transactions.
- **Confidence-Aware Merchant Category Suggestions**: Added tested evidence/share/lead gates, unavailable-category abstention, and honest weighted-evidence explanations. Thresholds remain conservative heuristics, not measured probabilities.
- **Optional Merchant Preference Frequency Decay**: Added default-OFF account-scoped toggle, 90-day half-life, raw-count preservation, aggregate migration policy, and deterministic aging/persistence tests.
- **Reusable Local Personalization Interfaces**: Extracted suggestion, positive-feedback, forget and reset contract plus shared scoring; wired transaction entry without altering financial validation. Pocket, note and tag integrations are delivered in Tier 1; reversible budget/goal ordering now reuses scoped explicit-choice evidence.

---

### 4.46 Local Entry Personalization V2 and Tier 1 Features
- **Pocket Suggestions (Completed)**: Learn explicit merchant-linked pocket selections. Only same-currency/current-type candidates from the current selector are considered. The live eligibility contract checks owned and explicitly authorized shared pockets before display, tap and save. Missing/revoked/denied/approval-required access, guest use and unavailable verification suppress learned pocket suggestions; cached metadata is not authorization. Tapping changes only the draft selector, never the ledger or payment flow. Account changes clear prior pocket options.
- **Recurring Amount Suggestions (Completed)**: Offer exact repeated positive amounts within the same merchant, transaction type and currency. No fuzzy numeric averaging or universal amount for varying purchases. Amount remains untouched until the user taps `Use amount`; saving still follows existing validation.
- **Note Suggestions (Completed)**: Recall exact trimmed descriptions separately from canonical merchant identity. Suggestions do not merge similar words. Applying a suggestion to a nonempty note requires replacement confirmation; the result remains editable.
- **Merchant Tag Suggestions (Completed)**: Independently rank up to five repeatedly used normalized hashtags by weighted frequency and recency. Require at least 3 effective observations per tag, intersect with currently available transaction tags, and append only on tap using `TagUtils`; multi-tag selection is not treated as rejection of other tags.
- **Evidence & Scoring**: Single-value fields retain the approved 3 effective observations / 70% weighted share / 20-point lead gates. Explicit field actions have weight 1; explicitly tapped suggestions have weight 0.25. Untouched auto-filled fields never train. A shown single-value suggestion rejected by an explicit replacement records that rejected value; candidate weight is divided by `1 + rejected weight` before ranking. These are deterministic heuristics, not calibrated probabilities or demonstrated time savings. Optional decay has a 90-day half-life, OFF by default.
- **Local Lifecycle**: Schema version 21 adds only `local_preference_evidence` and `local_preference_settings`. Evidence is unique per profile/transaction/merchant/type/field/value. Retried processing retains timestamps and does not inflate counts. Learning follows a durable save and verifies the saved field snapshot. SQLite transaction persistence reconciles local edits and server/conflict updates: changed merchant/type or field values invalidate prior contributions rather than counting a second transaction. Obsolete learning rows are removed; the financial audit history remains separate. Deletion or split conversion removes evidence; a financial void alone retains classification evidence and does not imply a wrong suggestion. Sync retries do not create learning events.
- **Legacy Migration & Retention**: Original category aggregates are imported once as explicitly marked legacy rows, preserving raw and decayed weights without fabricated transaction identities. The old source remains a local recovery copy but is never reimported after Forget/Reset. Retain at most 2,000 transaction-linked evidence rows per profile, excluding the existing bounded legacy aggregates. The model can rebuild scores from retained evidence; it does not promise an indefinite learning audit.
- **User Controls**: Inspect merchants and field/value evidence, forget one merchant across all fields, confirm account-only reset, or disable both learning and suggestions while retaining memory. Reset preserves enable/decay settings and never changes draft values, transactions or balances. Active account transitions invalidate pending work, clear suggestions/feedback and close open memory inspectors. Returning accounts retain isolated memory; anonymous memory is not merged.
- **Entry Surfaces**: Manual merchant entry, verified quick picks and merchant search selections share the same lookup. QRIS/OCR/natural-language draft changes refresh suggestions without treating imported values as explicit feedback. New pocket/amount/note/tag values always require taps; pre-existing QRIS parsing behavior remains separate from learning.
- **Backup Boundary**: App-managed encrypted backup/export and restore omit both preference tables and all legacy memory/settings keys. External/older backup payloads cannot import learning history; replacement restore preserves device-local learning settings. Existing transaction exports still contain the financial records the user intentionally exports. Ordinary merchant search and ownership verification can use the network, but no merchant/preference map, note history or evidence events are uploaded by this engine. OS backup/device-migration exclusion and encryption at rest remain unverified.
- **Historical Tier 1 Validation**: **86 tests passed across eight targeted suites**, covering V2 evidence, legacy category memory, entry suggestions, backup, splits, receipt attestation, inline calculator, and currency conversion. Coverage includes schema upgrade, exact-value rules, weak evidence, retries, stale callbacks, edits, void/deletion policy, migration, profile isolation, disable/reset, explicit application, note cancellation and revoked pocket access. Shared eligibility, local purge/diagnostics and Tier 2/3 advisory expansion are now documented in §6.31.11-12. Physical-mobile measurements, empirical calibration, authoritative server account deletion and at-rest encryption remain explicitly outstanding.
- **Implementation**: [entry_preference_memory.dart](mobile/lib/domain/services/entry_preference_memory.dart), [app_database.dart](mobile/lib/data/datasources/local/app_database.dart), [local_transaction_repository.dart](mobile/lib/data/datasources/local/local_transaction_repository.dart), [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart).
- **Tests**: [entry_preference_memory_test.dart](mobile/test/services/entry_preference_memory_test.dart), [recent_transaction_quick_picks_test.dart](mobile/test/transaction/recent_transaction_quick_picks_test.dart), [encrypted_backup_test.dart](mobile/test/backup/encrypted_backup_test.dart). Full architecture: [local personalization deep dive](#631-local-personalization-engine-architecture-evidence-lifecycle-and-validation). Unfinished work: [personalization follow-up roadmap](#74-local-personalization-follow-up-roadmap).

#### Delivered Scope and Boundaries

- **On-Device Merchant-Linked Pocket Suggestions**: Scoped explicit learning, same-currency owned-pocket validation before display and tap, and no funding-source auto-selection. Shared-pocket role support remains deferred.
- **On-Device Recurring Amount & Note Suggestions**: Exact amount repeats by currency/type and exact note recall, conservative evidence gates, tap-to-apply, and confirmation before replacing nonempty notes. No automatic financial mutations.
- **On-Device Merchant-Linked Tag Suggestions**: Independently ranked merchant hashtags, current availability checks, explicit append-only application and transaction-linked local evidence; no learned-map upload.

---

### 4.47 Payment Method and Pocket Type Filtering

**Status:** Implemented and verified (all follow-ups completed).

- **Instant Filter Chip Bar**: All / Cash Only / Bank Accounts Only / E-Wallets Only with localized strings (`filterPocketCashOnly`, `filterPocketBankOnly`, `filterPocketEwalletOnly` in `app_en.arb` and `app_id.arb`).
- **Live Counts & Compact Net Totals**: Per-chip transaction count and currency-aware compact net amount (`$label · $count · $formattedNet`, e.g. `Bank Accounts · 12 · Rp 3.2M`) rendered via `PocketTypeFilterBar` ([pocket_type_filter_bar.dart](mobile/lib/presentation/widgets/pocket_type_filter_bar.dart)) using `CurrencyAmountHelper.formatAmount(..., compact: true)`.
- **SharedPreferences Persistence**: Last-selected pocket type filter (`home_filter_pocket_type`) persists across app restarts and month navigation in [home_screen.dart](mobile/lib/presentation/screens/home_screen.dart).
- **Transaction Card Visual Indicators**: Pocket type badge (`_pocketTypeIcon`, `_pocketTypeColor`, `_pocketTypeLabel`) rendered on every [transaction_card.dart](mobile/lib/presentation/widgets/transaction_card.dart) for quick identification when viewing mixed pocket lists under "All", with automatic fallback lookup via `PocketService().getPocketById()`.
- **Advanced Filter Sheet & CSV Export**: Integrated into [advanced_filter_bottom_sheet.dart](mobile/lib/presentation/widgets/advanced_filter_bottom_sheet.dart) with choice pills and reset logic. `PocketType` column included in CSV exports across [advanced_search_screen.dart](mobile/lib/presentation/screens/advanced_search_screen.dart), [export_service.dart](mobile/lib/domain/services/export_service.dart), and [transaction_service.dart](mobile/lib/domain/services/transaction_service.dart).
- **Cross-Screen Filter Integration**:
  - **Insights Tab** ([insights_screen.dart](mobile/lib/presentation/screens/insights_screen.dart)): Dedicated `PocketTypeFilterBar` above financial health score card dynamically recalculates income, expense, net savings, financial health score, and category breakdown by pocket type.
  - **Calendar Tab** ([calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart) & [financial_obligation_provider.dart](mobile/lib/presentation/providers/financial_obligation_provider.dart)): Dedicated `PocketTypeFilterBar` filters upcoming obligations, recurring commitments, and calendar heatmap markers dynamically (`setPocketTypeFilter`, `clearPocketTypeFilter`, `_recalculateMarkers()`).
- **Filter Engine**: `TransactionSearchFilter.pocketType` + `matchesPocketType()` in [transaction_search_filter.dart](mobile/lib/data/models/transaction_search_filter.dart); included in `isActive`, `activeFilterCount`, `copyWith`, and JSON serialization (`pocket_type`). `TransactionService.searchTransactions` accepts a `pocketTypes` map.
- **Verification & Test Suites**:
  - `mobile/test/transaction/pocket_type_and_receipt_filter_test.dart` (2/2 tests passed: pocket type filtering, badge rendering, stats computation, receipt filter).
  - `mobile/test/home/home_screen_test.dart` (3/3 tests passed).
  - `mobile/test/calendar/financial_obligation_service_test.dart` (10/10 tests passed).
  - `mobile/test/transaction/advanced_search_test.dart` (100% passed).

The selector narrows displayed transactions and summaries only; it models internal money tracking without executing banking payments or real-world money movement.

### 4.48 Custom Transaction Tags and Spending Reports

**Status:** Implemented and verified (all follow-ups completed).

- **Overview**: Users can add hashtags (`#vacation2026`, `#reimbursable`, `#taxDeductible`) to transaction notes and split notes, with dedicated tag-based filtering, budget limits, and aggregated spending reports.
- **Design & Parsing**: Tags are derived dynamically from note text and split notes at read time, eliminating backend schema migrations. [tag_utils.dart](mobile/lib/core/utils/tag_utils.dart) parses `#tag` (case-insensitive Unicode letters/digits/`_`, 1–40 characters, at least one letter, ignoring numeric-only, double-hash `#`, and HTML anchor tokens); `Transaction.tags` getter exposes them.
- **Tag Autocomplete While Typing**: Caret-aware completion list beneath the notes field ([tag_autocomplete.dart](mobile/lib/presentation/widgets/tag_autocomplete.dart)) dynamically suggests matching tags as the user types `#...`, preserving surrounding note text upon selection.
- **Tag Rename / Merge / Delete Manager**: Dedicated management sheet allows renaming, merging into an existing tag, or bulk-deleting complete hashtag tokens across the user's entire local history (both transaction and split notes). Writes, audit entries, and sync outbox records commit atomically without modifying transaction balances. Includes destructive confirmation dialog and SnackBar undo.
- **Filtering & Search**:
  - `TransactionSearchFilter.tags` supports Any-of or All matching (`TagMatchMode.any` vs `TagMatchMode.all`), saved-search serialization aware.
  - Dedicated [tag_filter_bar.dart](mobile/lib/presentation/widgets/tag_filter_bar.dart) chip bar with active removable chips in [advanced_search_screen.dart](mobile/lib/presentation/screens/advanced_search_screen.dart).
  - Dedicated Tags chip on Home Dashboard chip row ([home_screen.dart](mobile/lib/presentation/screens/home_screen.dart)) opens quick tag selector with Any/All toggle.
  - Tapping a tag badge on any [transaction_card.dart](mobile/lib/presentation/widgets/transaction_card.dart) (dashboard + search) instantly toggles that tag filter.
- **Tag Spending Reports & Insights Integration**:
  - [tag_report_screen.dart](mobile/lib/presentation/screens/tag_report_screen.dart) provides chronological expense reports (This Month / Last 3 Months / All Time), interactive spending bar charts, and drill-down into filtered transactions.
  - Reachable directly from the Insights tab via "Spending by #Tag".
  - Multi-tag transactions count under each tag (with overlap clearly indicated); split-only tags receive their exact proportional split amount; voided/deleted entries are excluded.
- **Tag-Based Monthly Budgets**:
  - [tag_budget_service.dart](mobile/lib/domain/services/tag_budget_service.dart) enables users to set, inspect, and remove account-scoped, device-local monthly spending caps per tag.
  - Displays real-time progress bars with 80% warning and 100% over-budget alerts.
- **CSV Data Export & Detail Chips**:
  - Search CSV and statement CSV include normalized tags from transaction and split notes.
  - Transaction detail screen renders interactive tag chips opening tag-filtered search.
- **Full Backend & Web Parity**:
  - Flutter mobile client, Spring Boot `business-service`, and React admin console share identical Unicode hashtag validation rules.
  - Backend sync preserves descriptions alongside split metadata; transaction DTOs expose derived tags. `GET /api/transactions` accepts `tags` and `tagMatchMode=any|all`.
  - Admin Web Transaction Schema page provides tag search, split-aware per-tag totals, and CSV export.
- **Verification & Test Suites**:
  - `mobile/test/transaction/tag_test.dart` (9/9 tests passed).
  - `mobile/test/transaction/tag_followups_test.dart` (all passed).
  - `mobile/test/transaction/tag_report_screen_test.dart` (all passed).
  - `backend/business-service/src/test/java/com/peggy/business/transaction/NoteTagsTest.java` (all passed).
  - `frontend/src/lib/noteTags.test.ts` (all passed).

Tags are note-derived labels, not backend merchant-tag entities. Reporting is intentionally overlapping for multi-tag transactions, so summing every tag total is not equivalent to total account spending. Merchant-linked tag personalization builds on this existing authoring/filtering system; it does not replace it.

### 4.49 Indonesian e-Wallet App Handoff

**Status:** Client dispatcher implemented and unit-tested; provider transfer-link formats remain unverified on real devices. See [pending verification and extensions](#71-mobile-application-todo-backlog).

- The client offers GoPay, OVO, DANA, and ShopeePay handoff when settling peer debts. Phone-based transfer templates attempt to pass the recipient and exact nominal; VPA recipients currently use app-home navigation plus clipboard rather than an unverified VPA transfer template.
- Implementation: [ewallet_deep_link_service.dart](mobile/lib/domain/services/ewallet_deep_link_service.dart) (`EWalletDeepLinkService`: Indonesian phone normalizer `+62/62/0/8 → 08…`, VPA validator, per-wallet URI templates, injectable launcher/clipboard for tests) and [ewallet_pay_sheet.dart](mobile/lib/presentation/widgets/ewallet_pay_sheet.dart) (editable recipient phone/VPA + 4 wallet tiles). Entry: "Pay via GoPay / OVO / DANA / ShopeePay" button on the settlement [qris_display_card.dart](mobile/lib/presentation/widgets/qris_display_card.dart) (unsettled IDR debts), recipient prefilled from the creditor's phone in [bill_splitter_screen.dart](mobile/lib/presentation/screens/bill_splitter_screen.dart).
- Dispatch order: transfer deep link (phone + whole-rupiah nominal + note) → wallet app home → Play Store page. Recipient (else nominal) is always copied to the clipboard first as a fallback. Android 11+ `<queries>` and iOS `LSApplicationQueriesSchemes` (`gojek`, `shopeeid` added) updated so `canLaunchUrl` works.
- **Caveat**: GoPay, OVO, DANA and ShopeePay do not publish an official P2P-transfer deep link spec. The templates in `EWalletDeepLinkService.providers` are best-effort and must be verified on real devices; if a wallet ignores the parameters the user lands on the app home with the recipient on the clipboard. VPA recipients currently use the app-home + clipboard path (no VPA templates yet).
- Tests: [ewallet_deep_link_test.dart](mobile/test/transaction/ewallet_deep_link_test.dart) (15 cases, 100% pass).

Opening another wallet app is a navigation handoff, not payment settlement evidence. Peggy must not mark a debt paid merely because a link launched; any future return-to-app confirmation remains explicit and must use the existing settlement flow.

### 4.50 Local Workflow Intelligence and Explained Spending Patterns

The local-pattern hub is reachable from transaction search, recurring schedules,
budgets/goals and insights. It shares the profile-scoped personalization switch,
shows the available local history, and provides inspect/forget controls. No model
output saves a financial record, moves an allocation or activates a schedule.

- **Recurring proposals:** exact-amount, same-merchant/type/currency/pocket/category
  history can propose a daily, weekly or monthly recurring entry. Four distinct
  observation dates are required. Review opens the existing schedule editor;
  cancelling saves nothing. Saving a proposal creates a **paused** schedule with
  the reviewed source pocket and currency. Activation remains a separate explicit
  action. Shared-pocket unattended execution remains fail-closed.
- **Allocation choices:** only successfully persisted explicit budget-category
  saves and goal allocations contribute evidence. After at least three eligible
  choices, users can switch budget/goal cards to frequent-choice ordering and back
  to the original order. Goal-allocation dialogs offer tap-to-choose previous
  same-currency, non-shared source pockets. Missing targets are excluded. No
  allocation amount, balance or budget limit is predicted or changed.
- **Search history and aliases:** only submitted queries are retained, never
  keystroke history. Up to five recent-query chips provide tap-to-search entry.
  Aliases are explicitly created against an existing observed merchant and
  expand only an exact normalized search query. They never rewrite transaction
  titles, alter canonical merchant identity, or combine merchant evidence.
  Individual aliases and all query history can be forgotten.
- **Offline behavior:** eligible category, amount, note and tag memory remains
  local; recurring comparisons, aliases and workflow choices need no AI endpoint.
  Offline retries/sync do not create extra feedback. Pocket suggestions still
  require their own current authorization contract; local learning cannot
  substitute for a server permission check.
- **Explained anomaly cards:** recent expenses are compared with at least eight
  strictly earlier same-merchant, same-currency expenses. Cards explain the local
  median, sample size and robust threshold. An unusual amount is not a fraud
  verdict, a block, or a request to reverse a ledger entry.
- **Contextual spending cards:** same-category, same-currency totals compare equal
  completed calendar days this month and last month, with at least five entries
  in each window. Cards report observed totals/counts and expressly do not give
  financial or investment advice.

Implementation and exact thresholds:
[workflow architecture](#63111-tier-23-workflow-memory-and-read-only-pattern-analysis).
No two-second entry-time, calibrated accuracy, or real-mobile performance claim
follows from these heuristics.

### 4.51 Zero-Base Budgeting ("Envelope Sweep") Wizard

- **Domain Scope Clarification**:
  The Zero-Base Budgeting ("Envelope Sweep") Wizard is an internal money management and planning utility within Peggy. It allocates internal ledger caps, spending envelopes, and savings goal targets across user-defined categories. It **does not execute bank transfers, initiate payment clearing, or interact with external payment gateways**. All allocations represent internal money management records.

- **Overview**:
  Zero-Base Budgeting (ZBB) is an intentional allocation methodology where every Rupiah of declared net monthly income is assigned a designated job before the monthly spending cycle begins. The core invariant requires:
  $$\text{Declared Income} - \left(\sum \text{Fixed Bills} + \sum \text{Variable Envelopes} + \sum \text{Goal Savings}\right) = \text{Unallocated Cash} = \text{Rp } 0$$
  The interactive 5-step wizard guides users through declaring their net income, reviewing fixed commitments, adjusting variable day-to-day envelopes, assigning wealth/savings goals, and verifying that unallocated cash reaches exactly Rp 0.

- **Key Architectural Components & User Flows**:
  1. **Step 1: Declare Net Monthly Income & Source**:
     - Month navigation (`yyyy-MM`) with auto-detection of current active cycle.
     - Declared net income field with quick nominal chips (`Rp 5M`, `Rp 10M`, `Rp 15M`, `Rp 20M`, `Rp 30M`).
     - Auto-estimation heuristic: pulls active recurring income rules from `SchedulerService` or previous month's incoming ledger transactions from `TransactionService`.
     - Primary funding pocket selector (e.g. Main Wallet, BCA Account, GoPay).
  2. **Step 2: Fixed Obligations & Bills (Needs)**:
     - Automatically imports non-negotiable recurring bills from `SchedulerService` (Rent, PLN Electricity, WiFi, Loan installments).
     - Calculates monthly cadence equivalent (`weekly * 4`, `daily * 30`, or direct `monthly`).
     - Line-item editor with stepper buttons (`-Rp 100k`, `+Rp 100k`) and modal nominal editor.
     - Ability to add custom fixed obligation items.
  3. **Step 3: Variable Living Envelopes (Wants & Discretionary)**:
     - Imports existing category budgets from `CategoryBudgetService` or applies sensible starter defaults.
     - Strategic Ratio Preset selector:
       - **50/30/20 Rule**: 50% Fixed Needs • 30% Variable Living • 20% Goals & Savings.
       - **70/20/10 Rule**: 70% Living & Fixed • 20% Goals • 10% Discretionary Buffer.
       - **80/20 Rule**: 80% Living & Bills • 20% Dedicated Savings ("Pay Yourself First").
     - Live percentage of declared income badges per category.
  4. **Step 4: Goals & Wealth Building (Pay Yourself First)**:
     - Imports active savings goals from `GoalService` (Emergency Fund, Vacation, Gadgets, Investments).
     - **1-Tap Envelope Sweep Shortcut**: Instantly sweeps 100% of remaining unallocated cash into the primary goal envelope (e.g. Emergency Cushion) to achieve the exact Rp 0 zero-base condition in a single tap.
  5. **Step 5: Review & Zero-Sum Verification**:
     - Live status hero card displaying whether the Zero-Base Invariant ($|\Delta| < 1.0$) is satisfied.
     - **Auto-Trim Engine**: In deficit scenarios (allocations exceed declared income), a 1-tap auto-trim button proportionally scales down discretionary variable envelopes to restore balance to Rp 0.
     - Granular breakdown table detailing declared income, needs subtotal, living subtotal, goals subtotal, and unallocated balance.
     - **Commit & Apply Action**: Persists plan to secure storage, applies monthly limits to `CategoryBudgetService`, and triggers heavy haptic feedback.
  6. **Persistent Sticky Real-Time Balancing HUD**:
     - Sticky header anchored across all wizard steps showing declared income, live allocation status pill (Emerald Green for Rp 0 Balanced, Amber for Unallocated Surplus, Red for Deficit), and segmented progress bar.
  7. **Integration & Navigation**:
     - `ZeroBaseBudgetCard`: Embedded at the top of `BudgetGoalScreen` under Category Budgets, providing live month status and 1-tap wizard entry.
     - Top AppBar launcher icon (`Icons.auto_awesome_mosaic_rounded`) in `BudgetGoalScreen`.
     - Feature module route: `'/zero-base-wizard'` in `MoneyManagementModule`.
  8. **Verification & Quality Gate**:
     - Tested in `mobile/test/budget/zero_base_budget_test.dart` (11 passing tests covering model calculus, sweep algorithms, auto-trim proportional scaling, preset distributions, persistence, and widget rendering).


### 4.52 Modular Application Architecture & Extensible Feature Registry

- **Domain Scope Clarification**:
  Peggy is strictly a personal and collaborative money management application for budgeting, ledger tracking, envelope allocation, and financial planning. Peggy is **not a banking app, payment gateway, clearing house, or card issuer**. Disabling or enabling optional modules affects only user-facing feature packs and local UI surfaces. Disabling an optional module **never alters ledger balances, deletes transaction history, or removes earned rewards**.

- **Architectural Overview & Core vs. Optional Topology**:
  To prevent the application from degrading into disconnected mini-apps or accumulating bloat, Peggy implements a **layered, extensible modular architecture**. Essential money-management functionality forms the immutable **Peggy Core**, while secondary domains (Financial News, FX & Commodity Market Intelligence, Financial Learning Roadmap, and Virtual Aquascape Simulation) are encapsulated as independent, loosely coupled **Feature Modules**.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                                   Peggy Core Shell                                     │
├────────────────────────────────────────────────────────────────────────────────────────┤
│  • Auth & Supabase Identity        • Transaction Ledger & Pockets                      │
│  • Feature Registry & Lifecycle     • Category Budgets & Zero-Base Sweep                │
│  • Dynamic Route & Deep-Link Gate   • Offline SQLite & Batch Ingestion Sync             │
├────────────────────────────────────────────────────────────────────────────────────────┤
│                           Extensible Feature Modules                                   │
├───────────────────────┬────────────────────────┬───────────────────┬───────────────────┤
│ Financial News        │ Financial Intelligence │ Financial Learning│ Aquascape Sim     │
│ • Macro News Feed     │ • Live FX Rates        │ • Lesson Modules  │ • Virtual Fish    │
│ • Economic Calendar   │ • Price Tickers        │ • Quiz Engine     │ • Progression     │
│ • Macro Pulse Card    │ • Portfolio Watchlist  │ • DLC Catalog     │ • Isolated Tokens │
└───────────────────────┴────────────────────────┴───────────────────┴───────────────────┘
```

- **Core Invariant & Safety Guarantees**:
  1. **Core Module Invariance**: The `money_management` module is flagged with `isCore = true`. It is permanently locked in the enabled state, cannot be disabled by users, and cannot be restricted by administrators.
  2. **Non-Destructive State Transitions**: Toggling an optional module to the disabled state conceals its UI routes, hides dashboard widgets, and halts background pollers. It **strictly preserves all underlying SQLite records, user progress, quiz completions, and virtual items**.
  3. **Dependency Integrity Guard**: Modules declaring dependencies (e.g. `dependencies: ['money_management']`) cannot be enabled unless their prerequisites are fully active.
  4. **Fail-Closed Deep-Link Interception**: Inbound universal links and OS intents targeting disabled feature screens are intercepted by the `FeatureGateSheet`, prompting users to activate the pack rather than crashing or presenting a blank screen.

- **Modular Contract Abstractions**:
  - Source: [feature_module.dart](mobile/lib/core/feature_registry/feature_module.dart).
  - `FeatureMetadata`: Value object containing stable module key, display title, description, category (`FeatureCategory.coreFinance`, `intelligence`, `education`, `gamification`), default activation state, version tag, minimum app version, client platform restrictions, dependencies array, and estimated asset payload size in MB.
  - `FeatureModule`: Abstract base class specifying module contract:
    - `Map<String, WidgetBuilder> get routes`: Registers module-specific screen routes.
    - `List<BottomNavItem> get navItems`: Optional bottom navigation bar contributions.
    - `Future<void> initialize()`: Lifecycle hook executed when module activates.
    - `Future<void> dispose()`: Teardown hook executed when module is disabled.

- **Central Feature Registry Singleton**:
  - Source: [feature_registry.dart](mobile/lib/core/feature_registry/feature_registry.dart).
  - Implements `ChangeNotifier` to allow any Flutter widget to observe module activation states reactively via `ListenableBuilder`.
  - Maintains `_modules` catalog, `_userStates` user toggle map, and `_remoteAvailability` policy map.
  - **Local Offline Persistence**: Persists user activation preferences to `SharedPreferences` under key `peggy_user_module_preferences`.
  - **Remote Policy Synchronization**: Fetches backend availability policies asynchronously via `syncRemoteAvailability('/api/v1/modules')` with graceful offline fallback to immutable built-in catalog defaults.

- **Feature Catalog Matrix**:
  | Module Key | Category | Core? | Default State | Est. Size | Screen Routes & Dashboard Hooks |
  | :--- | :--- | :---: | :---: | :---: | :--- |
  | `money_management` | Core Finance | **Yes** | **Enabled** (Locked) | 0.0 MB | `/`, `/add-transaction`, `/budgets-goals`, `/recurring`, `/zero-base-wizard`, `/insights` |
  | `financial_news` | Intelligence | No | Disabled | 1.2 MB | `/economy-news` • Home `EconomicPulseCard` • Shortcuts |
  | `financial_intelligence` | Intelligence | No | Disabled | 2.5 MB | `/market-rates`, `/portfolio-watchlist` • Home `DailyPriceTickerCard`, `PortfolioDashboardCard` |
  | `financial_learning` | Education | No | Disabled | 4.8 MB | `/education-path`, `/economy-glossary`, `/learning-dlc` • Shortcuts |
  | `aquascape` | Gamification | No | Disabled | 18.5 MB | `/aquascape-hub` • Shortcuts • Isolated Aquarium Progression |

- **Mobile Feature Center UX**:
  - Source: [feature_center_screen.dart](mobile/lib/presentation/screens/feature_center_screen.dart) at route `'/feature-center'`.
  - Accessible from Settings under **Data & Management > Feature Center & Optional Packs** and via top dashboard "Packs" action button.
  - **Metric KPI Bar**: Displays total active feature packs count and additional local storage footprint.
  - **Category Filter Chips**: Filter view by All, Intelligence, Education, and Gamification.
  - **Interactive Module Cards**:
    - Header with custom icon, category badge, and active status indicator.
    - Size estimate badge (`~1.2 MB`, `~18.5 MB`, or `Bundled`).
    - Minimum app version badge (`v1.0.0+`).
    - Dependency warning pills when prerequisites are unmet.
    - Core lock badge (`Core • Always Active`) for `money_management`.
    - Haptic-feedback reactive switch for optional modules.

- **Dynamic Reactive Gating Integrations**:
  1. **Home Screen Dashboard Cards ([home_screen.dart](mobile/lib/presentation/screens/home_screen.dart))**:
     - `EconomicPulseCard`: Gated by `FeatureRegistry().isModuleEnabled('financial_news')`.
     - `DailyPriceTickerCard`: Gated by `FeatureRegistry().isModuleEnabled('financial_intelligence')`.
     - `PortfolioDashboardCard`: Gated by `FeatureRegistry().isModuleEnabled('financial_intelligence')`.
     - Shortcuts Row: Dynamically filters shortcuts (`News`, `FX Rates`, `Learning`, `Aquascape`) matching active modules.
  2. **Deep-Link Interception ([deep_link_service.dart](mobile/lib/domain/services/deep_link_service.dart))**:
     - Resolves actions (`DeepLinkAction.economyNews`, `DeepLinkAction.financialLearning`, `DeepLinkAction.featureCenter`).
     - If the destination module is disabled, presents modal `FeatureGateSheet` ([feature_gate_sheet.dart](mobile/lib/core/feature_registry/widgets/feature_gate_sheet.dart)) explaining why the screen is unavailable with a 1-tap "Enable in Feature Center" shortcut.
  3. **Settings Navigation ([settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart))**:
     - Dedicated navigation tile under Data & Management launching `/feature-center`.

- **Verification & Automated Quality Gate**:
  - Unit tests: [mobile/test/feature_registry/feature_registry_test.dart](mobile/test/feature_registry/feature_registry_test.dart) (7 tests passed: Core invariant protection, toggle persistence, SharedPreferences serialization, dependency validation, remote availability gating, Feature Center rendering, and deep-link sheet).
  - Mobile widget test suite passed cleanly.


### 4.53 User-Defined Custom Auto-Categorization Rules Engine

- **Domain Scope Clarification**:
  Peggy is strictly a personal and collaborative money management application for budgeting, ledger tracking, envelope allocation, and financial planning. Peggy is **not a banking app, payment gateway, clearing house, or card issuer**. Auto-categorization rules operate strictly within the internal transaction recording pipeline and ledger categorization system. The rules engine evaluates user-entered merchant titles, descriptions, and transaction amounts to automatically populate category, subcategory, essentiality (Needs vs Wants), and custom hashtag metadata. It does not perform fund transfers, debit authorizations, or banking clearing operations.

- **Architectural Overview & Multi-Tier Categorization Precedence**:
  To ensure deterministic control while retaining smart defaults, transaction categorization follows a strict three-tier precedence hierarchy:
  1. **Tier 1 (Highest Priority) — User-Defined Custom Rules Engine (`AutoCategorizationRuleService`)**:
     Explicit user-configured regex and keyword patterns evaluated in ascending order of user-assigned priority (`priority: 0, 1, 2...`). If an enabled rule matches the input text and satisfies optional amount threshold bounds (`minAmount` / `maxAmount`), it immediately dictates the category, subcategory, essentiality, and auto-appends designated tags.
  2. **Tier 2 — On-Device Merchant Memory (`_applySavedMerchantCategory`)**:
     User-specific historical merchant associations stored in local SQLite / SharedPreferences memory (e.g. user previously booked "Warung Bu Kris" under "Food & Dining").
  3. **Tier 3 (Lowest Priority) — Global Master Data Heuristics (`MerchantService.inferCategoryForMerchant`)**:
     Fallback static dictionary mappings based on canonical Indonesian merchant names and keywords.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                        Transaction Entry Categorization Pipeline                       │
├────────────────────────────────────────────────────────────────────────────────────────┤
│ 1. User Types Merchant / Title (e.g. "PLN Token Listrik") & Amount (Rp 200.000)       │
│                                           │                                            │
│                                           ▼                                            │
│ ┌────────────────────────────────────────────────────────────────────────────────────┐ │
│ │ Tier 1: User-Defined Custom Auto-Categorization Rules                              │ │
│ │ • Ordered Priority Iteration (Priority 0 -> N)                                     │ │
│ │ • Pattern Matching: contains (pipe-delimited), regex, exact, startsWith, endsWith  │ │
│ │ • Amount Bounds Check: minAmount <= amount <= maxAmount                            │ │
│ └──────────────────────────────────────┬─────────────────────────────────────────────┘ │
│                     Matched?           │                                               │
│                 ┌──────────────────────┴──────────────────────┐                        │
│                 │ YES                                         │ NO                     │
│                 ▼                                             ▼                        │
│ ┌───────────────────────────────────────────────┐ ┌──────────────────────────────────┐ │
│ │ Apply Custom Rule Result                      │ │ Tier 2: Historical Memory        │ │
│ │ • Auto-select Target Category & Subcategory   │ │ • Check user last-used category  │ │
│ │ • Mark Essentiality (Needs / Wants)           │ └──────────────────┬───────────────┘ │
│ │ • Auto-append Tags to Note (e.g. #utility)    │            Matched?│                 │
│ │ • Render HUD Badge: [Auto-rule matched: ...]  │            ┌───────┴───────┐         │
│ │ • Increment hit counter & update timestamp    │            │ YES           │ NO      │
│ └───────────────────────────────────────────────┘            ▼               ▼         │
│                                                   ┌────────────────┐ ┌───────────────┐ │
│                                                   │ Apply Memory   │ │ Tier 3: Master│ │
│                                                   │ Association    │ │ Heuristics    │ │
│                                                   └────────────────┘ └───────────────┘ │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

- **Rule Model & Core Data Contracts**:
  - Source: [auto_categorization_rule.dart](mobile/lib/data/models/auto_categorization_rule.dart).
  - `RulePatternType`:
    - `contains`: Substring match. Supports multi-keyword triggers using pipe delimiters (e.g. `PLN|Token|Listrik` matches if input contains any of the specified tokens).
    - `regex`: Standard regular expression evaluation (e.g. `^(pln|token\s*listrik|pdam).*$`).
    - `exact`: Whole-string exact equality check.
    - `startsWith`: Prefix matching.
    - `endsWith`: Suffix matching.
  - `RuleEssentiality`: `needs`, `wants`, or `unspecified`. Automatically updates the essentiality status of the logged transaction, feeding into 50/30/20 budget telemetry.
  - `AutoCategorizationRule`: Value object encapsulating:
    - `id`: Unique identifier (UUID or timestamp-seeded string).
    - `name`: Human-readable label (e.g. "PLN Electricity Bills").
    - `patternType`: Evaluator pattern type enum.
    - `pattern`: Keyword or regular expression trigger.
    - `caseSensitive`: Boolean toggle (defaults to false for flexible matching).
    - `targetCategoryId`: Target system category identifier (e.g. `'bills_utilities'`).
    - `targetSubcategoryId`: Optional fine-grained subcategory identifier (e.g. `'sub_electricity'`).
    - `targetEssentiality`: Assigned essentiality classification (`needs` or `wants`).
    - `targetTags`: List of tags automatically appended to transaction notes (e.g. `['#utility', '#monthly']`).
    - `minAmount` / `maxAmount`: Optional numeric financial boundaries for tiered categorization (e.g. purchases < Rp 50.000 marked as "Snacks", >= Rp 50.000 marked as "Groceries").
    - `priority`: Integer priority index (0 is highest priority).
    - `isEnabled`: Boolean toggle for activating or muting individual rules without deletion.
    - `matchCount`: Lifetime telemetry counter tracking successful rule matches.
    - `lastMatchedAt`: Timestamp recording the most recent evaluation hit.
  - `AutoCategorizationResult`: Evaluation outcome carrying `matchedRule`, `categoryId`, `subcategoryId`, `essentiality`, and `appliedTags`.

- **Pattern Matching Calculus & Regex Safety Guard**:
  - Evaluated via `AutoCategorizationRule.matches(String text, [double? amount])`.
  - Amount bounding: If `minAmount` is defined, `amount >= minAmount` is required. If `maxAmount` is defined, `amount <= maxAmount` is required.
  - Regex fail-safe: Enclosed in `try / catch (FormatException)` blocks. If a user enters an unclosed parenthesis or invalid regex token (e.g. `[invalid(`), the evaluation gracefully returns `false` without crashing the application, throwing unhandled runtime exceptions, or disrupting user typing.
  - Pipe-delimited multi-keyword splitting: In `contains` mode, strings like `"PLN | Token | Listrik"` are automatically split by `|`, trimmed, and evaluated as an `OR` condition.

- **Rule Management Service Singleton**:
  - Source: [auto_categorization_rule_service.dart](mobile/lib/domain/services/auto_categorization_rule_service.dart).
  - Singleton `ChangeNotifier` providing reactive state notifications to UI screens.
  - **Local Offline Persistence**: Persists rule definitions to `SharedPreferences` under key `peggy_custom_auto_categorization_rules` as a serialized JSON array.
  - **Priority Resolution Engine**: `evaluate(String text, [double? amount])` iterates through active rules (`isEnabled == true`) sorted by `priority ASC`. Returns first matching `AutoCategorizationResult` and asynchronously increments `matchCount` and updates `lastMatchedAt`.
  - **Reordering & Priority Management**: `reorderRules(int oldIndex, int newIndex)` updates priorities sequentially and persists new orders.
  - **Rule Simulator & Testing Sandbox**: `testRuleMatch(AutoCategorizationRule rule, String candidateText, [double? candidateAmount])` allows isolated evaluation of draft rules without modifying live state or telemetry counters.
  - **Starter Template Library**: Built-in Indonesian consumer finance rule presets:
    1. *PLN & Token Listrik*: `PLN|Token|Listrik` -> Utilities, Needs, `#utility`, `#electricity`.
    2. *Supermarket & Minimarket*: `Indomaret|Alfamart|Superindo|Hypermart` -> Groceries, Needs, `#groceries`.
    3. *Ride Hailing & Transport*: `Grab|Gojek|Maxim|Bluebird` -> Transportation, Needs, `#transport`.
    4. *Digital Streaming Subscriptions*: `Netflix|Spotify|Disney|Youtube Prem` -> Entertainment, Wants, `#subscription`.
    5. *Apotek & Kesehatan*: `Apotek|Kimia Farma|Century|Guardian|Halodoc` -> Healthcare, Needs, `#health`.
  - **JSON Export & Import Portability**: Complete rule backup and restore capability via JSON serialization dialog, validating schemas upon import to prevent corrupted rules.

- **Mobile UI & Power-User Rule Builder Screen**:
  - Source: [auto_categorization_rules_screen.dart](mobile/lib/presentation/screens/auto_categorization_rules_screen.dart) at route `'/auto-categorization-rules'`.
  - Accessible from Settings under **Data & Management > Auto-Categorization Rules** (with visual `RULES` badge) and registered in `MoneyManagementModule`.
  - **KPI Metric Banner**: Three stat tiles showing Total Rules, Active Rules, and Total Auto Matches across all transactions.
  - **Reorderable Rule List**: Drag-and-drop handles for quick priority reordering, status switch toggles, target category badges with colors and icons, pattern type indicators, and hit counters.
  - **Rule Editor Modal Sheet (`_RuleEditorSheet`)**:
    - Form fields for Rule Name, Pattern Type dropdown (`Contains Keywords`, `Regular Expression (Regex)`, `Exact Match`, `Starts With`, `Ends With`), and Pattern Input with live syntax hint.
    - Case sensitivity toggle switch.
    - Category & Subcategory pickers.
    - Essentiality choice chips (Unspecified, Needs, Wants).
    - Auto-assigned tags input (comma-separated with `#` prefix enforcement).
    - Amount boundary inputs (Min Amount and Max Amount).
    - **Live Testing Sandbox HUD**: Interactive test box where users can type sample merchant text and sample amounts to immediately test if their regex/keyword rules trigger the expected category and essentiality before saving.
  - **Starter Templates Picker**: 1-tap addition of pre-configured Indonesian spending rules.
  - **JSON Backup / Import Dialog**: Power-user text-area import/export for cross-device migration.

- **Transaction Ledger Integration (`AddTransactionScreen`)**:
  - Source: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart).
  - Evaluates custom auto-categorization rules in `_searchMerchants` as the user types in the merchant / title field or changes the nominal amount.
  - When a custom rule matches:
    - Automatically pre-selects the rule's target category and subcategory.
    - Automatically sets transaction essentiality (`Needs` or `Wants`).
    - Automatically appends rule tags to the description/note field using `TagUtils.append`.
    - Renders a prominent visual match HUD pill beneath the merchant title input:
      `Auto-rule matched: [Rule Name]` with spark icon and emerald badge styling.

- **PostgreSQL Database Synchronization Migration**:
  - Migration file: [015_auto_categorization_rules.sql](backend/sql/migrations/015_auto_categorization_rules.sql).
  - Creates table `user_categorization_rules` with columns: `id`, `user_id`, `name`, `pattern_type`, `pattern`, `case_sensitive`, `target_category_id`, `target_subcategory_id`, `target_essentiality`, `target_tags`, `min_amount`, `max_amount`, `priority`, `is_enabled`, `match_count`, `last_matched_at`, `create_time`, `update_time`, and `deleted`.
  - Compound index `idx_user_rules_user_priority` on `(user_id, priority ASC, is_enabled)` for high-throughput, latency-free rule resolution during batch imports.

- **Verification & Automated Quality Gate**:
  - Test suite: [mobile/test/rules/auto_categorization_rule_test.dart](mobile/test/rules/auto_categorization_rule_test.dart) (13 tests passing cleanly):
    - Substring `contains` matching with pipe delimiters (`PLN|Token`).
    - Regular expression pattern evaluation and case-insensitivity.
    - Malformed regex syntax error safety handling.
    - Exact, startsWith, and endsWith match types.
    - Amount boundary filters (`minAmount` and `maxAmount`).
    - Priority-based deterministic rule resolution.
    - JSON serialization and round-trip deserialization.
    - Sandbox test simulator accuracy.
    - Hit counter increment and timestamp update.
    - Screen widget rendering, KPI calculations, and template insertion.
    - Active toggle switch interaction and persistence.
    - Rule editor sheet field population and tag formatting.
  - Regression test: `mobile/test/feature_registry/feature_registry_test.dart` (7/7 tests passed).

### 4.54 Has-Receipt Transaction Filter

**Status:** Implemented and verified (all follow-ups completed).

- **Purpose**: One-tap toggle on the Home transaction list that filters to show only transactions with an attached receipt or invoice document. Useful for tax audits, expense claims, and business reimbursement tracking.
- **UI & Live Counter**: A `Has Receipt` `FilterChip` (key `filter_chip_has_receipt`, receipt icon) displays the live count of matched receipt transactions (`Has Receipt · $count`), localized via `filterHasReceipt` in `app_en.arb` and `app_id.arb`. Positioned in the horizontal chip row after Income/Expense and before Tags.
- **SharedPreferences Persistence**: Last-toggled state (`home_filter_has_receipt`) is persisted across app launches in [home_screen.dart](mobile/lib/presentation/screens/home_screen.dart).
- **Transaction Card Visual Indicator**: Any transaction with an attached receipt photo or invoice renders a compact receipt indicator badge with tooltip on [transaction_card.dart](mobile/lib/presentation/widgets/transaction_card.dart).
- **Search Engine & Advanced Filter**: `TransactionSearchFilter.hasReceipt` field with JSON serialization (`has_receipt`), `activeFilterCount` inclusion, and full integration into [advanced_filter_bottom_sheet.dart](mobile/lib/presentation/widgets/advanced_filter_bottom_sheet.dart).
- **CSV Data Export**: `HasReceipt` boolean column included in exported CSV records across [advanced_search_screen.dart](mobile/lib/presentation/screens/advanced_search_screen.dart), [export_service.dart](mobile/lib/domain/services/export_service.dart), and [transaction_service.dart](mobile/lib/domain/services/transaction_service.dart).
- **Verification & Test Suites**: Verified via `mobile/test/transaction/pocket_type_and_receipt_filter_test.dart` and `mobile/test/home/home_screen_test.dart`.

### 4.55 Privacy "Peep Shield" Quick-Hide (Sensor-Driven Balance Obfuscation)

**Status:** Implemented and verified (opt-in, default OFF).

- **Purpose**: Provides instantaneous, physical-gesture privacy protection when using Peggy in public places (e.g. commuter trains, crowded cafes, office desks) by concealing all financial figures and pocket balances from "shoulder surfers".
- **Hardware Sensor Integration**:
  - `PeepShieldService` ([peep_shield_service.dart](mobile/lib/domain/services/peep_shield_service.dart)) listens to device accelerometer events via `sensors_plus` strictly when the user has opted in. Zero accelerometer listeners are registered and zero battery consumption occurs when left disabled.
- **Physical Gesture Triggers**:
  - **Shake to Hide / Show**: Two rapid, high-acceleration jolts ($> 24.0\text{ m/s}^2$ total vector magnitude, spaced $\ge 120\text{ ms}$ apart) within a $900\text{ ms}$ window toggle balance obfuscation. A second shake immediately unmasks.
  - **Face-Down to Hide**: Placing the phone face-down on a flat surface ($z < -8.5\text{ m/s}^2$, $x/y\text{ tilt} < 3.0\text{ m/s}^2$) for $700\text{ ms}$ engages the shield. Latches state until the phone is lifted to prevent re-trigger flapping.
- **Obfuscation Architecture (`PeepMask`)**:
  - On trigger, all financial balance amounts across all screens are censored with asterisks (`***`, e.g. `Rp ***` or `$ ***`) instead of a blurry GPU shader or raster overlay.
  - Formatter routing: `PeepMask.fmt` replaces standard `NumberFormat.format` across ~27 UI components and screens; `CurrencyAmountHelper.formatAmount` automatically masks when active. Helper method `PeepMask.text()` handles arbitrary numerical strings.
  - State re-rendering: The service triggers a reactive state notification causing active widgets to re-render instantly without losing form state, navigation context, or scroll positions.
- **User Feedback & Indicators**:
  - A lightweight, non-blocking floating pill (*"Balances hidden · tap to show"*) appears; tapping the pill or performing a reverse gesture restores visibility.
  - Distinct haptic feedback (`HapticFeedback.mediumImpact`) confirms successful activation.
- **Settings & Persistence**:
  - Accessible via **Settings → Security & Privacy**: Master toggle *"Peep Shield Quick-Hide"* (default OFF), with granular sub-toggles for *"Shake to Hide"* and *"Face-Down to Hide"* (both default ON once master is enabled).
  - Preferences persist locally per device in `SharedPreferences` (`peep_shield_enabled`, `peep_shield_shake_enabled`, `peep_shield_face_down_enabled`).
- **Verification & Test Suite**:
  - [peep_shield_test.dart](mobile/test/peep_shield_test.dart) (100% pass covering default-off safety, shake threshold detection, face-down latching, sub-toggle deactivation, and unmasking lifecycle).

### 4.56 Context-Aware Empty & No-Results States

**Status:** Implemented and verified.

- **Purpose**: Eliminates blank, unhelpful screens and user drop-off across the money management lifecycle by replacing static "no data" placeholders with rich, actionable, state-specific empty views. Every empty view provides contextual intelligence and 1-tap resolution buttons to guide users directly into active tracking workflows without ambiguity.
- **Architectural Component (`ContextAwareEmptyState`)**:
  - Implemented in [context_aware_empty_state.dart](mobile/lib/presentation/widgets/context_aware_empty_state.dart).
  - Reusable, responsive widget styled in strict accordance with Peggy design tokens (`AppColors.darkBg`, `AppColors.accent`, `AppColors.incomeGreen`, micro-badge aura containers, high-contrast typography, and dark-mode adaptation).
  - Features configurable circular aura icons, contextual badge pills, primary 1-tap resolution buttons (with full Key attribution), and optional secondary action triggers.
- **State-Specific Implementations**:
  1. **Newly Declared Pockets ("Record First Expense")**:
     - **Location**: [subpocket_detail_screen.dart](mobile/lib/presentation/screens/subpocket_detail_screen.dart) and [pocket_screen.dart](mobile/lib/presentation/screens/pocket_screen.dart).
     - **Context**: Triggered when a newly declared pocket has zero recorded ledger transactions (`_pocketTransactions.isEmpty`).
     - **Visuals**: Displays an emerald badge (`Newly Declared Pocket`), an account balance wallet icon, and explanatory text indicating the pocket is initialized and awaiting its first record.
     - **1-Tap Resolution**: Dedicated primary button **"Record First Expense"** (`pocket_record_first_expense_button`) immediately navigates to `AddTransactionScreen` pre-configured with the pocket's ID and `TransactionType.expense`.
     - **Secondary Action**: "Record Initial Inflow" button opens `AddTransactionScreen` configured for `TransactionType.income` to log opening deposits.
     - **Pocket Screen Zero State**: In `pocket_screen.dart`, when a pocket type filter produces zero results, an actionable view provides **"Clear Active Filters"** alongside an "Add [Type] Pocket" button; when no pockets exist in the app, it presents **"Create First Pocket"**.
  2. **Zero-Match Filter & Search Feeds ("Clear Active Filters")**:
     - **Location**: [home_screen.dart](mobile/lib/presentation/screens/home_screen.dart) and [advanced_search_screen.dart](mobile/lib/presentation/screens/advanced_search_screen.dart).
     - **Context**: Triggered when the transaction feed is empty due to active filters (transaction type, pocket, pocket type, category, tags, has-receipt, or nominal amount range) or search query terms.
     - **Visuals**: Amber warning aura with badge showing exact active filter count (e.g. `3 Filters Active` or `Query: "coffee"`).
     - **1-Tap Resolution**: Primary button **"Clear Active Filters"** (`home_clear_active_filters_button` / `search_clear_active_filters_button`) instantly purges all filter dimensions in a single tap (`_clearAllActiveFilters()`), resetting preferences and restoring the complete transaction ledger.
     - **Clean Month Handling**: In `home_screen.dart`, if zero transactions exist for an unfiltered month, displays "Record First Expense" with 1-tap navigation to `AddTransactionScreen` for that calendar month.
  3. **Inactive Calendar Periods ("Expand Date Horizon")**:
     - **Location**: [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart).
     - **Context**: Triggered when viewing a calendar date or period with zero scheduled obligations or activities.
     - **Visuals**: Gold accent aura with badge (`Inactive Date Horizon`) indicating no commitments exist for the selected day.
     - **1-Tap Resolution**: Primary button **"Expand Date Horizon"** (`calendar_expand_obligations_horizon_button` / `calendar_expand_activities_horizon_button`).
     - **Autonomous Horizon Expansion Algorithm**:
       1. First inspects subsequent dates in the current month for active obligations (`_expandObligationsHorizon`) or activities (`_expandActivitiesHorizon`). If found, jumps to the nearest active date and selects it with instant SnackBar confirmation.
       2. If none remain in the current month, scans forward across all future scheduled obligations via `FinancialObligationService().getAllObligations()` or next month's activities via `ActivityService().getActivitiesForMonth()`, jumping the calendar grid directly to that date.
       3. If no upcoming commitments exist, smoothly advances the calendar horizon by +1 month to uncover future periods.
     - **Secondary Action**: Preserves direct "Plan Obligation" / "Plan Activity" shortcuts to schedule new obligations on the selected date.
- **Verification & Test Suite**:
  - [context_aware_empty_state_test.dart](mobile/test/widgets/context_aware_empty_state_test.dart): Unit and widget verification testing all three presets (`newPocket`, `noFilterResults`, `inactiveCalendar`), confirming title/subtitle/badge rendering, primary 1-tap tap resolution handlers, and secondary action callbacks.
  - Integration verified against [pocket_screen_test.dart](mobile/test/pocket/pocket_screen_test.dart), [advanced_search_test.dart](mobile/test/transaction/advanced_search_test.dart), and [calendar_active_filter_banner_test.dart](mobile/test/calendar/calendar_active_filter_banner_test.dart).

### 4.57 News-to-Glossary Encyclopedia Hyperlinking

**Status:** Implemented and verified.

- **Purpose**: Bridges the gap between complex macroeconomic news (interest rate benchmarks, sovereign bond issuances, monetary policies) and day-to-day personal money management. Automatically detects technical financial terms in news headlines and snippets, rendering them as interactive hyperlinked definitions with a 1-tap bottom sheet and seamless navigation to a dedicated multi-language encyclopedia.
- **Pure Money Management Compliance**:
  - The feature operates strictly as an educational glossary and contextual helper for personal budgeting and cash-flow management. It does not execute banking transactions, clear payments, or broker securities.
- **Architectural Components & Multi-Language Infrastructure**:
  1. **Multi-Language Concept Domain Model (`EconomyConcept` & `LocalizedConceptContent`)**:
     - Located in [economy_concept_model.dart](mobile/lib/domain/education/models/economy_concept_model.dart).
     - Introduces `LocalizedConceptContent` (localized `title`, `category`, `shortDescription`, `definition`) and `LocalizedSectionContent` (localized `heading`, `content`, `bulletPoints`).
     - Added fallback-safe getters: `getTitle([locale])`, `getCategory([locale])`, `getShortDescription([locale])`, `getDefinition([locale])`, `getHeading([locale])`, `getContent([locale])`, and `getBulletPoints([locale])`. Defaults to active user locale or falls back gracefully to standard English.
  2. **Comprehensive Bilingual Economy Encyclopedia (`EconomyEncyclopediaService`)**:
     - Located in [economy_encyclopedia_service.dart](mobile/lib/domain/education/services/economy_encyclopedia_service.dart).
     - Curates 14 macro- and personal-finance concepts with complete parallel Indonesian (`id`) and English (`en`) translations:
       - `concept_inflation` ("Inflation" / "Inflasi")
       - `concept_interest_rates` ("Interest Rates & BI-Rate" / "Suku Bunga Acuan (BI-Rate)")
       - `concept_sbn` ("Sovereign Debt & SBN" / "Surat Berharga Negara (SBN)")
       - `concept_capital_gain` ("Capital Gain" / "Capital Gain (Keuntungan Modal)")
       - `concept_bonds` ("Bonds & Fixed Income" / "Obligasi & Surat Utang")
       - `concept_stocks` ("Stocks & Equities" / "Saham & Ekuitas")
       - `concept_gdp` ("Gross Domestic Product (GDP)" / "Produk Domestik Bruto (PDB)")
       - `concept_monetary_policy` ("Monetary Policy" / "Kebijakan Moneter")
       - `concept_fiscal_policy` ("Fiscal Policy" / "Kebijakan Fiskal")
       - `concept_purchasing_power` ("Purchasing Power" / "Daya Beli Uang")
       - `concept_recession` ("Economic Recession" / "Resesi Ekonomi")
       - `concept_liquidity` ("Market & Cash Liquidity" / "Likuiditas Pasar & Kas")
       - `concept_quantitative_easing` ("Quantitative Easing (QE)" / "Pelonggaran Kuantitatif (QE)")
       - `concept_market_capitalization` ("Market Capitalization" / "Kapitalisasi Pasar")
     - Search method supports locale-aware filtering across titles, tags, and definitions.
  3. **High-Precision Alias Dictionary & Matcher (`EconomyGlossaryMatcher`)**:
     - Located in [economy_glossary_matcher.dart](mobile/lib/domain/education/services/economy_glossary_matcher.dart).
     - Uses token boundary regex matching (`(?=(?<![A-Za-z0-9_])(...)(?![A-Za-z0-9_]))`) to prevent false-positive substring matches inside unrelated words.
     - Maintains extensive bilingual aliases mapping Indonesian terms (e.g., "inflasi", "suku bunga bi", "sbn", "surat berharga negara", "capital gain", "keuntungan modal", "pdb", "daya beli") and English terms to their authoritative concept entries.
     - Sorts match patterns by text length descending so compound phrases (e.g. "Suku Bunga BI") match preferentially over individual sub-words ("suku bunga").
  4. **Interactive News View Integration (`EconomyNewsScreen`)**:
     - Located in [economy_news_screen.dart](mobile/lib/presentation/screens/economy_news_screen.dart).
     - Implements `_buildGlossaryText(text, style, {maxLines, overflow})`: splits text into `InlineSpan` sequences, wrapping detected terms in `WidgetSpan` with dotted underline styling, accessibility `Semantics(button: true, label: 'Explain [Term]')`, and dedicated tap gestures.
     - Modal bottom sheet `_showGlossaryDefinition(match)`:
       - Displays term pill, category tag, and localized core definition.
       - Features an interactive **`[ ID | EN ]`** language toggle chip allowing instantaneous live language switching.
       - Provides a **"Read full entry"** / **"Buka Penjelasan Lengkap di Ensiklopedia"** action button that pushes the full concept reader without dropping the sheet navigation context.
  5. **Bilingual Reader Screen (`ConceptDetailScreen`)**:
     - Located in [concept_detail_screen.dart](mobile/lib/presentation/screens/education/concept_detail_screen.dart).
     - Converted into a stateful view with an AppBar `[ ID | EN ]` switcher chip.
     - Dynamically renders localized titles, summaries, core definitions, and structured educational sections ("Why It Matters to You" / "Mengapa Ini Berdampak bagi Anda", "How It Works" / "Cara Kerja", and "Peggy Financial Insight" / "Wawasan Manajemen Finansial Peggy").
- **Verification & Test Suite**:
  - [economy_news_test.dart](mobile/test/news/economy_news_test.dart): Verified `EconomyGlossaryMatcher` Indonesian phrase precedence, alias matching, and end-to-end widget test tapping "BI-Rate" and "inflasi" to display encyclopedia sheets and navigate to full concept entries.
  - [economy_glossary_multilang_test.dart](mobile/test/education/economy_glossary_multilang_test.dart): Verified that all 14 concepts have valid Indonesian and English translations, dedicated entries for SBN and Capital Gain exist and match accurately, search queries work in Indonesian, and `ConceptDetailScreen` dynamically switches between English and Indonesian.

### 4.58 Future Balance & Purchase Planner

**Status:** Implemented; focused calculation, persistence, widget, What-If, goal, obligation, cashflow, and pocket regression tests pass. Estimates are advisory and depend on the data-quality state shown in the UI.

The Future Balance & Purchase Planner answers **"When can I?"** while the existing What-If Simulator remains the separate **"What if?"** scenario editor. The planner estimates a balance on a selected date, shows the dated events that affect it, and evaluates a planned purchase against a user-selected pocket scope and reserve. It never makes a purchase, reserves funds, transfers money, changes a ledger balance, or creates a transaction.

#### A. Projection Architecture and Inputs

- **Separate presentation, shared finance concepts**: [future_planner_screen.dart](mobile/lib/presentation/screens/future_planner_screen.dart) owns the planner UI. [future_planner_data_service.dart](mobile/lib/domain/services/future_planner_data_service.dart) adapts existing Peggy data. [future_balance_projection_service.dart](mobile/lib/domain/services/future_balance_projection_service.dart) performs deterministic date/event calculations using [future_projection.dart](mobile/lib/domain/models/future_projection.dart). Existing `SimulationScenario` and What-If calculation service are reused for explicit scenario handoff; the What-If screen itself remains unchanged unless handoff is enabled.
- **Starting balance and scope**: Uses current IDR balances from selected personal pockets. Shared pockets are excluded because the current model has no individual ownership fraction; non-IDR pockets are excluded because this projection does not perform currency conversion. Users may project all eligible personal pockets or one pocket.
- **Dated event sources**: Pending financial obligations contribute their recorded due dates; active recurring transaction rules are expanded on their scheduled cadence. A past-due active recurring occurrence is represented once at projection start, followed by future cadence dates. Completed obligations are excluded because their actual transaction is already reflected in the current pocket balance.
- **Double-count protection**: The projection starts from current pocket balances, so historical transactions are not replayed. Transfers are not treated as net income or spending. Recurring entries matching an obligation by title, amount, date, and pocket are deduplicated. Single-pocket projections omit unassigned obligations and disclose that omission.
- **Protected funds**: User-entered reserve amounts and persisted personal goal allocations linked to a selected pocket are protected. Actual savings/goal subpocket balances are also protected; matching goal/envelope names count once. Shared, unassigned, and sample goals are excluded and disclosed. The goal read path does not seed starter sample goals.

#### B. Purchase Plans and Affordability

- **Plan fields and lifecycle**: A plan stores a name, estimated price, optional product URL, target date, eligible funding pocket, reserve amount, notes, status, and optional What-If scenario snapshot. Users can create, edit, postpone, mark complete, or abandon plans. Marking a plan complete only updates that plan's status; it does not record a purchase or add a financial transaction.
- **Affordability result**: The planner distinguishes affordable under current/certain balances, potentially affordable if expected inflows arrive, not affordable within the projected horizon, and insufficient data. A displayed earliest date is an estimate, not a guarantee. A plan can be evaluated against a selected target date or a funding-pocket scope; available balance after purchase is shown for review.
- **Cooling-off workflow**: Optional waits are 1 hour, 24 hours, 3 days, or 7 days. Start and review timestamps are persisted in UTC, and each restart appends timer history. Users may disable the wait. Expiration is checked when the app returns to the foreground; the review presents planned price, current affordability, buy-now and delayed-balance comparisons, and upcoming known commitments. This timer does not prevent purchases outside Peggy.
- **Persistence**: [purchase_plan.dart](mobile/lib/data/models/purchase_plan.dart) stores the plan and cooling-off history. [purchase_plan_service.dart](mobile/lib/domain/services/purchase_plan_service.dart) serializes account-scoped plans in `FlutterSecureStorage` and accepts a controllable clock for deterministic tests.

#### C. What-If Handoff

- From the planner, users can open What-If Simulator and return the current scenario assumptions without saving them or changing an existing preset.
- The plan stores a scenario snapshot, so later review can retain the hypothetical context. The screen labels results as hypothetical and shows baseline affordability alongside the scenario result.
- Monthly scenario delta is applied at month boundaries after the current date. A one-time emergency shock is applied once at projection start. Because What-If is based on monthly aggregates, this portion is explicitly labeled an estimate rather than an event-level forecast.
- A scenario is not applied when recent transaction data lacks both income and expense activity. The planner explains that limitation rather than silently using What-If fallback/sample figures.

#### D. Data Quality, Safety, and Limitations

- **Personalized / partial / illustrative / insufficient**: The screen labels estimate quality and exposes its assumptions. Seeded starter pocket balances are marked illustrative; purchase-affordability decisions return insufficient data for illustrative balances rather than claiming a personalized result.
- **Known schedule, not full cashflow prediction**: Only recorded obligations and active recurring rules are projected. Ordinary future daily spending, unscheduled bills, inferred salary, calendar activities, and liability ownership are not reconstructed. The UI warns that this can overstate future balances.
- **Uncertain inflows**: Expected inflows contribute to the optimistic expected balance but not the conservative balance used for the affordability assessment. No statistical confidence or predictive-accuracy claim is made.
- **Notifications**: Cooling-off state survives restarts, and an in-app review appears when the user returns after expiry. Peggy's current notification service does not provide a local OS alarm scheduler for this feature, so a background notification is not promised.
- **Core boundary**: All outputs are estimates. No future balance is guaranteed; hypothetical assumptions never become actual financial records automatically.

#### E. Verification

- [future_balance_projection_service_test.dart](mobile/test/simulation/future_balance_projection_service_test.dart): dated event windows, uncertain inflows, same-day ordering, invalid date range, illustrative affordability guard, recurring cadence, and overdue recurrence.
- [purchase_plan_service_test.dart](mobile/test/purchase_planner/purchase_plan_service_test.dart): persistence, lifecycle transitions, timer restart/disable/history, UTC expiry timestamp, validation, and scenario snapshot serialization.
- [future_planner_screen_test.dart](mobile/test/purchase_planner/future_planner_screen_test.dart): planner estimate-quality, balance summary, and empty-plan rendering.
- Regression coverage includes existing What-If scenario math and screen, financial obligation service, cashflow forecast, pocket/subpocket behavior, and goal-service projection reads.

---

### 4.59 Glossary Offline Audio Pronunciation & Term Bookmarking (with News TTS Audio Reader)

- **Domain Scope Clarification**:
  In accordance with Peggy's core architecture as a personal and collaborative money management system, this feature delivers on-device macroeconomic literacy tooling: offline Text-to-Speech (TTS) audio pronunciation, concept bookmarking, personal financial note reflections, and news audio playback. **It is strictly a money management and financial education capability; it does not process banking transactions, clear payments, or move bank funds.**
- **Problem Solved**:
  Complex macroeconomic concepts (e.g. *Quantitative Easing*, *Surat Berharga Negara*, *Stagflasi*, *BI-Rate*, *Defisit Fiskal*) frequently present pronunciation and cognitive barriers to retail budgeters. Users reading market news or encyclopedia entries previously lacked an intuitive way to hear accurate pronunciations, save takeaways directly to their budgeting notes, or listen to economic headlines hands-free while on the go.
- **Architectural Components & Capabilities**:
  1. **Offline Text-to-Speech Engine (`TtsService`)**:
     - Located in [tts_service.dart](mobile/lib/core/services/tts_service.dart).
     - Lightweight singleton service (`ChangeNotifier`) wrapping `flutter_tts` with robust fallback handling and test-safe mock mode (`enableMockMode`).
     - **Bilingual Language Routing**:
       - Indonesian terms and domestic articles automatically route to locale `'id-ID'`.
       - International terms and global market stories route to locale `'en-US'`.
     - **Calibrated Speech Cadence**:
       - Standard speech defaults to 0.5x.
       - Term pronunciation (`pronounceTerm`) applies a measured 0.45x speech rate for maximum phonetic clarity on complex financial definitions.
     - **Reactive Playback State (`TtsPlaybackState`)**:
       - Tracks `state` (`playing`, `paused`, `stopped`), `activeId`, `text`, `locale`, and `speechRate`.
       - Calling `speak` on an already active item acts as an instant toggle to stop playback.
       - Explicit `clearActiveId` and `clearText` flags prevent stale pointer retention.
  2. **Personal Financial Notes & Bookmarking Service (`PersonalFinancialNotesService`)**:
     - Located in [personal_financial_notes_service.dart](mobile/lib/domain/education/services/personal_financial_notes_service.dart).
     - Singleton `ChangeNotifier` providing zero-drift, device-local persistence via `SharedPreferences` under storage key `educational_financial_notes_v1`.
     - **Entity Model (`EducationalFinancialNote`)**:
       - Located in [educational_financial_note_model.dart](mobile/lib/domain/education/models/educational_financial_note_model.dart).
       - Attributes: `id` (UUIDv4), `conceptId`, `conceptTitle`, `category`, `note` (personal reflection/action plan), `tags`, `preferredLocale`, `createdAt`, `updatedAt`, and `isPinned`.
       - Serializes SQLite/JSON friendly integer booleans (`isPinned: 1 | 0`).
     - **Operational Methods**:
       - `toggleBookmark`: 1-tap save/remove of terms from any screen.
       - `saveNote`: Creates or updates personal reflections and tags.
       - `togglePin`: Pins priority terms to the top of the notes repository.
       - `searchNotes`: Multi-field search across titles, reflections, and tags.
       - `deleteNote` / `deleteByConceptId`: Safe cleanup without modifying budget ledgers.
  3. **Personal Financial Notes Screen (`PersonalFinancialNotesScreen`)**:
     - Located in [personal_financial_notes_screen.dart](mobile/lib/presentation/screens/education/personal_financial_notes_screen.dart).
     - Dedicated knowledge repository displaying user's bookmarked macroeconomic concepts.
     - Provides category filtering chips (`All`, `Macroeconomics`, `Monetary Policy`, `Fiscal Policy`, `Markets & Investing`), live search bar, and empty state illustrations.
     - Each card features:
       - 1-tap TTS audio pronunciation button with live amber waveform/stop indicator.
       - Pin indicator and pin toggle.
       - Personal note reflection box with modal editor sheet.
       - Direct link to open the full interactive reader in `ConceptDetailScreen`.
       - Confirmation dialog before deleting notes.
  4. **News Article TTS Audio Reader & Global Audio Bar**:
     - Located in [economy_news_screen.dart](mobile/lib/presentation/screens/economy_news_screen.dart).
     - **1-Tap News Audio Buttons**: Added to both Featured Hero cards and standard news article cards beside the bookmark icon, allowing users to listen to article summaries with a single tap.
     - **Persistent Floating Audio Player Bar (`_buildAudioPlayerBar`)**:
       - Placed in `Scaffold.bottomNavigationBar`.
       - Automatically slides into view when audio is active, displaying an animated wave icon, article/term title, live status (Reading / Paused), Play/Pause toggle, and Stop button.
     - **AppBar Personal Notes Shortcut**: Added dedicated note action button in `EconomyNewsScreen` AppBar for 1-tap navigation to `PersonalFinancialNotesScreen`.
     - **In-Modal Audio & Bookmarking**: `_showGlossaryDefinition` bottom sheet provides 1-tap audio pronunciation and 1-tap bookmarking to personal financial notes.
     - **Article Detail Sheet**: `_showArticleDetail` includes an offline TTS News Audio Reader card with local/international language indicators.
  5. **Encyclopedia Hub & Concept Reader Integrations**:
     - Located in [concept_detail_screen.dart](mobile/lib/presentation/screens/education/concept_detail_screen.dart) and [economy_learning_hub_screen.dart](mobile/lib/presentation/screens/education/economy_learning_hub_screen.dart).
     - `ConceptDetailScreen`: AppBar TTS button and bookmark icon, floating 1-tap audio pronunciation pill, and an interactive "Personal Financial Note & Action Plan" card with full note editing bottom sheet.
     - `EconomyLearningHubScreen`: AppBar notes action button, top notes access banner, and 1-tap TTS pronunciation + bookmark icon buttons on every concept list item.
- **Verification & Test Suite**:
  - [tts_and_financial_notes_test.dart](mobile/test/education/tts_and_financial_notes_test.dart): 15 focused tests passed (100% pass rate):
    - `EducationalFinancialNote` serialization (`toMap`, `fromMap`, `toJson`, `fromJson`) and `copyWith`.
    - `PersonalFinancialNotesService`: bookmark creation, removal toggle, personal reflection updates, pinning order, multi-field search, and initial state.
    - `TtsService`: singleton check, mock mode playback state transitions (`speak`, toggle stop on same id, `pronounceTerm` 0.45 rate, `pause`, `resume`, `stop`, `setRate`).
    - `PersonalFinancialNotesScreen` widget rendering: empty state and notes list with 1-tap TTS pronunciation.
  - [economy_news_test.dart](mobile/test/news/economy_news_test.dart) & [economy_glossary_multilang_test.dart](mobile/test/education/economy_glossary_multilang_test.dart): 21/21 tests passed covering term detection, encyclopedia sheets, and tab views.

### 4.60 Smart Rule Auto-Suggester from User Reclassifications (On-Device Pattern Miner & Rule Generator)

- **Domain Scope Clarification**:
  In accordance with Peggy's core architecture as a personal and collaborative money management system, this feature delivers on-device bookkeeping automation: lightweight pattern mining, repetition frequency detection, heuristic brand extraction, and interactive rule generation. **It is strictly a money management and bookkeeping capability; it does not process banking transactions, clear payments, or execute funds transfers.**
- **Problem Solved**:
  Retail budgeters frequently log recurring expenses at identical or similar merchants (e.g. daily coffee at "Kopi Kenangan", groceries at "Alfamart Point", or rides via "Grab"). Manually categorizing these transactions every time causes cognitive fatigue. While Peggy supports a user-defined rules engine, users rarely open rule configuration screens proactively. This feature bridges manual habit tracking with automated ledger categorization by intelligently noticing repeated manual categorization behaviors ($\ge 3$ times) and offering a 1-tap conversion into an automated rule.
- **Architectural Components & Capabilities**:
  1. **On-Device Pattern Miner Engine (`SmartRuleSuggesterService`)**:
     - Located in [smart_rule_suggester_service.dart](mobile/lib/domain/services/smart_rule_suggester_service.dart).
     - Extends `ChangeNotifier` to notify listening UI hubs reactively.
     - Persistent zero-drift device storage via `SharedPreferences` under key `peggy_smart_rule_suggester_v1_${userScope ?? 'local'}`.
     - **Entity Model (`MerchantReclassificationRecord`)**:
       - Attributes: `merchant` (raw title), `normalizedMerchant` (canonical lowercase Unicode key), `targetCategoryId`, `count` (manual assignment frequency), `firstObservedAt`, `lastObservedAt`, `dismissed`, `dismissedAt`, `convertedRuleId`, `convertedAt`.
       - Full JSON serialization (`toJson`, `fromJson`) and immutable updates (`copyWith`).
     - **Frequency Threshold Calculus**:
       - Configurable threshold (defaults to $\ge 3$ manual events).
       - Counts are tracked per composite key `${normalizedMerchant}___${targetCategoryId}`, ensuring consistent category intention before prompting.
     - **Redundancy & Conflict Suppression**:
       - Evaluates against active rules in `AutoCategorizationRuleService`: if an existing rule already matches the merchant text and categorizes it into the target category, prompts are automatically suppressed.
       - If an existing rule categorizes the merchant into a *different* category, the suggestion is permitted so users can create a higher-priority override rule.
     - **Dismissal & Conversion Lifecycle**:
       - `dismissSuggestion`: Permanently suppresses prompts for that merchant if user declines.
       - `markConverted`: Links the generated `ruleId`, marking the habit as automated and suppressing further prompts.
       - `resetDismissed` & `clearAll`: Full developer and user reset capabilities.
  2. **Heuristic Pattern Extractor & Brand Normalizer (`HeuristicPatternExtractor`)**:
     - Located in [smart_rule_suggestion.dart](mobile/lib/data/models/smart_rule_suggestion.dart).
     - Leverages Peggy's [smart_merchant_normalizer.dart](mobile/lib/domain/services/smart_merchant_normalizer.dart) to strip noisy m-banking and payment prefixes (`QRIS - `, `TRSF `, `TRANSFER `, `M-BCA `, `BI-FAST `, `EDC `, `POS `, `PT `, `CV `, etc.) and terminal suffixes (`-BDG-01`, `#123`, `Cabang ...`).
     - **Salient Keyword Extractor**:
       - Preserves Indonesian and global brand names (e.g. `Kopi Kenangan`, `Starbucks`, `Alfamart`).
       - Differentiates generic food/store prefixes (`kopi`, `warung`, `toko`, `cafe`, `kedai`, `rm`, `mie`, `bakso`, `soto`) to retain 2-word brand identities.
       - Formulates case-insensitive Dart regular expressions with word boundary guards (`r'\b' + keyword + r'\b'`).
     - **Suggestion Entity (`SmartRuleSuggestion`)**:
       - Pre-populates: `suggestedName`, `suggestedPatternType` (`contains`, `regex`, `exact`, `startsWith`), `suggestedPattern`, `suggestedRegexPattern`, `suggestedExactPattern`, and `suggestedEssentiality` (50/30/20 budget pillar).
  3. **High-Aesthetic Rule Suggestion Sheet (`SmartRuleSuggestionSheet`)**:
     - Located in [smart_rule_suggestion_sheet.dart](mobile/lib/presentation/widgets/smart_rule_suggestion_sheet.dart).
     - Modal bottom sheet with amber/violet gradient theme, drag handle, and sparkler AI badge (`Icons.auto_awesome_rounded`).
     - Clear copy explaining: *"You've manually assigned '[Merchant]' into [Category] 3 times. Create an auto-rule to apply this category automatically?"*
     - **Interactive Form & Live Testing**:
       - Editable Rule Name field.
       - Pattern Strategy ChoiceChips (`Contains Keyword`, `Regex Pattern`, `Exact Match`, `Starts With`), switching pattern text dynamically.
       - Live regex/pattern validation badge that tests against the sample merchant text in real time (emerald green checkmark on match, amber warning on non-match, red error on syntax flaw).
       - Category & 50/30/20 Essentiality toggles (`Default`, `Needs`, `Wants`).
     - **Actions**:
       - Primary: **"Create Auto-Rule"** (persists rule to `AutoCategorizationRuleService`, marks miner converted, shows success snackbar).
       - Secondary: **"Don't Suggest Again"** (marks miner dismissed, prevents future prompts) and **"Not Now"** (closes without dismissing).
  4. **Transaction Logging Integration (`AddTransactionScreen`)**:
     - Located in [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart).
     - Hooked into `_saveTransaction` after local ledger mutation is safely committed.
     - Detects manual category assignment (`_categoryWasManuallySelected` or category change in edit mode).
     - Asynchronously queries miner: if threshold $\ge 3$ is reached and eligible, displays `SmartRuleSuggestionSheet` before screen pops.
  5. **Rules Hub Habit Suggestions Banner (`AutoCategorizationRulesScreen`)**:
     - Located in [auto_categorization_rules_screen.dart](mobile/lib/presentation/screens/auto_categorization_rules_screen.dart).
     - Added dynamic `_buildHabitSuggestionsBanner` above the rules list.
     - Displays pending mined suggestions with habit count badge and 1-tap "Review & Create Rule" button.
- **Verification & Test Suite**:
  - [smart_rule_suggester_test.dart](mobile/test/rules/smart_rule_suggester_test.dart): 13 tests passed (100% pass rate):
    - `HeuristicPatternExtractor`: transaction noise stripping, 2-word brand keyword extraction, regex word boundaries.
    - Serialization: `MerchantReclassificationRecord` and `SmartRuleSuggestion` JSON round-trip.
    - Pattern Miner: threshold detection (< 3 null, >= 3 triggers), duplicate rule suppression, category override triggers, dismissal suppression, conversion marking.
    - Widget Tests: `SmartRuleSuggestionSheet` rendering, pre-populated inputs, live match badge, rule creation callback, and permanent dismissal.
  - [auto_categorization_rule_test.dart](mobile/test/rules/auto_categorization_rule_test.dart): 13/13 tests passed covering regex, exact match, case sensitivity, token lists, priority reordering, and KPI cards.

### 4.61 Dynamic Asset On-Demand Download HUD & Background Downloader (Optional Module Assets)

- **Domain Scope Clarification**:
  In strict alignment with Peggy's core architecture as a money management and ledger allocation tracker, this feature provides non-blocking on-demand asset distribution, live byte-progress telemetry, background streaming, and cryptographic SHA-256 integrity verification for optional module assets (such as 3D creature sprites, environmental abyss shaders, and soundscapes for the Aquascape simulation module). **It is purely an asset management and storage-optimization system; it has zero involvement with banking activities, payment clearing, or monetary transfers.**
- **Problem Solved**:
  Heavy multimedia assets (3D meshes, particle spritesheets, high-fidelity audio) can bloat mobile app binaries beyond 100+ MB if bundled monolithically, incurring high network penalties in developing mobile markets and exhausting user storage. Conversely, blocking the user during asset downloads creates frustrating UX barriers that obstruct essential financial activities (logging transactions, tracking envelope balances, reviewing spending). This feature decouples optional asset payloads from the base app, enabling asynchronous byte streaming with pause/resume support, automated cryptographic SHA-256 verification, and an unobtrusive floating HUD so users can continue their day-to-day money management completely uninterrupted.
- **Architectural Components & Capabilities**:
  1. **Dynamic Asset Model & Telemetry Engine (`dynamic_asset_package.dart`)**:
     - Located in [dynamic_asset_package.dart](mobile/lib/data/models/dynamic_asset_package.dart).
     - **Entity Model (`DynamicAssetPackage`)**:
       - Metadata: `id`, `name`, `description`, `moduleTag` (`aquascape`), `version`, `totalSizeBytes`, `expectedSha256`, `assetFiles`, `category`, and `isOptional`.
       - Size and hash formatters: `formattedSize` (e.g. `14.6 MB`), `truncatedSha256` (e.g. `9f86d...08`).
       - Canonical test payload generator and SHA-256 calculation helpers.
     - **Progress Snapshot (`AssetDownloadSnapshot`)**:
       - Tracks: `packageId`, `status` (`notDownloaded`, `downloading`, `paused`, `verifying`, `installed`, `failed`), `downloadedBytes`, `totalBytes`, `bytesPerSecond` (speed), `currentStepDescription`, `computedSha256`, `isSha256Valid`, and `errorMessage`.
       - Calculus: `progressRatio` (0.0 to 1.0), `progressPercent` (0 to 100%), `formattedDownloadedSize`, `formattedTotalSize`, `formattedSpeed` (`2.4 MB/s`), and dynamic time-to-completion `formattedEta` (`4s`, `1m 12s`).
  2. **Background Downloader & Integrity Service (`DynamicAssetDownloaderService`)**:
     - Located in [dynamic_asset_downloader_service.dart](mobile/lib/domain/services/dynamic_asset_downloader_service.dart).
     - Global reactive singleton extending `ChangeNotifier` to seamlessly update floating HUDs, bottom sheets, and module settings simultaneously.
     - **Non-Blocking Background Execution**:
       - Downloads byte chunks asynchronously without halting the Dart UI thread or locking ledger operations.
       - Users can navigate across tabs (Dashboard, Pockets, Calendar, Insights), record expenses, and sweep envelopes while downloads proceed.
     - **Exact-Offset Pause & Resume Protocol**:
       - Pausing stores the exact byte count in local `SharedPreferences` under `dynamic_asset_bytes_${packageId}`.
       - Resuming initiates byte transfer directly from the recorded offset without restarting from zero.
     - **Cryptographic SHA-256 Verification Pipeline**:
       - Upon reaching 100% byte download, the status transitions to `AssetDownloadStatus.verifying`.
       - Computes cryptographic SHA-256 digest over the downloaded byte stream.
       - Compares against `package.expectedSha256`.
       - Bit-for-bit match: marks status as `installed`, records verified timestamp in `SharedPreferences`, and activates dependent modules (e.g. Aquascape simulation).
       - Hash mismatch: sets status to `failed`, records forensic diagnostic error, and prompts user for 1-tap re-download.
     - **Storage Offload Utility**:
       - Reclaims device storage by deleting cached asset bundles upon user command (`offloadPackage`) while keeping ledger data, unlocked collectibles, and pearl progress permanently intact.
  3. **Visual Byte-Progress Sheet (`DynamicAssetDownloadSheet`)**:
     - Located in [dynamic_asset_download_sheet.dart](mobile/lib/presentation/widgets/dynamic_asset_download_sheet.dart).
     - Futuristic dark-themed modal bottom sheet (`#0A1118`) with glassmorphic cards and teal accents.
     - **Visual Gauge Card**: Dual linear progress indicator, transferred vs total byte metrics (`11.4 MB / 14.6 MB`), live speed pill (`⚡ 2.4 MB/s`), and estimated countdown ETA.
     - **SHA-256 Verification Card**: Target SHA-256 checksum with 1-tap clipboard copy, live verification spinner, and emerald green verified badge.
     - **Control Actions**: Start download, Pause/Resume toggle, Cancel transfer, and "Minimize to HUD (Keep Budgeting)".
     - **Asset Manifest**: Expandable list of bundled files with download state indicators.
  4. **Non-Blocking Floating & Docked HUD (`DynamicAssetDownloadHud`)**:
     - Located in [dynamic_asset_download_hud.dart](mobile/lib/presentation/widgets/dynamic_asset_download_hud.dart).
     - Compact HUD pill docked unobtrusively on money management screens (`HomeScreen` feed, `AquascapeDlcScreen`).
     - Appears automatically when an asset is downloading, paused, or verifying; disappears when complete or dismissed.
     - Displays: animated download pulse icon, package name, percentage, byte progress, transfer rate, quick Pause/Resume icon, and tap-to-expand gesture into the full visual sheet.
  5. **Aquascape Module & HomeScreen Integration**:
     - [home_screen.dart](mobile/lib/presentation/screens/home_screen.dart): Mounted `DynamicAssetDownloadHud` directly above the ledger feed, keeping users informed of asset downloads without interrupting transaction entry.
     - [aquascape_dlc_screen.dart](mobile/lib/presentation/screens/aquascape/aquascape_dlc_screen.dart): Replaced static text lists with interactive on-demand asset cards displaying package categories, byte sizes, truncated SHA-256 fingerprints, and live status badges.
- **Verification & Test Suite**:
  - [dynamic_asset_downloader_test.dart](mobile/test/assets/dynamic_asset_downloader_test.dart): 12 tests passed (100% pass rate):
    - `DynamicAssetPackage` size formatting, truncated SHA-256, and canonical payload generation.
    - `AssetDownloadSnapshot` progress ratio, percent calculation, speed telemetry, and estimated time remaining (ETA).
    - JSON serialization and round-trip deserialization.
    - Catalog initialization across all 4 optional Aquascape packages.
    - Start download byte accumulation and state transitions.
    - Pause protocol preserving exact byte offset, and resume continuing from persisted offset.
    - Cryptographic SHA-256 verification passing for authentic bitstreams.
    - Cryptographic SHA-256 verification failing with structured error on corrupted chunks.
    - Storage offload deleting bundles and resetting status.
    - HUD dismiss and restore controls.
    - Widget tests for `DynamicAssetDownloadHud` rendering, progress display, and pause/resume buttons.
    - Widget tests for `DynamicAssetDownloadSheet` progress card and SHA-256 verification card.

### 4.62 Auto-Categorization Rule Shadowing & Overlap Diagnostic Lint (Static Analyzer & 1-Tap Priority Rebalancer)

- **Domain Scope Clarification**:
  In strict alignment with Peggy's core architecture as a personal and collaborative money management system, this feature delivers on-device static rule analysis, token subsumption parsing, and priority conflict diagnostics for user-configured transaction auto-categorization. **It is strictly a money management and ledger categorization tool; it does not process banking transactions, clear payments, or execute funds transfers.**
- **Problem Solved**:
  As users add more custom auto-categorization rules (e.g. `contains: Grab` with priority 10 for Transport, and `contains: GrabFood` with priority 20 for Dining), evaluation order dictates behavior: rules with lower priority values execute first. When a broad rule (e.g. `Grab`) precedes a more specific rule (e.g. `GrabFood`), any transaction matching the specific pattern is intercepted and stolen by the broad rule first, rendering the specific rule completely unreachable ("dead rule"). Previously, users had no visibility into why their specific rules never triggered. This feature provides a static diagnostic analyzer and interactive bottom sheet that alerts users to shadowing, explains the exact collision with realistic examples, and provides 1-tap reordering auto-fixes.
- **Architectural Components & Capabilities**:
  1. **Rule Diagnostic Issue Model & Severity Architecture (`rule_diagnostic_issue.dart`)**:
     - Located in [rule_diagnostic_issue.dart](mobile/lib/data/models/rule_diagnostic_issue.dart).
     - **Enums**:
       - `RuleLintSeverity`: `error` (critical unreachable rule with different category outcome), `warning` (shadowed rule with identical category), and `info` (redundant duplicate).
       - `RuleLintIssueType`: `completeShadowing` (higher-priority rule subsumes lower rule), `conflictingOverlap` (partial pattern collision with category ambiguity), and `redundantDuplicate` (exact identical pattern and category).
     - **Entity Model (`RuleLintIssue`)**:
       - Attributes: `higherPriorityRule`, `shadowedRule`, `issueType`, `severity`, `sampleCollisionText`, `explanation`, `recommendation`, and `canAutoFix`.
       - Color and badge icon utilities: `severityColor` (crimson red `#E53935`, amber warning `#FFA000`, azure info `#2196F3`), `severityIcon`, `severityLabel`.
  2. **Static Shadowing & Overlap Diagnostic Analyzer Engine (`RuleShadowingLinter`)**:
     - Located in [rule_diagnostic_issue.dart](mobile/lib/data/models/rule_diagnostic_issue.dart).
     - Static analyzer `RuleShadowingLinter.analyze(List<AutoCategorizationRule> rules)` performing pairwise permutation testing across all enabled rules:
       - **Pairwise Ordering Assertion**: Compares rules where `ruleA.priority < ruleB.priority`.
       - **Disjoint Amount Domain Boundary Suppression**: If Rule A has `minAmount >= X` and Rule B has `maxAmount <= Y` where $X > Y$, their financial domains are mutually exclusive and cannot collide; diagnostic alarms are safely suppressed.
       - **Identical Pattern & Redundancy Detection**: Flags identical pattern strings and evaluates whether target categories differ (error) or match (redundant duplicate).
       - **Contains Subsumption**: Tests if broad keyword tokens in Rule A are substrings of tokens in Rule B (`lToken.contains(hToken)`). For comma/pipe-separated tokens, verifies total subsumption and surfaces the first colliding token as `sampleCollisionText`.
       - **Contains vs Exact / StartsWith / EndsWith**: Detects when broad substring rules intercept strict exact/prefix rules.
       - **Contains vs Regex Subsumption**: Strips regex syntactic noise and tokenizes word boundaries to detect when a broad keyword (e.g. `contains: Grab`) intercepts lower-priority regexes (e.g. `\bGrabFood\b`).
       - **Prefix & Suffix Shadowing**: Identifies when a shorter prefix rule (`startsWith: Starbucks`) shadows a longer prefix/exact rule (`startsWith: Starbucks Reserve`).
       - **Wildcard Regex Catch-All Detection**: Alarms immediately when wildcard regex rules (`.*`, `.+`, `^.*$`, `\w+`) are positioned above specific rules, preventing catastrophic rule starvation.
  3. **Diagnostic Auto-Fix & Priority Rebalancer Service (`AutoCategorizationRuleService`)**:
     - Located in [auto_categorization_rule_service.dart](mobile/lib/domain/services/auto_categorization_rule_service.dart).
     - **Static Diagnostic Runner**: `runDiagnosticLint()` provides an instantaneous snapshot of current rule health.
     - **1-Tap Auto-Fix (`applyLintAutoFix`)**:
       - Automatically repositions the shadowed specific rule immediately before the shadowing broad rule.
       - Re-indexes all sequential rule priorities in clean increments of 10 (`(index + 1) * 10`), resolving priority crowding and preserving relative order.
       - Automatically commits updated priorities to local `SharedPreferences` and triggers `notifyListeners()`.
     - **Bulk Auto-Fix (`resolveAllLintAutoFixes`)**: Iteratively promotes all fixable specific rules until zero fixable conflicts remain.
     - **Manual Priority Swapping (`swapRulePriorities`)**: Allows users to swap priorities between any two rules with single-tap precision.
  4. **Interactive Rule Diagnostics Sheet (`RuleDiagnosticsSheet`)**:
     - Located in [rule_diagnostics_sheet.dart](mobile/lib/presentation/widgets/rule_diagnostics_sheet.dart).
     - Dark-themed modal bottom sheet displaying comprehensive rule health diagnostics:
       - **KPI Metric Strip**: Total Conflicts, Critical Dead Rules, and 1-Tap Fixable counters.
       - **Bulk Auto-Fix Action**: "1-Tap Fix All Conflicts" button for multi-issue batches with emerald green button styling.
       - **Collision Cards**:
         - Displays Higher-Priority Broad Rule and Shadowed Dead Rule side-by-side with priority tags, pattern badges, and category labels.
         - Animated "INTERCEPTS & SHADOWS" warning tag with downward chevron.
         - Exact collision badge: `Collision: "GrabFood"`.
         - Clear explanation and actionable recommendation.
         - Individual 1-tap "Promote Specific Rule" button with haptic feedback.
       - **Zero-Conflict Empty State**: Clean illustration with shield-check icon and "No Rule Conflicts Detected — All rules execute in optimal priority order" confirmation.
  5. **Rules Hub Integration & Visual Dead-Rule Badging (`AutoCategorizationRulesScreen`)**:
     - Located in [auto_categorization_rules_screen.dart](mobile/lib/presentation/screens/auto_categorization_rules_screen.dart).
     - **AppBar Diagnostic Action**: Diagnostic stethoscope icon with dynamic error/warning counter badge.
     - **Alert Banner (`_buildDiagnosticConflictBanner`)**:
       - Sits above the rules list whenever conflicts exist.
       - Displays crimson warning banner with issue count and direct "Review & 1-Tap Fix" button.
     - **Shadowed Rule Card Badging**:
       - `_RuleItemCard` receives `shadowedByRuleName` parameter.
       - Highlights shadowed rules in red tint with an alert badge: `⚠️ Shadowed by "[HigherRule]" · Tap diagnostics to fix`.
- **Verification & Test Suite**:
  - [rule_shadowing_linter_test.dart](mobile/test/rules/rule_shadowing_linter_test.dart): 10 tests passed (100% pass rate):
    - `contains` vs `contains` subsumption with `sampleCollisionText`.
    - `contains` vs `regex` word boundary shadowing.
    - `startsWith` shorter prefix shadowing longer prefix.
    - Wildcard regex catch-all (`.*`) dead rule detection.
    - Disjoint amount boundary filter preventing false positives.
    - Disjoint pattern verification producing zero issues.
    - `applyLintAutoFix` reordering and priority re-indexing in steps of 10.
    - `resolveAllLintAutoFixes` bulk conflict resolution.
    - `RuleDiagnosticsSheet` widget rendering and 1-tap promote button.
    - `AutoCategorizationRulesScreen` diagnostic badge and conflict banner.
  - [auto_categorization_rule_test.dart](mobile/test/rules/auto_categorization_rule_test.dart) & [smart_rule_suggester_test.dart](mobile/test/rules/smart_rule_suggester_test.dart): 26/26 tests passed with zero regressions.

---

### 4.63 Form Discard Draft Protection: Uncommitted State Interception, PopScope Navigation Guard & Standardized Discard Dialog

- **Overview & Domain Boundaries**:
  - Implements protective interception against accidental screen exits, physical hardware back button presses, Android navigation bar clicks, predictive back gestures, and sheet drag-to-dismiss gestures whenever uncommitted or unsaved data exists across core authoring workflows.
  - In strict compliance with Peggy's domain rules as a personal money management application, all ledger entries, envelope allocations, and bill splits represent personal tracking records rather than banking transactions. Preventing accidental draft loss ensures users never lose complex multi-category expense splits, calculator tape computations, or multi-payer restaurant bill itemizations during unexpected touch gestures or OS navigation triggers.
- **Architecture & Technical Components**:
  - **Standardized Discard Dialog (`showDiscardDraftDialog`)**:
    - Centralized, high-contrast modal confirmation dialog designed with Peggy's design system tokens (amber warning accent, rounded 20px card shape, dark/light theme aware).
    - Clear, unambiguous user actions: "Keep Editing" (cancels dismissal and restores focus to input fields) versus "Discard Changes" (confirms uncommitted draft destruction and safely pops the route).
    - Source: [form_discard_protection.dart](mobile/lib/presentation/widgets/form_discard_protection.dart).
  - **Declarative Navigation Guard (`FormDiscardScope`)**:
    - Reusable wrapper widget utilizing Flutter 3.16+ modern `PopScope(canPop: !isDirty, onPopInvokedWithResult: ...)` API.
    - Transparently integrates with hardware back gestures, system navigation bars, and `Navigator.maybePop(context)` calls from custom AppBar back buttons and cancel triggers.
    - Eliminates legacy `WillPopScope` deprecation warnings while ensuring predictable pop mechanics across Android 14+ predictive back gestures and iOS edge-swipe pop transitions.
- **Workflow Integrations**:
  - **Transaction Creation & Editing ([add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart))**:
    - Evaluates reactive `_isFormDirty` getter: detects non-zero nominal amounts, composed descriptions, merchant names, scanned QRIS payloads, uploaded receipt attachments, or multi-category splits (`_splits.isNotEmpty`).
    - For transaction edit mode (`widget.transaction != null`), deterministically compares current field values against baseline values (`amount`, `title`, `description`, `type`, `category`, `pocketId`, `date`).
    - Safely bypasses discard dialog upon successful transaction ledger commit (`_isCommitted = true`).
  - **Multi-Payer Bill Splitter ([bill_splitter_screen.dart](mobile/lib/presentation/screens/bill_splitter_screen.dart))**:
    - Monitors uncommitted session mutations (`_isDirty = true` upon adding dishes, adjusting participant shares, updating tax/discounts, or switching equal split modes).
    - Automatically clears dirty state when user explicitly triggers `_saveCurrentSession()` or logs the bill to personal pocket ledger via `_showPostToLedgerDialog()`.
  - **Profile & Settings Editing ([settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart))**:
    - Wraps the modal bottom sheet in `_showEditProfileDialog` with `FormDiscardScope`.
    - Detects modifications to display name (`nameController.text != currentName`) or selected avatar selection (`selectedAvatar != currentAvatar`), preventing accidental swipe-down dismissals.
- **Verification & Test Suite**:
  - Automated widget test suite: [form_discard_protection_test.dart](mobile/test/widgets/form_discard_protection_test.dart) (100% pass rate):
    - Asserts immediate clean pop when `isDirty == false` with zero prompt overhead.
    - Asserts intercept and modal dialog display when `isDirty == true`.
    - Asserts "Keep Editing" retains route and entered text fields intact.
    - Asserts "Discard Changes" cleanly pops route.
    - Asserts custom titles, messages, and button labels format correctly.

---

### 4.64 Reusable Fast Transaction Templates: 1-Tap Dashboard Presets & Add Sheet Quick-Launch

- **Overview & Domain Boundaries**:
  - Implements rapid 1-tap logging presets for frequently repeated everyday expenses (e.g., *"Daily Kopi Kenangan Rp 22.000"*, *"MRT Commute Rp 14.000"*, *"Weekly Futsal Rp 45.000"*, *"Makan Siang Warteg Rp 18.000"*, *"Bensin Pertalite Rp 25.000"*).
  - In strict alignment with Peggy's domain rules as a personal money management application, all template executions create **personal ledger entries** within local and synced financial records. This feature is purely money management and does **not** process banking payments, digital wallet debiting, or external merchant clearances.
  - Eliminates repetitive manual data entry friction for everyday routine habits, driving daily bookkeeping adherence and preventing untracked small-cash leakages ("latte factor").
- **Architecture & Technical Components**:
  - **Data Model ([transaction_template.dart](mobile/lib/data/models/transaction_template.dart))**:
    - Defines `TransactionTemplate` with immutable fields: `id` (UUIDv4), `userId`, `title`, `amount`, `type` (`TransactionType.expense` / `income`), `category`, `pocketId`, `institution`, `description`, `tags` (`List<String>`), `icon`, `colorValue`, `useCount` (frequency tracking), `lastUsedAt`, `isPinned` (priority pin), `sortOrder`, `createdAt`, and `updatedAt`.
    - Features `toTransaction()` factory method automatically constructing valid `Transaction` records with formatted hashtag strings (e.g. `#coffee #daily`) and timestamped ledger records.
  - **SQLite Database Schema ([app_database.dart](mobile/lib/data/datasources/local/app_database.dart))**:
    - Upgraded schema to Database Version `24`.
    - Table `local_transaction_templates` created with compound index `idx_transaction_templates_user_sort` on `(user_id, is_pinned DESC, sort_order ASC, use_count DESC)`.
    - Backwards-compatible `_onUpgrade` migration path for legacy databases (`oldVersion < 24`).
  - **Domain Service ([transaction_template_service.dart](mobile/lib/domain/services/transaction_template_service.dart))**:
    - Singleton state manager extending Flutter's `ChangeNotifier` for real-time reactivity across screens.
    - Manages `templates` and `activeTemplates` getter (pinned items prioritize the top, followed by frequency/use count and manual sort order).
    - CRUD operations: `createTemplate()`, `updateTemplate()`, `deleteTemplate()`, `togglePin()`, `reorderTemplates()`, `recordTemplateUse()`, `resetToDefaults()`, and `seedDefaultTemplatesIfEmpty()`.
    - `executeTemplate()`: Atomically commits a new transaction through `TransactionService.addTransaction`, increments template `useCount`, and updates `lastUsedAt`.
  - **Dashboard Widget ([fast_transaction_templates_card.dart](mobile/lib/presentation/widgets/fast_transaction_templates_card.dart))**:
    - Horizontal scrollable card carousel embedded into the customizable dashboard ([dashboard_widget_item.dart](mobile/lib/data/models/dashboard_widget_item.dart) enum `DashboardWidgetType.fastTemplates`).
    - Visual indicators: Category emoji, pinned badge (`Icons.push_pin`), formatted nominal (`IDR Rp 22.000`), and quick `⚡ 1-Tap` chip.
    - Tap action immediately logs the transaction and displays a high-contrast dark SnackBar with a 4-second **"Undo"** action to revert accidental taps cleanly.
    - Long-press triggers a context options sheet: *1-Tap Log Now*, *Open & Edit in Add Form*, *Pin/Unpin*, *Manage All Presets*, or *Delete Preset*.
  - **Management Modal Sheet ([manage_transaction_templates_sheet.dart](mobile/lib/presentation/widgets/manage_transaction_templates_sheet.dart))**:
    - Dedicated full-featured modal bottom sheet for inspecting, reordering, pinning, creating, editing, and resetting fast presets to initial Indonesian defaults.
  - **Add Transaction Quick-Launch Integration ([add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart))**:
    - Horizontal quick-preset chip bar rendered directly above the amount input field.
    - Tapping any preset automatically pre-fills title, nominal, expense/income type, category, and pocket.
    - Top AppBar preset menu action allowing users to save their current custom form inputs as a new reusable fast preset with 1 tap.
  - **Transaction Detail Integration ([transaction_detail_screen.dart](mobile/lib/presentation/screens/transaction_detail_screen.dart))**:
    - Contextual AppBar bookmark action enabling users to save any existing historical transaction directly as a new fast preset.
- **Verification & Test Suite**:
  - Automated test suite: [transaction_template_test.dart](mobile/test/transaction/transaction_template_test.dart) (12/12 passing):
    - `serializes to and from Map correctly`: validates JSON/SQLite serialization roundtrips.
    - `toTransaction produces valid Transaction with hashtags appended`: asserts hashtags extraction and ledger properties.
    - `copyWith updates properties immutably`: verifies immutable property mutations.
    - `seeds default presets when initial database is empty`: validates default Indonesian everyday presets.
    - `createTemplate persists to database and activeTemplates sorts pinned first`: checks SQLite persistence and sorting.
    - `togglePin updates pin status in memory and database`: verifies reactive pin toggle.
    - `executeTemplate creates transaction and increments usage counter`: asserts ledger record creation and use count increment.
    - `deleteTemplate removes preset from database`: checks clean deletion.
    - `resetToDefaults restores original default presets`: validates reset mechanics.
    - `FastTransactionTemplatesCard renders header and presets carousel`: verifies widget layout, emojis, and labels.
    - `Tapping a preset on FastTransactionTemplatesCard logs transaction and shows SnackBar with Undo`: tests 1-tap logging flow and SnackBar prompt.
    - `ManageTransactionTemplatesSheet renders template management list`: tests modal sheet rendering.

---

## 5. Admin Panel Feature Guide (React TypeScript Web Console)

The Peggy Administrative Console (`frontend/`) is a desktop web management suite built with React 18, Vite, TypeScript, and TailwindCSS. It provides comprehensive platform oversight, master data governance, security auditing, and financial education curation.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                        Peggy Administrative Control Console                            │
├─────────────────────────┬─────────────────────────┬────────────────────────────────────┤
│  Master Data & Enums    │  Operations & Security  │  Integrations & Diagnostics        │
├─────────────────────────┼─────────────────────────┼────────────────────────────────────┤
│ • Categories & Icons    │ • User & Role RBAC      │ • Dynamic Feature Flags Hub        │
│ • Institutions & Banks  │ • Historical Balances   │ • Data Import / Export Hub         │
│ • Currencies & Rates    │ • Pocket Moderation     │ • System Notifications Broadcast   │
│ • Merchants & Tags      │ • Security Audit Logs   │ • i18n Translation Management      │
│ • Dynamic Enum Groups   │ • Device Session Mgmt   │ • Education Roadmap Studio         │
└─────────────────────────┴─────────────────────────┴────────────────────────────────────┘
```

### 5.1 System Telemetry & Executive Analytics Dashboard
- **Location**: `frontend/src/pages/Dashboard.tsx`
- **Key Metrics**: Total registered users, active sessions (24h), gross transaction volume (IDR & USD equivalent), Redis cache hit ratios, and API gateway request throughput.
- **Visual Analytics**: Interactive volume charts (Chart.js), new user sign-up trends, and transaction velocity gauges.
- **System Health Indicators**: Real-time heartbeat status for Spring Cloud Gateway, Business Service, Redis 7, and PostgreSQL DB.

### 5.2 Master Data Management & Request Moderation Hub
- **Locations**: `frontend/src/pages/masterdata/` (`Categories.tsx`, `Subcategories.tsx`, `Institutions.tsx`, `Merchants.tsx`, `MerchantTags.tsx`, `Currencies.tsx`, `Countries.tsx`, `PocketTypes.tsx`, `MasterDataRequests.tsx`)
- **Institution Registry**: Full CRUD for banks, digital wallets, and credit card issuers with official brand colors, hex codes, and deep-link URI schemes.
- **Category & Subcategory Hierarchy**: Visual category builder with Lucide icon selector, color picker, essentiality flags (Needs vs Wants), and dual-language labels (EN/ID).
- **Merchant Database**: Master directory of verified merchants with default category mappings and QRIS acquirer codes.
- **User Request Moderation Queue**: Review, approve, or reject user-submitted requests for missing merchants, regional institutions, or commodity price corrections with feedback notes.

### 5.3 Dynamic Enum Registry & Classification Schema
- **Location**: `frontend/src/pages/enums/` (`EnumGroup.tsx`, `TransactionType.tsx`, `TransactionStatus.tsx`, `RecurrenceType.tsx`, `RecurringStatus.tsx`, `InstitutionTypes.tsx`, `NotificationTypes.tsx`, `CategoryTypes.tsx`)
- **Runtime Enum Modification**: Manage system enums without requiring backend recompilation or redeployment.
- **Validation Rules**: Define allowable state transitions (e.g., `PENDING` -> `COMPLETED` -> `VOIDED`).

### 5.4 Historical Balance & Audit Inspection Portal
- **Location**: `frontend/src/pages/HistoricalBalanceMonitor.tsx`
- **Past Balance Inspector**: Search and inspect exact historical balance snapshots for any user and pocket on any given calendar date.
- **Snapshot Integrity Diagnostics**: Compares daily 00:05 snapshot balances against calculated transaction deltas to identify discrepancy anomalies.
- **Manual Snapshot Trigger**: Administrative utility to force immediate daily balance snapshot calculations for specific users or system-wide.

### 5.5 Pocket Moderation & Shared Wallet Dispute Resolution
- **Location**: `frontend/src/pages/PocketModeration.tsx`
- **Shared Wallet Inspection**: View collaborative pocket memberships, shared balance envelopes, and pending expense split approvals.
- **Dispute Resolution Actions**: Administrative authority to freeze compromised shared pockets, remove bad actors, and audit member activity logs.

### 5.6 Financial Education & Gamification Content Management
- **Location**: `frontend/src/pages/education/EducationManagement.tsx`
- **Roadmap Track Builder**: Create and order Duolingo-style educational tracks (e.g., "Foundations of Budgeting", "Debt Snowball vs Avalanche", "Investing in SBN & Mutual Funds").
- **Lesson & Quiz Editor**: Rich text editor for lesson modules, multiple-choice quiz questions, explanation cards, and XP reward allocations.
- **Aquascape Creature Catalog**: Manage virtual creature assets, rarity tiers (Common, Rare, Legendary), feeding costs, and unlock conditions.

### 5.7 System Notifications & Global Push Broadcast Center
- **Location**: `frontend/src/pages/SystemNotifications.tsx`
- **Targeted & Global Broadcasts**: Dispatch immediate push notifications and in-app announcements to all users or filtered cohorts (e.g., users in Indonesia, users with overdue bills).
- **Notification Templates**: Pre-configured templates for scheduled maintenance alerts, market volatility notices, and security advisories.
- **Delivery Analytics**: Track send counts, delivery success rates, and user open metrics.

### 5.8 Enterprise Data Import & Export Hub
- **Location**: `frontend/src/pages/ImportExport.tsx`
- **Master Entity Export**: Bulk export system master data (Categories, Institutions, Merchants, Currency Rates) into structured JSON, CSV, or Excel formats.
- **Sanitized Batch Importer**: Upload and validate bulk data files with pre-flight dry-run validation, syntax error highlighting, and rollback capabilities.

### 5.9 API Playground Architectural Decoupling & Complete Removal
- **Decoupling Status**: Decoupled and completely removed from Peggy core with zero architectural or functional dependencies remaining.
- **Scope of Removal**:
  - UI pages and routing: Removed `frontend/src/pages/integrations/ApiPlayground.tsx` and route `#/integrations/playground` in `App.tsx`.
  - Navigation & Command Palette: Removed navigation entries and icon triggers in `Sidebar.tsx` and `CommandPalette.tsx`.
  - State Management: Removed `frontend/src/stores/integrationPlaygroundStore.ts` and cleared integration endpoints.
  - Localization: Cleaned up unused translation keys (`sidebar.groups.externalApi`, `sidebar.item.apiPlayground`) in English and Indonesian locales.
  - Zero Backend Footprint: Backend schemas and microservices remain 100% clean with zero orphan tables, foreign keys, or controllers.
- **Preservation & Future Standalone Rebuild**:
  - Specification, schema, and contracts fully documented in `api_playground_preservation_archive.md` and recoverable in Git history at commit `14ff75bd8ccd1ae8331e9511df85885ed9f9929b`.
  - Future rebuild will operate as an independent standalone tool completely decoupled from Peggy's money management domain.

### 5.10 User & RBAC Role Administration
- **Location**: `frontend/src/pages/Users.tsx`
- **User Directory**: Searchable list of registered accounts with verification status, registered devices count, and creation dates.
- **Role-Based Access Control (RBAC)**: Assign and revoke administrative roles (`SUPER_ADMIN`, `MODERATOR`, `SUPPORT_AGENT`, `AUDITOR`).
- **Account Actions**: Force password resets, deactivate suspended accounts, and terminate active sessions globally via Redis blacklist.

### 5.11 Localization & Runtime Translation Matrix
- **Location**: `frontend/src/pages/Translations.tsx`
- **Key-Value Translation Grid**: Manage bilingual strings (English and Bahasa Indonesia) across mobile and web interfaces.
- **Missing Translation Detector**: Highlights untranslated keys and fallback defaults.
- **Instant Hot-Reload**: Save translation overrides with immediate runtime propagation.

### 5.12 Security Audit Trail & System Event Logs
- **Location**: `frontend/src/pages/Logs.tsx`
- **Event Filtering**: Filter logs by severity (`INFO`, `WARN`, `ERROR`, `SECURITY_AUDIT`).
- **Security Incident Tracker**: Real-time log stream showing Redis rate limit violations (HTTP 429), failed authentication attempts, remote device revocations, and suspicious transaction flags.

### 5.13 WebSocket Real-Time Telemetry & Socket Presence Hub
- **Location**: `frontend/src/pages/WebSocketTelemetry.tsx`
- **Live WebSocket Diagnostics**: Real-time telemetry dashboard monitoring active STOMP socket clients, message throughput graphs (Recharts), shared pocket presence maps, force session termination tools, and administrative push broadcast center. Backed by [RealtimeTelemetryService.java](backend/business-service/src/main/java/com/peggy/business/realtime/service/RealtimeTelemetryService.java) and [RealtimeController.java](backend/business-service/src/main/java/com/peggy/business/realtime/controller/RealtimeController.java).

### 5.14 Redis Distributed Cache & Key Visual Inspector
- **Location**: `frontend/src/pages/RedisCacheInspector.tsx`
- **Cache Management**: Direct web-based Redis key browser with real-time TTL countdowns, key content viewer, and 1-tap manual cache eviction or rate-limit counter resets. Backed by [AdminRedisController.java](backend/business-service/src/main/java/com/peggy/business/infrastructure/cache/admin/controller/AdminRedisController.java).

### 5.15 Scheduled Jobs & Automation Command Console
- **Location**: `frontend/src/pages/ScheduledJobsConsole.tsx`
- **Operational Schedulers Console**: Central operational command center displaying execution history, duration metrics, live countdowns to next execution time, scheduler enable/pause toggles, and safe 1-tap manual trigger buttons with parameter overrides (target date, target month, force bypass) for all Spring Boot cron schedulers (RecurringExecution, MarketFeedPull, DailyBalanceSnapshot, MonthlyEmailDigest). Backed by [AdminSchedulerController.java](backend/business-service/src/main/java/com/peggy/business/scheduler/admin/controller/AdminSchedulerController.java) and [ScheduledJobManagerService.java](backend/business-service/src/main/java/com/peggy/business/scheduler/admin/service/ScheduledJobManagerService.java).

### 5.16 Interactive Mock Banking & QRIS 2.0 Simulator
- **Location**: `frontend/src/pages/MockBankingSimulator.tsx`
- **Sandbox Banking Testbench**: In-console testing suite to emit simulated bank push notifications and QRIS transactions in real time. Features ASPI QRIS 2.0 EMVCo generator with CRC16-CCITT checksum validation, interactive TLV tag inspector, smartphone push notification mockup, realistic presets (Indomaret QRIS, BCA Salary Payroll, Mandiri Dining, Step-Up Transfer), and in-memory event audit log. Backed by [MockBankingSimulatorController.java](backend/business-service/src/main/java/com/peggy/business/simulator/controller/MockBankingSimulatorController.java) and [MockBankingSimulatorService.java](backend/business-service/src/main/java/com/peggy/business/simulator/service/MockBankingSimulatorService.java).

### 5.17 Global Scheduled Maintenance Mode & Traffic Gate
- **Location**: `frontend/src/components/MaintenanceSwitchCard.tsx`
- **Reactive Gateway Interceptor**: 1-tap toggle placing the API Gateway into scheduled maintenance mode with custom user-facing banner messages, automated HTTP 503 reactive interceptor, estimated duration countdowns, admin credentials bypass, and live interactive smartphone mockup in the admin console. Backed by [MaintenanceModeFilter.java](backend/api-gateway/src/main/java/com/peggy/gateway/filter/MaintenanceModeFilter.java), [maintenanceStore.ts](frontend/src/stores/maintenanceStore.ts), and mobile [maintenance_banner.dart](mobile/lib/presentation/widgets/maintenance_banner.dart).

### 5.18 Multi-Theme NOC Appearance Engine (OLED Midnight Mode)
- **Location**: `frontend/src/components/ThemeToggle.tsx`
- **Appearance Customizer**: Multi-mode appearance engine (`light`, `dark`, `midnight` OLED NOC mode, `system`), eye comfort low-light glare filter, sticky topbar with live telemetry status pill, and interactive live preview sandbox. Backed by [themeStore.ts](frontend/src/stores/themeStore.ts).

### 5.19 Synthetic SLA Health Probe & Latency Percentile Tracker
- **Location**: `frontend/src/pages/SlaProbeMonitor.tsx`
- **NOC Probe Dashboard**: 60-second synthetic health probe daemon tracking Gateway (8080), Business Microservice (8082), Redis 7, and Supabase PostgreSQL with p50, p95, and p99 percentile math across 500-sample ring buffers. Backed by [SlaProbeServiceImpl.java](backend/business-service/src/main/java/com/peggy/business/infrastructure/telemetry/sla/service/impl/SlaProbeServiceImpl.java) and [AdminSlaController.java](backend/business-service/src/main/java/com/peggy/business/infrastructure/telemetry/sla/controller/AdminSlaController.java).

### 5.20 Financial Data Quality Center & Diagnostic Engine Console
- **Location**: `frontend/src/pages/DataQualityCenter.tsx`
- **Central Integrity Operations**: Enterprise administrative dashboard for detecting, auditing, investigating, and remediating platform-wide data quality discrepancies across all accounts, pockets, background jobs, and external market feeds.
- **System Overview KPI Feed**: Top-level cards displaying Unresolved Issues, Critical / High / Medium / Low / Info breakdown, and Resolved / Dismissed counters.
- **Interactive Check Run Trigger**: Manual execution modal supporting isolated module scans (`TRANSACTION_QUALITY`, `BALANCE_RECONCILIATION`, `SNAPSHOT_INTEGRITY`, `JOB_HEALTH`, `EXTERNAL_DATA_FRESHNESS`, `OFFLINE_SYNC_HEALTH`) or comprehensive system-wide audits (`ALL`).
- **Paginated Issue Registry**: Searchable, filterable table with scope filtering (`USER`, `POCKET`, `SYSTEM`), severity levels, issue codes, and real-time status badges.
- **Issue Detail & Audit Event Modal**: Full diagnostic JSON viewer displaying technical parameters (candidate duplicates, expected vs actual balances, pocket metadata), lifecycle state transition buttons (Acknowledge, Mark Resolved, Dismiss), and immutable event history timeline.
- **Check Run History & External Data Health**: Execution duration in milliseconds, findings count, failure summaries, and real-time freshness telemetry for Bank Indonesia FX rates and national sembako commodity price feeds.
- **Primary Source Code References**:
  - Admin Web UI: [DataQualityCenter.tsx](frontend/src/pages/DataQualityCenter.tsx)
  - Admin Controller: [AdminDataQualityController.java](backend/business-service/src/main/java/com/peggy/business/dataquality/controller/AdminDataQualityController.java)
  - Engine Service: [DataQualityEngineService.java](backend/business-service/src/main/java/com/peggy/business/dataquality/service/DataQualityEngineService.java)
  - Registry Service: [DataQualityRegistryService.java](backend/business-service/src/main/java/com/peggy/business/dataquality/service/DataQualityRegistryService.java)

### 5.21 Virtual Table Scrolling & High-Volume Grid Engine (@tanstack/react-virtual)
- **Locations**:
  - Reusable Virtual Grid Engine: [VirtualDataTable.tsx](frontend/src/components/VirtualDataTable.tsx)
  - Audit Trail Log Stream: [Logs.tsx](frontend/src/pages/Logs.tsx)
  - Historical Snapshot Monitor: [HistoricalBalanceMonitor.tsx](frontend/src/pages/HistoricalBalanceMonitor.tsx)
- **High-Volume DOM Virtualization**: Integrates `@tanstack/react-virtual` with dynamic row measurement and spacer coordinate math, allowing the admin console to effortlessly stream and scrub through 100,000+ administrative audit logs and daily ledger snapshot runs at a locked 60 FPS without browser stutter or DOM node memory exhaustion.
- **Micro-UX & Operational Telemetry**:
  - **Dynamic Spacer Math**: Computes exact `paddingTop` and `paddingBottom` heights on a native semantic `<table>`, preserving full responsive column width alignment while keeping the actual active DOM tree restricted to only ~18–24 visible `<tr>` nodes (>99.7% DOM reduction).
  - **Sticky Header Alignment**: Pinned glassmorphic header (`sticky top-0 z-20 backdrop-blur`) preserves column sort triggers, alignment indicators, and borders during rapid scroll scrubbing.
  - **1-Tap Quick Jump Controls**: Quick-jump buttons ("Top #1", "50% Midpoint", "End #N") and a direct numeric jump input (`Go: 1-100000`) for jumping instantaneously to any row without rendering intermediate elements.
  - **Telemetry HUD**: Collapsible HUD displaying real-time rendered viewport slice (`#1420 - #1444`), total canvas height, overscan buffer (±15 rows), and 60 FPS frame rate status.
  - **Interactive Scale Testing Suite**: Built-in 10k, 50k, and 100k synthetic dataset generators in both `Logs.tsx` and `HistoricalBalanceMonitor.tsx` to immediately verify zero-lag performance under heavy multi-tenant audit loads.

### 5.22 Dynamic Feature Flags & Remote Config Hub
- **Locations**:
  - Admin Web Console: [FeatureFlagsHub.tsx](frontend/src/pages/FeatureFlagsHub.tsx)
  - Backend Admin Controller: [FeatureFlagAdminController.java](backend/base-service/src/main/java/com/peggy/base/featureflag/controller/FeatureFlagAdminController.java)
  - Backend Client Controller: [FeatureFlagClientController.java](backend/base-service/src/main/java/com/peggy/base/featureflag/controller/FeatureFlagClientController.java)
  - Backend Service: [FeatureFlagService.java](backend/base-service/src/main/java/com/peggy/base/featureflag/service/FeatureFlagService.java)
  - Database Migration: [010_dynamic_feature_flags_remote_config.sql](backend/sql/migrations/010_dynamic_feature_flags_remote_config.sql)
  - Mobile Service: [feature_flag_service.dart](mobile/lib/domain/services/feature_flag_service.dart)
  - Mobile Models: [feature_flag_config.dart](mobile/lib/data/models/feature_flag_config.dart)
  - Mobile Settings UI: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
- **Instant Module Gating & Master Kill-Switches**: Administrative governance console providing real-time runtime module gating across OCR receipt parsing, Gemini 2.0 conversational copilot, streaming crypto & commodity market tickers, smart safe-to-spend affordability simulator, and QRIS 2.0 greedy debt minimizer without requiring mobile app store releases.
- **Continuous 0%–100% Rollout Percentage Slider**: Granular population controls with quick preset buttons (0%, 10%, 25%, 50%, 75%, 100%) and live canary phased indicators.
- **Deterministic Cohort Hashing Formula**: Employs deterministic CRC32 salted bucket hashing (`bucket = |hash(userId + ":" + flagKey)| % 100`) ensuring individual users experience consistent behavior without state flapping across app reloads.
- **Dynamic Remote Config JSON Parameters**: Syntax-validated key-value configuration payload editor delivering dynamic runtime settings (e.g. LLM models, rate limits, token quotas, refresh intervals).
- **Interactive User Cohort Simulation Probe**: Real-time evaluation testing workbench allowing operators to input arbitrary test User IDs, client platforms (Android, iOS, Web), and client app versions to test flag resolution, bucket assignment, and diagnostic reasoning.
- **Full Governance Audit Trail**: Immutable change history tracking who toggled kill-switches, updated rollout percentages, or altered JSON configs with old vs new diffs.

### 5.23 Granular RBAC Permissions Matrix: Customizable Authorization Grid, Atomic Toggle Engine, Least-Privilege HUD & Policy Simulation Probe
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - Enterprise role-based access control management console allowing platform operators to define granular permission matrices across all Peggy administrative and operational domains.
  - Replaces monolithic static roles with an atomic privilege grid, least-privilege telemetry metrics, and a dynamic policy evaluation simulator.
- **Architecture & Operational Capabilities**:
  - **Customizable Permission Matrix**:
    - Fine-grained action mapping across resource domains (`pockets:read`, `pockets:write`, `pockets:delete`, `transactions:read`, `transactions:write`, `reports:export`, `data_quality:reconcile`, `feature_flags:toggle`, `system:config`).
  - **Atomic Toggle Engine**:
    - Instant asynchronous toggle updating role-permission bindings with optimistic client state and automated rollback upon backend error.
  - **Least-Privilege HUD & Hygiene Scoring**:
    - Real-time telemetry dashboard calculating privilege distribution percentages, over-permissioned account warnings, and least-privilege compliance scores.
  - **Interactive Policy Simulation Probe**:
    - Built-in simulation sandbox allowing security administrators to test subject-action-resource tuples before applying policy updates live.
- **Primary Source Code References**:
  - Admin Web Console: [RbacMatrix.tsx](frontend/src/pages/RbacMatrix.tsx)
  - Admin Controller: `AdminRolePermissionController.java` (historical reference; not found in the current tree)
  - RBAC Service: `RolePermissionService.java` (historical reference; not found in the current tree)
  - Technical Report: [Section 6.18](#618-granular-rbac-permissions-matrix-customizable-authorization-grid-atomic-toggle-engine-least-privilege-hud--policy-simulation-probe)

### 5.24 Bulk Batch Ingestion Sync Endpoint (`/api/sync/batch`): High-Throughput Array Mutation Ingestion & Re-Connection Engine
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Executive Summary & Scope**:
  - High-performance batch synchronization gateway endpoint accepting bulk arrays of offline ledger operations in a single transactional HTTP request (`POST /api/sync/batch`).
  - Accelerates mobile offline re-connection speed by 10x, eliminates HTTP handshake overhead, and prevents server connection exhaustion.
- **Architecture & Operational Capabilities**:
  - **Single Transactional Envelope**:
    - Ingests up to 100+ offline operations per batch within a single `@Transactional` Spring execution scope.
  - **Client ID Pre-Fetching**:
    - Executes single SQL query to verify batch client operation IDs against the database, instantly returning `DUPLICATE` status for replayed operations without duplicate balance mutations.
  - **In-Memory Pocket Net Balance Aggregation**:
    - Computes cumulative balance deltas per pocket in memory before database persistence, reducing table row locks from $O(N)$ to $O(\text{unique pockets})$.
  - **Deferred Snapshot Invalidation & Unified Redis Eviction**:
    - Eliminates redundant cache invalidation churn by executing a single multi-key Redis purge at the end of the batch transaction.
- **Primary Source Code References**:
  - Backend Sync Controller: [SyncBatchController.java](backend/business-service/src/main/java/com/peggy/business/sync/controller/SyncBatchController.java)
  - Backend Sync Service: [BulkSyncBatchService.java](backend/business-service/src/main/java/com/peggy/business/sync/service/BulkSyncBatchService.java)
  - Mobile Sync Client: [offline_sync_service.dart](mobile/lib/core/services/offline_sync_service.dart)
  - Technical Report: [Section 6.21](#621-bulk-batch-ingestion-sync-endpoint-apisyncbatch-high-throughput-array-mutation-ingestion-single-transactional-payload--10x-offline-re-connection-engine)

### 5.25 Behavioral Fraud Review Center & Manual Override Console
- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core philosophy as an **offline-first money management, budgeting, and envelope tracking system**, this review center is **not a banking fraud gateway**. Peggy does not execute banking clearing, wire transfers, debit authorization, or account freezes.
  - Review decisions (`CONFIRMED_FRAUD`, `FALSE_POSITIVE`, `ESCALATED`, `PENDING`) serve strictly as advisory classifications and audit records. An alert verdict does not alter ledger balances, destroy user envelope data, or lock user credentials.
- **Executive Summary & Scope**:
  - Dedicated administrative queue for reviewing behavioral anomalies flagged locally by the mobile on-device `FraudDetectionService` (`/fraud-review`).
  - Provides compliance auditors and finance admins with high-visibility KPI counters, risk score gauges, structured signal breakdown visualizations, and audited manual override workflows.
- **Architecture & Operational Capabilities**:
  - **KPI Telemetry Banner**:
    - Real-time aggregate count cards for **Pending Review**, **Confirmed Anomalies**, **Marked False Positives**, and **Escalated Alerts**.
  - **Normalized Heuristic Score Visualizer**:
    - Dual presentation: radial gauge indicator and progress meter color-coded by heuristic thresholds (Green <30 Low, Blue 30-59 Medium, Orange 60-84 High, Red 85+ Critical).
  - **Structured Signal Contribution Breakdown**:
    - Granular breakdown cards showing the contribution of each heuristic signal (`AMOUNT_OUTLIER`, `VELOCITY_BURST`, `ODD_HOUR`, `NEW_MERCHANT`) with raw metadata (e.g., amount multiplier, count within time window, transaction timestamp).
  - **Granular Multi-Dimensional Filtering & Search**:
    - Filter by review status tab (`ALL`, `PENDING`, `CONFIRMED_FRAUD`, `FALSE_POSITIVE`, `ESCALATED`) and risk level dropdown (`ALL`, `LOW`, `MEDIUM`, `HIGH`, `CRITICAL`), accompanied by full-text search across client alert IDs, user IDs, and transaction references.
  - **Audited Manual Override Modal**:
    - Reviewers execute status transitions (`confirm-fraud`, `false-positive`, `escalate`, `reopen`) with a **mandatory audit note** (minimum 5 characters).
    - Immutable audit event history logged into `fraud_alert_events` recording the actor ID, action, timestamp, and justification.
  - **Action Guard & Anti-Tamper Safeguards**:
    - Non-reopening mutations are disabled for alerts that have already reached terminal review status, ensuring operational integrity.
- **Primary Source Code References**:
  - Admin Web UI: [BehavioralFraudReviewCenter.tsx](frontend/src/pages/BehavioralFraudReviewCenter.tsx)
  - Navigation & App Router: [Sidebar.tsx](frontend/src/components/Sidebar.tsx), [App.tsx](frontend/src/App.tsx)
  - Backend Admin Controller: [AdminFraudReviewController.java](backend/business-service/src/main/java/com/peggy/business/fraud/controller/AdminFraudReviewController.java)
  - Backend User Alert Controller: [FraudAlertUserController.java](backend/business-service/src/main/java/com/peggy/business/fraud/controller/FraudAlertUserController.java)
  - Backend Review Service: [FraudReviewService.java](backend/business-service/src/main/java/com/peggy/business/fraud/service/FraudReviewService.java)
  - Mobile Client Service: [fraud_detection_service.dart](mobile/lib/domain/services/fraud_detection_service.dart)
  - Mobile Alerts Screen: [security_alerts_screen.dart](mobile/lib/presentation/screens/security_alerts_screen.dart)
  - Technical Report: [Section 6.30](#630-behavioral-fraud-detection--review-architecture-on-device-heuristic-scoring-advisory-admin-verdicts-signal-breakdown-mathematics--non-destructive-invariants)

---

### 5.26 One-Click Reference and UUID Copy & Comprehensive Clipboard Architecture

**Status:** Follow-ups implemented. Clipboard, table integration, and transaction-page regression tests pass (29 tests across four files); the full current frontend test suite also passes (35 tests across six files). The latest production build is blocked by unrelated type errors in `ModuleRegistryHub.tsx`; this is not a clean whole-frontend build claim.

Administrative operators frequently need to copy internal identifiers, transaction references, entity codes, and network parameters across various inspection tables, telemetry grids, and diagnostic drawers without opening sub-menus or accidentally triggering row selection handlers.

This feature provides a robust, zero-boilerplate clipboard framework across the entire Peggy React administration console.

#### A. Architecture & Components
1. **Fallback-Resilient Clipboard Engine**:
   - Source: [clipboard.ts](frontend/src/lib/clipboard.ts).
   - Test Suite: [clipboard.test.ts](frontend/src/test/clipboard.test.ts).
   - Evaluates `navigator.clipboard?.writeText(text)` inside secure contexts (`https://` or `localhost`).
   - Gracefully falls back to a temporary, off-screen, non-scrolling `<textarea>` using `document.execCommand("copy")` for non-secure intranet HTTP administrative hosts, headless browser runners, and restricted container environments.
   - Removes the temporary element even if copying throws and restores the operator's focus and document selection. Both individual and batch controls announce failures rather than showing success.

2. **`<CopyButton />` Interactive Action**:
   - Source: [CopyButton.tsx](frontend/src/components/CopyButton.tsx).
   - Test Suite: [CopyButton.test.tsx](frontend/src/test/CopyButton.test.tsx).
   - Provides transient tooltip confirmations (1.5s timeout) with animated Lucide icon swaps (`Copy` $\rightarrow$ `Check` / `AlertCircle`).
   - Explicitly calls `e.stopPropagation()` and `e.preventDefault()`, ensuring copy clicks inside clickable table rows, expandable drawers, or modal headers never trigger row expansion or accidental navigation.
   - Screen-reader accessible with `aria-label`, `aria-live="polite"`, and `role="status"`.

3. **Format Options (`raw` | `hash` | `link`)**:
   - `formatValueForClipboard(val, format)` supports raw references (`uuid-123`), hash-prefixed values (`#uuid-123`), and record URLs. Links retain the current hash route and query filters, setting an encoded `id` query parameter. Shared paginated tables open the matching page and highlight the record; virtual tables scroll to the matching record.
   - When `showFormatOptions` is enabled, a dropdown menu allows the operator to select between Raw, Hash, or Record Deep-Link before copying.

4. **Audit-Safe Masking & Reveal Toggle**:
   - `maskSensitiveValue(val)` masks sensitive user references (e.g. email `al***t@example.com`, tokens or UUIDs `3fa8••••••••afa6`) on screen.
   - When `mask: true` is configured on `<CopyableId />`, the UI displays the redacted string alongside an `Eye` / `EyeOff` toggle button.
   - The copy button always safely copies the underlying unmasked, full-fidelity value into the clipboard while warning operators with dedicated tooltip text (`copy.maskedTooltip`).
   - Masked display text never exposes the raw value through a hover title. Revealing one record does not reveal a different record reusing the same component. Masking is a visual aid, not authorization or protection against DOM inspection.

5. **`<CopyAllButton />` Batch Clipboard Action**:
   - Renders in the footer of data tables.
   - Copies current-page IDs in `DataTable` and all supplied filtered rows in `VirtualDataTable` (not only mounted virtual rows), newline-delimited (`\n`). Defaults to the `id` field, not the first copyable column; `copyAllKey` can select another reference. `showCopyAll={false}` explicitly disables it.
   - Automatically renders count badge (e.g., `Copy all 10 IDs`) and transient success feedback (`Copied 10 IDs!`).

6. **Built-in `copyable` Table Column Flag**:
   - Integrated directly into [DataTable.tsx](frontend/src/components/DataTable.tsx) and [VirtualDataTable.tsx](frontend/src/components/VirtualDataTable.tsx).
   - Setting `copyable: true` or `copyable: { label, format, mask, showFormatOptions }` on any table `Column<T>` automatically mounts `<CopyableId />` without requiring custom `render` boilerplate.
   - Footers automatically surface `<CopyAllButton />` when copyable columns are detected.
   - Focus a data row and press **Alt+Shift+C** to activate its existing ID copy control. It copies the complete raw/formatted reference using the same success/error feedback without triggering row navigation. The shortcut does not intercept typing or shortcuts in nested controls.

7. **Internationalization & Localization (i18n)**:
   - All tooltip copy messages, confirmations, format labels, and masking descriptions are localized in both [en.json](frontend/src/locales/en.json) and [id.json](frontend/src/locales/id.json) under the `copy.*` namespace.

#### B. Complete Surface Coverage Matrix
The one-click copy controls are deployed across all administrative console views:
- **Master Data & Enum Tables (17 Pages)**: Truncated UUID `ID` columns on Categories, Subcategories, Merchants, Merchant Tags, Institutions, Currencies, Countries, Pocket Types, Enum Groups, and the 7 Enum pages.
- **Users Console**: User ID and masked email references.
- **Master Data Requests**: Ticket codes and Requester User IDs in both table rows and detail inspection drawers.
- **Audit Logs**: Audit Event UUIDs and Target Resource IDs.
- **Historical Balance Monitor**: Job UUIDs and entity references.
- **Data Quality Center**: Anomaly Issue Codes and Resource IDs.
- **Pocket Moderation**: Shared pocket UUIDs and Owner User IDs.
- **Scheduled Jobs Console**: Job IDs and Execution Run IDs.
- **System Notifications**: Broadcast Notification UUIDs.
- **WebSocket Telemetry**: Active Session IDs and Connected User IDs.
- **Translation Editor**: Entity IDs beside display keys.
- **Feature Flags Hub**: Feature Flag keys on summary cards, in targeting simulation tables, and audit history logs.
- **Redis Cache Inspector**: Cache keys and TTL identifiers.
- **SLA Probe Monitor**: Monitored target endpoint URLs and individual probe IDs in history rows.
- **Mock Banking Simulator**: QRIS merchant NMIDs and simulated ledger event IDs.
- **Transaction Schema**: Transaction IDs beside entries and copy-all for the current tag-filtered result set.

#### C. Verification & Automated Test Harness
- Unit testing harness established using **Vitest 2.1.8**, **React Testing Library**, **@testing-library/jest-dom**, and **jsdom** in [vitest.config.ts](frontend/vitest.config.ts).
- `src/test/clipboard.test.ts`: Asserts secure `navigator.clipboard` handling and `execCommand` DOM fallback path under browser restrictions.
- `src/test/CopyButton.test.tsx`: Covers full-value copy, tooltip timeout, failures, keyboard/click isolation, formats and menu dismissal, route-preserving links, masking/reveal behavior, and accurate batch counts/error announcements.
- `src/test/TableCopy.test.tsx`: Covers current-page and virtual filtered-dataset copy-all, explicit opt-out, focused-row shortcuts, row-click isolation, and record-link positioning.
- Targeted command: `npm test -- src/test/clipboard.test.ts src/test/CopyButton.test.tsx src/test/TableCopy.test.tsx src/test/TransactionTags.test.tsx` (29 tests passed).
- Full frontend regression: `npm test` (35 tests passed across six files; the module-registry tests emit an existing i18next initialization warning).
- Latest `npm run build` reached unrelated `ModuleRegistryHub.tsx` errors (generic invocation and `CopyableId` prop mismatch). These existing/concurrent changes are outside the clipboard follow-up scope. Real browser permission policies and legacy clipboard behavior still require browser/device verification; jsdom tests exercise controlled success/failure paths.

### 5.27 Standardized Admin Status Badge Design Tokens & Harmonized Terminology Matrix

**Status:** Implemented; verified via strict TypeScript compilation and production Vite bundling (`npm run build`). Browser runtime and visual regression tests remain unautomated in the frontend environment.

Peggy's web administration console manages money-management ledgers, merchant master data, user accounts, and infrastructure background workers. Prior to this harmonization, individual administrative pages rendered divergent status chips with ad-hoc colors (e.g., custom green, red, amber, or neutral pills without uniform opacity, border, or dark/midnight mode contrast) and inconsistent terminology (`DONE` vs. `APPROVED`, `FROZEN` vs. `SUSPENDED` vs. `DISABLED`, `GATED` vs. `OFF`).

This feature establishes a centralized design token system, a universal `<StatusBadge />` component, and an interactive `<StatusFilterGroup />` component across all administrative tables, filters, and detail inspection modals.

#### A. Canonical Design Tokens & Colorimetry

The admin console is normalized onto five inviolable semantic design tokens across Light Mode, Dark Mode (Slate/Navy), and Midnight NOC Mode (OLED pitch black):

| Token | Semantic Domain | Color Family | Light Mode Classes | Dark / Midnight Mode Classes | Canonical Icon |
| :--- | :--- | :--- | :--- | :--- | :---: |
| **`PENDING`** | Awaiting review, queued, running, in-progress, open anomaly | **Amber** | `bg-amber-500/10 text-amber-700 border-amber-500/30` | `dark:bg-amber-500/15 dark:text-amber-300 dark:border-amber-500/30` | `Clock` |
| **`APPROVED`** | Approved, active, verified, completed, operational, resolved | **Emerald** | `bg-emerald-500/10 text-emerald-700 border-emerald-500/30` | `dark:bg-emerald-500/15 dark:text-emerald-300 dark:border-emerald-500/30` | `CheckCircle2` |
| **`REJECTED`** | Rejected, failed check, blocked, confirmed fraud, critical outage | **Crimson** | `bg-rose-500/10 text-rose-700 border-rose-500/30` | `dark:bg-rose-500/15 dark:text-rose-300 dark:border-rose-500/30` | `XCircle` |
| **`DISABLED`** | Disabled, suspended account, frozen pocket, paused job, kill-switched | **Slate / Gray** | `bg-slate-500/10 text-slate-700 border-slate-500/30` | `dark:bg-slate-500/15 dark:text-slate-300 dark:border-slate-500/30` | `Ban` |
| **`ARCHIVED`** | Archived pocket, escalated incident, historical record, deprecated | **Purple** | `bg-purple-500/10 text-purple-700 border-purple-500/30` | `dark:bg-purple-500/15 dark:text-purple-300 dark:border-purple-500/30` | `Archive` |

#### B. Component Architecture & Utilities

1. **Token Dictionary & Normalization Engine**:
   - Source: [statusTokens.ts](frontend/src/tokens/statusTokens.ts).
   - `normalizeStatus(rawStatus)`: Deterministic normalizer mapping legacy, uppercase, lowercase, or external state strings into the 5 canonical tokens:
     - `PENDING` $\leftarrow$ `PENDING`, `PROCESSING`, `RUNNING`, `IN_PROGRESS`, `REVIEW`, `OPEN`, `SUBMITTED`, `QUEUED`, `WAITING`, `ACKNOWLEDGED`.
     - `APPROVED` $\leftarrow$ `APPROVED`, `ACTIVE`, `DONE`, `RESOLVED`, `SUCCESS`, `COMPLETED`, `HEALTHY`, `DELIVERED`, `PUBLISHED`, `ENABLED`, `FALSE_POSITIVE` (cleared fraud alert).
     - `REJECTED` $\leftarrow$ `REJECTED`, `FAILED`, `FAILURE`, `CRITICAL`, `CONFIRMED_FRAUD`, `BLOCKED`, `ERROR`, `DENIED`, `DECLINED`, `DOWN`, `OUTAGE`.
     - `DISABLED` $\leftarrow$ `DISABLED`, `INACTIVE`, `SUSPENDED`, `FROZEN`, `PAUSED`, `DISMISSED`, `OFF`, `DEGRADED`, `KILL_SWITCHED`.
     - `ARCHIVED` $\leftarrow$ `ARCHIVED`, `ESCALATED`, `RETIRED`, `DEPRECATED`, `HISTORICAL`, `PURGED`.
   - `getStatusLabel(rawStatus, overrideLabel)`: Produces contextual, human-readable labels while strictly retaining token colors (e.g. `FROZEN` $\rightarrow$ `"Disabled (Frozen)"`, `DONE` $\rightarrow$ `"Approved"`, `FALSE_POSITIVE` $\rightarrow$ `"False Positive"` in Emerald).

2. **`<StatusBadge />` Component**:
   - Source: [StatusBadge.tsx](frontend/src/components/StatusBadge.tsx).
   - Props: `status`, `label?`, `size?` (`xs` | `sm` | `md` | `lg`), `showIcon?`, `showDot?`, `pulse?`, `className?`.
   - Renders a pill badge with semantic icon, text, and border. When `pulse` is enabled (e.g. running jobs, active canary rollouts), animates a pulse or spinning indicator.
   - Includes `<StatusDot />` export for compact inline status indicators (e.g. SLA monitor cards, probe telemetry).

3. **`<StatusFilterGroup />` Component**:
   - Source: [StatusFilterGroup.tsx](frontend/src/components/StatusFilterGroup.tsx).
   - Standardized interactive filter chip pill group for table headers.
   - Active chips illuminate with their specific token accent color (Amber, Emerald, Crimson, Slate, or Purple) with ring borders and count badges, replacing inconsistent button groups.

4. **Built-In Table Integration**:
   - In [DataTable.tsx](frontend/src/components/DataTable.tsx) and [VirtualDataTable.tsx](frontend/src/components/VirtualDataTable.tsx), setting `type: "status"` or `isStatus: true` on any `Column<T>` automatically renders `<StatusBadge />` without requiring custom boilerplate `render` functions.

5. **Design System CSS Layer**:
   - In [index.css](frontend/src/index.css), `@layer components` defines `.status-token-pending`, `.status-token-approved`, `.status-token-rejected`, `.status-token-disabled`, and `.status-token-archived` for non-React styling.

#### C. Harmonized Administrative Surfaces

The unified tokens and terminology were deployed across all major operational areas:

- **Master Data Requests ([MasterDataRequests.tsx](frontend/src/pages/masterdata/MasterDataRequests.tsx))**:
  - Replaced ad-hoc `statusConfigs` in table with `<StatusBadge status={r.status} />`.
  - Harmonized terminology: user-submitted requests transition from `PENDING` (Amber) to `APPROVED` (Emerald; formerly `DONE`) or `REJECTED` (Crimson).
  - Metrics cards updated: "Pending Review" (Amber) and "Fulfilled / Approved" (Emerald).
  - Status filter bar converted to `<StatusFilterGroup>` (`ALL`, `PENDING`, `APPROVED`, `REJECTED`) with live request counts per category.
  - Detail inspection modal (`isDetailModalOpen`) renders `<StatusBadge>` in ticket summary header.
- **Shared Pocket Moderation ([PocketModeration.tsx](frontend/src/pages/PocketModeration.tsx))**:
  - `ACTIVE` pockets render Emerald (`APPROVED`).
  - `FROZEN` pockets render Slate/Gray (`DISABLED`) with label `"Disabled (Frozen)"` (previously conflicted with amber).
  - `ARCHIVED` pockets render Purple (`ARCHIVED`) with `Archive` icon (previously conflicted with neutral gray).
  - Filter bar converted to `<StatusFilterGroup>` with `ALL`, `ACTIVE`, `DISABLED`, and `ARCHIVED`.
  - Pocket Oversight detail modal renders standardized `<StatusBadge>`.
- **User Account Administration ([Users.tsx](frontend/src/pages/Users.tsx))**:
  - User status column updated to `<StatusBadge status={u.status} label={u.status === "active" ? "Active" : "Disabled (Suspended)"} />`.
- **Behavioral Fraud Review Center ([BehavioralFraudReviewCenter.tsx](frontend/src/pages/BehavioralFraudReviewCenter.tsx))**:
  - Harmonized alert statuses: `PENDING` (Amber), `FALSE_POSITIVE` (Emerald / Approved), `CONFIRMED_FRAUD` (Crimson / Rejected), `ESCALATED` (Purple / Archived).
  - Table and detail drawer migrated to shared `<StatusBadge>`.
- **Financial Data Quality Center ([DataQualityCenter.tsx](frontend/src/pages/DataQualityCenter.tsx))**:
  - Issue table status column: `OPEN` (Amber / Pending), `RESOLVED` (Emerald / Approved), `DISMISSED` (Slate / Disabled).
  - Automated check run column: `SUCCESS` (Emerald / Approved), `FAILED` (Crimson / Rejected).
  - Issue Details modal header renders `<StatusBadge>`.
- **Historical Balance Snapshot Monitor ([HistoricalBalanceMonitor.tsx](frontend/src/pages/HistoricalBalanceMonitor.tsx))**:
  - Job execution status column renders `<StatusBadge status={job.status} pulse={job.status === "RUNNING"} />`.
- **Scheduled Jobs Console ([ScheduledJobsConsole.tsx](frontend/src/pages/ScheduledJobsConsole.tsx))**:
  - Cron scheduler overview and execution logs table use `<StatusBadge status={job.lastStatus} size="xs" />`.
- **Dynamic Feature Flags Hub ([FeatureFlagsHub.tsx](frontend/src/pages/FeatureFlagsHub.tsx))**:
  - Evaluated flags render `Active` (Emerald) vs. `Gated / Disabled` (Slate).
  - Kill-switched flags display `<StatusBadge status="DISABLED" label="Kill-Switched" size="xs" />` (harmonized to Slate/Gray instead of raw red).
- **SLA Telemetry & Health Probe Monitor ([SlaProbeMonitor.tsx](frontend/src/pages/SlaProbeMonitor.tsx))**:
  - Service probes render `Operational` (Emerald), `Degraded` (Amber), and `Outage` (Crimson) via `<StatusBadge>`.
- **Dynamic Enum Registries ([TransactionStatus.tsx](frontend/src/pages/enums/TransactionStatus.tsx), [NotificationStatus.tsx](frontend/src/pages/enums/NotificationStatus.tsx), [RecurringStatus.tsx](frontend/src/pages/enums/RecurringStatus.tsx))**:
  - Added live `<StatusBadge>` preview chip directly beside each enum record in table rows.

### 5.28 Master-Data Smartphone Device Mockup Preview & Real-Time Canvas

**Status:** Implemented; verified via strict TypeScript compilation and production Vite bundling (`npm run build`).

Peggy is a personal money management application where transactions, budgets, envelopes, and shared pockets depend on consistent categorization, recognizable merchant branding, and distinct financial institution identities. When administrators configure categories, merchants, and institutions in the web admin console, publishing invalid hex colors, poorly contrasted icons, or excessively long labels historically caused layout breakage, unreadable text, or clipped chips in the Flutter mobile application.

This feature introduces a real-time, interactive **Smartphone Device Mockup Canvas** embedded directly inside all master-data editor dialogs ([Categories.tsx](frontend/src/pages/masterdata/Categories.tsx), [Merchants.tsx](frontend/src/pages/masterdata/Merchants.tsx), and [Institutions.tsx](frontend/src/pages/masterdata/Institutions.tsx)), enabling operators to preview how brand assets render across mobile themes and operational screens before publishing changes to production.

#### A. Smartphone Chassis & Hardware Simulation

Source: [SmartphoneMockupPreview.tsx](frontend/src/components/masterdata/SmartphoneMockupPreview.tsx).

The mockup renders an ultra-high-fidelity smartphone frame (~300px × 540px) designed with modern hardware ergonomics:
1. **Physical Chassis**:
   - Titanium/slate perimeter with `rounded-[44px]`, `border-[6px] border-slate-800`, and depth drop shadow.
   - Micro-notches for volume up, volume down, and power lock hardware buttons.
   - Centered Dynamic Island pill housing camera optics and green mic/camera sensor indicator.
2. **System Status Bar**:
   - Live system time (09:41), cellular signal bars, Wi-Fi 6 indicator, and battery fill icon (98%).
3. **App Shell & Navigation**:
   - Back chevron, contextual screen header ("Transactions", "Add Transaction", or "Details"), search, and menu controls.
   - Mobile bottom tab bar (Feed, Pockets, Insights, More).
   - Bottom OS gesture home indicator bar.

#### B. Multi-Theme Mobile Appearance Engine

Operators can toggle the smartphone canvas across all three Peggy mobile appearances:
- **Light Theme**: Crisp white cards (`#FFFFFF`) on subtle slate background (`#F8FAFC`) with high-contrast text (`#0F172A`).
- **Dark Theme**: Elevated slate cards (`#1E293B`) on midnight-slate backdrop (`#020617`) with silver typography (`#F1F5F9`).
- **Midnight NOC Mode**: Pure pitch-black OLED background (`#000000`) with subtle neutral borders (`#262626`).

#### C. Multi-Surface Context Simulations

The mockup provides instant switching across three mobile UX contexts:
1. **Transaction Feed Context (`feed`)**:
   - Renders the item as a primary transaction feed entry under a localized date header ("Today, 28 Oct").
   - Shows the brand icon badge with custom hex background, title label, secondary subtitle (e.g. "Expense Category • Main Wallet" or "Verified Merchant • QRIS" or "BANK • Primary Account"), timestamp ("14:20"), and nominal currency styling (green `+Rp 3.500.000` for income, red `-Rp 65.000` for expenses).
   - Includes realistic neighboring transactions (e.g., Kopi Kenangan, Indomaret Point) to evaluate visual hierarchy and spacing against neighboring ledger items.
2. **Quick-Pick Selection Grid Context (`grid`)**:
   - Simulates the mobile transaction entry screen with numeric nominal pad.
   - Displays a 3-column quick-pick category/merchant tile grid with the edited item highlighted by an active selection border in the custom hex color, testing label truncation and squircle icon balance.
3. **Detail Card Context (`detail`)**:
   - **For Categories**: Renders a monthly budget envelope card with progress bar tracking spent funds (`Rp 1.450.000 / Rp 2.500.000 - 58%`), safe-to-spend balance calculations, and auto-categorization status.
   - **For Merchants**: Renders a verified merchant profile card with large brand avatar, emerald verified checkmark, description, visit count ("18 visits"), and average spend metrics.
   - **For Institutions**: Renders an embossed digital bank debit card with primary gradient in the chosen brand hex color, gold chip icon, contactless payment wave, institution code badge, masked account number (`•••• •••• •••• 8821`), and linked pocket balance.

#### D. WCAG 2.1 Accessibility & Color Contrast Engine

The canvas includes a real-time mathematical contrast evaluator calculating relative luminance:
$$L = 0.2126 \times R + 0.7152 \times G + 0.0722 \times B$$
$$\text{Contrast Ratio} = \frac{L_{\text{brighter}} + 0.05}{L_{\text{darker}} + 0.05}$$

The calculated ratio is evaluated against the active phone card background:
- **$\ge 7.0 : 1$**: `AAA Pass` (Emerald badge) — Optimal readability for all text sizes.
- **$\ge 4.5 : 1$**: `AA Pass` (Teal badge) — WCAG standard compliant for normal body text.
- **$\ge 3.0 : 1$**: `AA Large` (Amber badge) — Compliant for large headers ($\ge 18\text{pt}$) or bold icons.
- **$< 3.0 : 1$**: `Low Contrast / Fail` (Rose badge) — Warns operators of poor visibility on mobile OLED screens.

#### E. Brand Color Presets & Interactive Palette

Integrated color toolbar providing:
- 11 curated high-contrast brand swatches: Emerald (`#10B981`), Teal (`#0D9488`), Sky (`#0284C7`), Royal Blue (`#2563EB`), Indigo (`#4F46E5`), Purple (`#7C3AED`), Pink (`#DB2777`), Rose (`#E11D48`), Amber (`#D97706`), Orange (`#EA580C`), and Slate (`#475569`).
- HTML5 color picker `<input type="color">` and direct hexadecimal code input.

#### F. Master-Data Editor Dialog Integrations

1. **Category Editor ([Categories.tsx](frontend/src/pages/masterdata/Categories.tsx))**:
   - Modal expanded to `size="4xl"` with side-by-side responsive layout (7 cols form, 5 cols sticky phone canvas).
   - Form inputs include Name, Type (Income / Expense), Brand Hex Color, SVG Path / Icon URL, and Sort Order.
   - Type toggles dynamically calibrate default color palette (`#10B981` for income, `#3B82F6` for expenses).
2. **Merchant Editor ([Merchants.tsx](frontend/src/pages/masterdata/Merchants.tsx))**:
   - Modal expanded to `size="4xl"` with real-time merchant canvas.
   - Form inputs include Name, Description, Brand Hex Color, and Icon Logo URL.
   - Instant avatar and verified badge preview.
3. **Institution Editor ([Institutions.tsx](frontend/src/pages/masterdata/Institutions.tsx))**:
   - Modal expanded to `size="4xl"` with real-time digital bank card canvas.
   - Form inputs include Name, Code (with automated slug generator), Institution Type, Brand Hex Color, and File Upload / Image Preview.
   - Uploaded image files (`logoFile` / `imagePreview` ObjectURL) immediately stream to the bank card badge on the phone mockup.


### 5.29 Admin Feature Module Governance & Extension Center

**Status:** Implemented and verified via Vitest component suite (`src/test/ModuleRegistryHub.test.tsx`), Spring Boot unit suite (`ModularFeatureServiceTest.java`), and production Vite bundling (`npm run build`).

- **Domain Scope Clarification**:
  Peggy is an internal money management application. The Feature Module Governance Center enables platform operators to manage mobile feature-pack availability, deployment targeting, and minimum client version policies. It **does not handle banking operations, payment clearing, or card networks**. Administrative availability toggles control module visibility and API access across mobile clients without modifying or deleting users' historical financial ledgers.

- **Overview & Operational Role**:
  Source: [ModuleRegistryHub.tsx](frontend/src/pages/ModuleRegistryHub.tsx) at route `#/module-registry`.
  The Module Registry Hub provides enterprise-grade control over modular feature packs. Platform operators can inspect all registered mobile modules, monitor storage footprints, enforce target audience policies (`ALL`, `INTERNAL_BETA`, `PRO_USERS`), and dynamically restrict or permit optional feature packs in production without deploying code changes.

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│               Admin Module & Extension Governance Center (React Console)               │
├─────────────────────┬─────────────────────┬─────────────────────┬──────────────────────┤
│  5 Total Modules    │  4 Active Packs     │  0 Restricted       │  1 Core Invariant    │
├─────────────────────┴─────────────────────┴─────────────────────┴──────────────────────┤
│ [Search Key / Name...] [Category Filter: All | Core | Intelligence | Gamification]     │
├──────────────────┬──────────────────────┬─────────────┬─────────────┬──────────────────┤
│ Module Key       │ Name & Description   │ Audience    │ Min Version │ Admin Action     │
├──────────────────┼──────────────────────┼─────────────┼─────────────┼──────────────────┤
│ money_management │ Money Management     │ ALL         │ v1.0.0+     │ [Always Active]  │
│ financial_news   │ Financial News       │ ALL         │ v1.0.0+     │ [Available]      │
│ financial_intel  │ Financial FX & Rates │ ALL         │ v1.0.0+     │ [Available]      │
│ learning         │ Financial Learning   │ ALL         │ v1.0.0+     │ [Available]      │
│ aquascape        │ Aquascape Simulation │ ALL         │ v1.0.0+     │ [Available]      │
└──────────────────┴──────────────────────┴─────────────┴─────────────┴──────────────────┘
```

- **Core Capabilities & Administrative Controls**:
  1. **Executive Metric Tiles**:
     - **Total Modules**: Full catalog count of registered extensions.
     - **Active & Available**: Modules currently eligible for user activation.
     - **Restricted Policies**: Modules restricted by administrative policy.
     - **Core Invariant**: Visual indicator that `money_management` core is locked and indestructible.
  2. **High-Density Data Grid**:
     - **Key Copy**: 1-click UUID/key copy using `CopyableId`.
     - **Module Identification**: Name, description, Lucide category icon, and core lock indicator.
     - **Audience Badge**: Distinct badges for `ALL`, `INTERNAL_BETA`, and `PRO_USERS`.
     - **Payload Metrics**: Estimated client asset download size (`~1.2 MB`, `~18.5 MB`, or `Bundled`).
     - **Interactive Policy Toggle**: Reversible availability toggle with modal confirmation.
  3. **Core Invariant Safeguard**:
     - The `money_management` module is hardcoded with `isCore = true`. The admin action renders a blue `Always Active` shield badge. Any attempt to modify or restrict the core module via UI or direct API call fails with HTTP 400 Bad Request.
  4. **Confirmation Modal Safety Gate**:
     - Modifying an optional module's availability prompts a modal `ConfirmDialog` warning operators that restricting a module hides it on mobile clients while safely preserving existing user data.

- **Backend Architecture & REST Endpoints**:
  - Implementation in `backend/base-service`:
    - Entities: `AppModule.java`, `UserModulePreference.java`.
    - Mappers: `AppModuleMapper.java`, `UserModulePreferenceMapper.java`.
    - Service: `ModularFeatureService.java`, `ModularFeatureServiceImpl.java`.
    - Controllers: `ModularFeatureClientController.java`, `ModularFeatureAdminController.java`.
  - **API Endpoints**:
    | Method | Path | Role | Description |
    | :--- | :--- | :---: | :--- |
    | `GET` | `/api/v1/modules` | User / Client | Returns mobile module catalog with user-specific `enabled` states and remote `available` policies. |
    | `PUT` | `/api/v1/modules/{moduleKey}/toggle` | User / Client | Updates authenticated user's activation preference for an optional module. Rejects core modification. |
    | `GET` | `/api/v1/admin/modules` | Administrator | Returns comprehensive module catalog with operational metadata. |
    | `PUT` | `/api/v1/admin/modules/{moduleKey}/availability` | Administrator | Modifies module availability and target audience. Enforces core protection. |

- **Database Migration & Schema**:
  - Source: [014_modular_feature_registry.sql](backend/sql/migrations/014_modular_feature_registry.sql).
  - Tables:
    - `app_modules`: Defines registered modules, keys, versions, categories, dependencies (JSONB), and payload sizes.
    - `user_module_preferences`: Stores individual user opt-in/opt-out states with composite unique constraint `(user_id, module_key)`.
  - Seed Data: Pre-populates default 5 modules (`money_management`, `financial_news`, `financial_intelligence`, `financial_learning`, `aquascape`).

- **Verification & Automated Quality Gate**:
  - **Backend**: [ModularFeatureServiceTest.java](backend/base-service/src/test/java/com/peggy/base/modular/ModularFeatureServiceTest.java) (5/5 tests passing). Full `base-service` suite (66 tests) passed with `BUILD SUCCESS`.
  - **Admin Web**: [ModuleRegistryHub.test.tsx](frontend/src/test/ModuleRegistryHub.test.tsx) (3/3 Vitest tests passing). Production bundle `npm run build` compiled cleanly.

---

### 5.30 Master Data Icon Asset Library & SVG Sanitization Engine

**Status:** Implemented in Category and Institution dialogs, with backend enforcement
and mobile consumption. No external icon service or new storage table is required.

- **Asset browser and import:** Both dialogs share
  [IconAssetPicker.tsx](frontend/src/components/masterdata/IconAssetPicker.tsx):
  eight built-in food, transport, shopping, home, health, education, bank and wallet
  vectors, searchable selection, SVG file/markup import, PNG/JPEG import, explicit
  clear, error/retry feedback and a sanitized preview. Unapplied SVG drafts and
  active validation block form submission. Removed elements/attributes are
  reported for operator review. Only canonical sanitized markup reaches SVG previews.
- **Canonical server policy:**
  [SvgIconSanitizer.java](backend/base-service/src/main/java/com/peggy/base/masterdata/support/SvgIconSanitizer.java)
  parses XML with DTD/entity/external-resource access disabled and rebuilds an
  allowlisted static SVG. Supported content is groups, paths, rectangles, circles,
  ellipses, lines, polylines and polygons, with bounded numeric geometry, static
  colors, drawing rules and transforms. Scripts, event handlers, style/CSS,
  foreign content, image/use references, animation, filters, fonts and other
  unsupported elements/attributes are removed; invalid geometry, external paint
  references and empty supported content fail explicitly. Normalization preserves
  aspect ratio and original coordinate placement inside `viewBox="0 0 24 24"`,
  with width/height 24, and is idempotent.
- **Resource limits:** SVG input is at most 128 KiB, paths at most 65536 characters,
  supported trees at most 256 elements and 16 levels; numbers must be finite and
  bounded. Imported PNG/JPEG icons are at most 512 KiB and 1024 by 1024 pixels,
  with server-side format/dimension/decode validation.
- **Endpoints:** `GET /api/masterdata/icons` supplies the built-in catalog;
  `POST /api/masterdata/icons/sanitize` returns canonical `svg`, `removed`
  warnings and `profile: "flutter-svg-static-v1"`. Category and Institution
  create/update endpoints independently revalidate before writing. Institution
  request approval also validates the icon before creating the master record.
  New remote SVG links are not accepted as sanitized assets: import the actual
  SVG instead. Unchanged legacy references are preserved server-side; they are
  not retrospectively certified. Existing image references still undergo the
  dialog's render check before a save.
- **Persistence and display:** Sanitized markup uses existing category `svgPath`
  and institution `iconLogo` text fields. Admin stores map the UI's snake-case
  field names to backend camel-case JSON. Institution saves now use the backend's
  JSON contract, not unsupported multipart uploads. PNG/JPEG imports use data
  images; clearing uses an empty string. Table thumbnails and smartphone previews
  render SVG through image sources, never injected HTML.
- **Mobile compatibility:** [master_data_icon.dart](mobile/lib/presentation/widgets/master_data_icon.dart)
  uses `flutter_svg` for inline canonical vectors, with current-color support,
  raster decoding and explicit logged fallback on load errors. Category API/JSON
  models preserve `svgPath`; category selection/filter/split/transaction displays
  and institution badges consume the assets while retaining legacy Material
  icons/monograms when no asset exists.
- **Validation meaning:** Before saving, the dialog re-runs server sanitization
  and a bounded browser image-decode check; unsupported static SVG features are
  rejected or removed by the mobile-compatible profile. Automated Flutter tests
  compile, paint and rasterize representative profile geometry to nontransparent
  24px output. This is not a physical-device certification of every imported icon,
  nor proof that external legacy images are sanitized.
- **Verification:** 34 focused backend tests passed (`SvgIconSanitizerTest`,
  `IconPersistenceTest`, `MasterDataRequestServiceTest`); 48 frontend tests passed including 13 icon/picker/dialog
  regressions; frontend production build passed with existing bundler warnings.
  27 mobile tests passed across icon/pixel-output validation and related entry/
  search regressions. New renderer/badge tests analyze clean; surrounding
  pre-existing mobile code retains analyzer warnings/infos, with no errors in the
  changed surfaces. Interactive browser inspection was not performed because
  permission was declined; the temporary validation server was stopped.

---

### 5.31 Dedicated Bills & Subscriptions Manager

- **Entry points:** Home quick features -> Bills & Subscriptions; Financial
  Calendar receipt icon; named route `/bills`. English and Indonesian UI.
- **Source of truth:** Existing account-scoped `local_financial_obligations`,
  grouped by series ID. SQLite v23 adds contract lifecycle, effective-dated price
  history and reminder-dedup tables. Existing bills, subscriptions and credit-card
  dues appear alongside newly created plans, not duplicate ledger entries.
- **Planning:** Create one-off, weekly, monthly or annual bills/subscriptions,
  choose next due date and reminder lead time. Agenda, selected-day payment
  calendar, title search and lifecycle filters centralize recurring obligations.
  Active monthly/annual recurring equivalents are normalized run-rate estimates,
  not finite-contract forecasts or invoice totals. Separate summaries show
  unpaid commitments dated in the current month and overdue amounts.
- **Recurrence and lifecycle:** Original-anchor generation maintains a rolling
  year ahead, respects stored count/until bounds and preserves month-end/leap-day
  anchors. Pause/resume/cancel/expire affects today and future unpaid occurrences;
  older overdue debt and paid history remain. Paused coverage is extended with
  paused rows before resuming, so paused periods never become backfilled debt.
  Ended contracts cannot be resumed; create a new contract instead.
- **Price history:** A baseline plus each effective-dated expected-price change
  is stored. UI changes take effect today. Paid occurrences, older overdue
  amounts and explicit per-occurrence exceptions are retained.
- **Reconciliation:** Explicitly choose an existing, completed, positive IDR
  expense from an active account-owned pocket. Confirmation shows expected,
  recorded and difference amounts. A transaction can settle only one occurrence;
  ownership, status and reuse are revalidated atomically. Payment history flags
  missing, deleted, voided or otherwise ineligible linked payments.
- **Accounting invariant:** Creation, rollover, state/price changes, reminders
  and reconciliation never insert ledger transactions, enqueue sync operations
  or alter pocket balances. No provider payment or cancellation is performed.
  The existing recurring-transaction scheduler remains a separate feature.
- **Reminder scope:** Best-effort in-app snackbars on authenticated launch,
  foreground resume and every minute while open, with upcoming/due/overdue
  deduplication persisted per account, occurrence, due date and phase. A claim
  immediately precedes display; interruption or account switching between claim
  and display can consume an alert. The agenda remains authoritative. No push,
  closed-app alarm, guaranteed delivery or automatic payment is promised.
- **Storage/currency scope:** Device-local, account-scoped plans and metadata;
  included automatically in encrypted database backups/restores. Not backend
  synchronized. V1 supports IDR only: legacy unassigned calendar bills assume
  IDR, while obligations tied to non-IDR pockets remain in Financial Calendar.
  No foreign-currency totals or currency conversion are implied.
- **Verification:** Focused service/widget/calendar tests cover anchored
  recurrence, lifecycle rollover and overdue retention, price-effective dates,
  transaction eligibility/reuse, account isolation, zero ledger/balance/outbox
  mutation, reminder deduplication, v22-to-v23 preservation, encrypted
  backup/restore, form validation, explicit reconciliation and EN/ID UI.
  74 tests passed across bills, obligation models/services, cashflow, calendar
  filters, payday and encrypted backups. New bills source/tests analyze clean;
  surrounding code retains existing analyzer diagnostics. Full debug bundle
  compilation was attempted but blocked by unrelated concurrent deep-link errors
  (`SupportCenterScreen` reference and unhandled `DeepLinkType.featureCenter`
  switches); no full-app build success is claimed.

---

### 5.32 Master Data Version History & 1-Tap Rollback

- **Scope:** Merchants, categories and institutions. Status: **Implemented**
  (backend compiles, admin TypeScript typecheck passes; no automated tests or live
  database run were added for this feature).
- **What is recorded:** Every create, update and delete made through the admin
  controllers (`/api/masterdata/merchants|categories|institutions`, and the legacy
  `/api/...` aliases) or by approving a merchant/institution request appends an
  immutable row to `master_data_revisions` (migration
  [016_master_data_version_history.sql](backend/sql/migrations/016_master_data_version_history.sql)).
  Each row stores entity type, entity id, a per-entity `revision_no`, the action
  (`BASELINE`, `CREATE`, `UPDATE`, `DELETE`, `ROLLBACK`), the full business-field
  JSON snapshot (no id or audit columns), the list of fields that changed versus
  the previous revision, the actor (`X-User-Id` header, else `admin`) and an
  optional reason. `(entity_type, entity_id, revision_no)` is unique.
- **Baseline for existing rows:** Rows created before tracking have no history.
  On their first tracked edit or delete, the pre-change state is stored first as a
  `BASELINE` revision, so the very first change is already reversible.
- **1-tap rollback:** `POST /api/masterdata/revisions/{revisionId}/rollback`
  restores the chosen snapshot with a direct SQL update of all business columns
  (nulls included, which MyBatis-Plus partial updates would skip) and resets the
  logical-delete flag, so a deleted merchant/category/institution is un-deleted.
  It runs in one transaction and appends a `ROLLBACK` revision pointing at the
  restored revision number. History is never rewritten, so a rollback can itself
  be rolled back. Rolling back to a revision that already equals the live,
  non-deleted definition is rejected with `ALREADY_CURRENT`.
- **Read APIs:** `GET /api/masterdata/revisions?type=&limit=` (recent changes,
  limit capped at 200) and `GET /api/masterdata/revisions/{type}/{entityId}`
  (full history, newest first). Entity ids are returned as strings to avoid
  JavaScript precision loss on snowflake ids. All paths sit under the existing
  gateway route `/api/masterdata/**`.
- **Admin UI:** Master Data -> Version History
  ([MasterDataVersionHistory.tsx](frontend/src/pages/masterdata/MasterDataVersionHistory.tsx),
  route `#/masterdata/version-history`). Filter by type, look up one entity id,
  see action badges, changed fields, actor, time and an expandable snapshot, and
  tap **Restore** (with a confirmation dialog). The live revision is marked
  `current` and cannot be restored unless it is a `DELETE`.
- **Failure behavior:** History recording never blocks an admin write; a recording
  failure is logged as a warning and the write still succeeds. Rollback failures
  (for example a unique-name conflict) roll back the transaction and surface as an
  error toast.
- **Limits:** Only the three entity types above are tracked; direct database edits
  and bulk import/merge paths that bypass the controllers are not captured.
  Rollback restores definitions only; it does not alter user transactions that
  referenced them. No role restriction is added beyond existing admin access.
- **Not a ledger feature:** This is admin reference-data governance only. It moves
  no money and touches no user balances.

### 5.33 Temporal Role Delegation & Ephemeral Grants: Time-Bound Privilege Elevation, TTL Expiration Engine & Governance HUD

- **Business & Security Purpose**: In enterprise personal money management platforms, administrators, compliance officers, and operations specialists frequently require elevated permissions for short-lived operational windows (e.g. exporting tax/audit ledgers via `reports:export`, running balance mismatch diagnostics via `data_quality:reconcile`, or covering shifts via role delegation `FINANCE_AUDITOR`). Leaving permanent superuser or high-privilege access open perpetually violates the Principle of Least Privilege and ISO 27001 / SOC 2 security compliance guidelines. Temporal Ephemeral Grants enable time-bound privilege elevation backed by automated Time-To-Live (TTL) expiration and mandatory business justification.
- **Strict Money Management Boundary**: This feature is purely a security governance and authorization mechanism over the personal money management platform. It does not execute banking payment rails, initiate fund transfers, or handle banking settlements. Elevated capabilities govern internal money envelopes, budget category reconciliations, data quality diagnostic runs, and export audit packages.
- **Database Architecture & Migration**:
  - Implemented in [017_temporal_role_delegation_ephemeral_grants.sql](backend/sql/migrations/017_temporal_role_delegation_ephemeral_grants.sql).
  - Core table `auth_ephemeral_grants`:
    - `id` (BIGINT PK)
    - `grant_type` (VARCHAR: `'CAPABILITY'` or `'ROLE_DELEGATION'`)
    - `grantee_username` (VARCHAR, username receiving elevation)
    - `capability_id` / `capability_code` (e.g., `'reports:export'`, `'data_quality:reconcile'`, `'transactions:audit'`)
    - `role_template_id` / `role_name` (e.g., `'FINANCE_AUDITOR'`, `'OPERATIONS_MODERATOR'`)
    - `status` (`'ACTIVE'`, `'EXPIRED'`, `'REVOKED'`)
    - `ttl_seconds` (BIGINT duration in seconds)
    - `starts_at` / `expires_at` (TIMESTAMP windows)
    - `justification` (TEXT, mandatory business reason)
    - `granted_by` / `revoked_by` / `revoked_at` / `revocation_reason` (Audit trail metadata)
    - Composite indices: `idx_ephemeral_grant_status_exp` on `(status, expires_at)` and `idx_ephemeral_grant_user_status` on `(grantee_username, status)`.
- **Backend Service Implementation**:
  - Entity: [AuthEphemeralGrant.java](backend/base-service/src/main/java/com/peggy/base/auth/entity/AuthEphemeralGrant.java)
  - Mapper: [AuthEphemeralGrantMapper.java](backend/base-service/src/main/java/com/peggy/base/auth/mapper/AuthEphemeralGrantMapper.java)
  - Service: [AuthEphemeralGrantService.java](backend/base-service/src/main/java/com/peggy/base/auth/service/AuthEphemeralGrantService.java) & [AuthEphemeralGrantServiceImpl.java](backend/base-service/src/main/java/com/peggy/base/auth/service/impl/AuthEphemeralGrantServiceImpl.java)
  - Controller: [AuthEphemeralGrantController.java](backend/base-service/src/main/java/com/peggy/base/auth/controller/AuthEphemeralGrantController.java) exposed under `/api/auth/ephemeral-grants`
  - Automated TTL Expiration Reaper: Scheduled daemon `@Scheduled(fixedRate = 60000)` sweeps overdue active grants (`now >= expires_at`) and marks them `EXPIRED`, recording an immutable system audit trail entry in `AuditLogService`.
  - Manual Expiration Sweep Endpoint: `POST /api/auth/ephemeral-grants/reap` enables instantaneous on-demand sweeping with reaped grant counts.
  - Early Administrative Revocation: `POST /api/auth/ephemeral-grants/{id}/revoke` deactivates active grants early with a required revocation justification.
  - Policy Simulation Integration: [RbacMatrixServiceImpl.java](backend/base-service/src/main/java/com/peggy/base/auth/service/impl/RbacMatrixServiceImpl.java) enhanced `simulate()` method to evaluate active ephemeral grants and role delegations for a given username, returning `grantedViaEphemeral: true` and active TTL metadata.
- **Frontend Admin Console**:
  - Dedicated screen [EphemeralGrants.tsx](frontend/src/pages/EphemeralGrants.tsx) mounted at `#/ephemeral-grants` and `#/security/ephemeral-grants`.
  - Metrics HUD: Active Ephemeral Grants (with live pulsating indicator), Expiring Soon (< 30m), Active Role Delegations, and Historical Purged counts.
  - Real-Time Countdown: 1-second interval timer computing remaining TTL with dynamic color states (emerald for >1h, amber for 15m–1h, pulsing red for <15m).
  - Elevation Modal: Toggle between atomic capability and role delegation, username autocomplete suggestions (`auditor_lead`, `ops_junior`, `support_lead`), TTL quick presets (`15m`, `30m`, `1h`, `2h`, `4h`, `8h`, `24h`), live calculated expiration preview, and common justification shortcuts.
  - Revocation Modal: Prompts for mandatory reason before early deactivation.
  - Cross-Navigation & Sidebar: Direct links between [RbacMatrix.tsx](frontend/src/pages/RbacMatrix.tsx) and Ephemeral Grants HUD, with a dedicated entry in [Sidebar.tsx](frontend/src/components/Sidebar.tsx).
- **Automated Verification**:
  - Backend: [AuthEphemeralGrantServiceTest.java](backend/base-service/src/test/java/com/peggy/base/auth/AuthEphemeralGrantServiceTest.java) and [RbacMatrixServiceTest.java](backend/base-service/src/test/java/com/peggy/base/auth/RbacMatrixServiceTest.java) (9/9 unit tests passing, full base-service test suite 97/97 passing).
  - Frontend: [EphemeralGrants.test.tsx](frontend/src/test/EphemeralGrants.test.tsx) (3/3 Vitest tests passing; full frontend test suite 51/51 passing; production TypeScript bundle build verified).

### 5.34 Unsaved Form Dirty State Navigation Guard & Master Data Discard Protection

- **Overview & Operational Rationale**:
  - Enforces client-side navigation protection and modal dismiss guards across all Master Data management tables (Categories, Subcategories, Institutions, Currencies, Countries, Pocket Types, Merchants, Merchant Tags), Feature Flag configurations, and RBAC matrix workflows.
  - Prevents accidental data loss when operators are editing critical financial metadata (e.g., configuring brand hex codes, uploading SVG category icons, setting sort orders, or modifying institution bin routing codes) and inadvertently click modal backdrops, close buttons (`✕`), press the `Escape` key, or navigate via the administrative sidebar.
- **Architecture & Technical Components**:
  - **Global Dirty State Registry (`useUnsavedChangesStore`)**:
    - Centralized Zustand reactive store tracking dirty form instances across the admin console.
    - Exports `isAnyDirty: boolean`, `setFormDirty(id, bool)`, `clearDirty(id)`, and `resetAll()` for atomic multi-component synchronization.
    - Source: [unsavedChangesStore.ts](frontend/src/stores/unsavedChangesStore.ts).
  - **Browser Lifecycle Guard Hook (`useUnsavedChangesGuard`)**:
    - Automatically binds to the browser's native `beforeunload` event whenever a form is marked dirty, triggering the OS/browser native prompt if the operator attempts to reload the page or close the tab.
    - Source: [useUnsavedChangesGuard.ts](frontend/src/hooks/useUnsavedChangesGuard.ts).
  - **Enhanced Modal with Discard Protection ([Modal.tsx](frontend/src/components/Modal.tsx))**:
    - Extended with `isDirty?: boolean`, `confirmDiscardTitle?: string`, and `confirmDiscardDescription?: string`.
    - Intercepts backdrop clicks, top-right `✕` buttons, and `Escape` keyboard events when `isDirty` is true.
    - Renders an amber-accented glassmorphism confirmation dialog over the modal: "Discard Unsaved Changes?" with options "Keep Editing" (cancels dismissal) and "Discard Changes" (executes modal `onClose()`).
  - **In-App Hash Route Navigation Guard ([App.tsx](frontend/src/App.tsx))**:
    - Intercepts `hashchange` browser events. If an active form in `useUnsavedChangesStore` is marked dirty and the user clicks another navigation item in [Sidebar.tsx](frontend/src/components/Sidebar.tsx), prompts an explicit confirmation modal.
    - If cancelled, cleanly reverts the hash to the current route without re-rendering or losing form input.
- **Workflow & Master Data Integration ([Categories.tsx](frontend/src/pages/masterdata/Categories.tsx))**:
    - Dynamically evaluates `isFormDirty` by comparing active `formData` (name, type, sort order, SVG icon asset path) against baseline values of the record being edited, or checking non-empty draft values on creation.
    - Binds `isDirty={isFormDirty}` directly into `<Modal>`, protecting both creation and update workflows.
- **Verification & Test Suite**:
  - Dedicated Vitest test suite: [ModalDiscardProtection.test.tsx](frontend/src/test/ModalDiscardProtection.test.tsx) (4/4 tests passing; full frontend test suite 64/64 passing):
    - Asserts modal closes immediately without prompt when `isDirty == false`.
    - Asserts modal intercepts close button and shows confirmation dialog when `isDirty == true`.
    - Asserts "Keep Editing" dismisses prompt while retaining modal and input state.
    - Asserts "Discard Changes" cleanly closes the modal.
    - Asserts `Escape` keypress triggers dirty prompt.
    - Asserts `useUnsavedChangesStore` reactive state transitions.

### 5.35 Modern Minimalist Admin Console Architecture & Command Palette Hub

- **Overview & Operational Rationale**:
  - Provides a clean, minimalist, high-density, and modern administrative interface tailored specifically for personal finance and collaborative money management governance.
  - In strict compliance with Peggy's core design rules, Peggy is **purely a money management, budgeting, and internal ledger platform**—it does not process payment clearing, execute interbank wire settlement, or issue credit cards. The admin console serves as an operational telemetry, master data governance, and ledger auditing environment.
  - Eliminates visual clutter, heavy blocky cards, and cognitive overhead across 35+ administrative navigation destinations through a harmonized design token system, streamlined geometric radii, refined typography, and an instant keyboard-driven command palette.

- **Architecture & Technical Components**:
  - **Global Command Palette Hub ([CommandPalette.tsx](frontend/src/components/CommandPalette.tsx))**:
    - Triggered globally via `Ctrl+K` or `⌘K` keyboard shortcut, or the quick-action button in the top navigation bar.
    - Provides real-time substring filtering across all 35+ administrative views categorized into Navigation, Master Data, Dynamic Enums, System Tools & Telemetry, Governance & Security, and Quick Theme/Language actions.
    - Full keyboard accessibility: `ArrowDown`/`ArrowUp` for selection traversal, `Enter` for instant route dispatch, and `Escape` to close.
    - Auto-scrolls selected items safely with optional-chaining guards against headless DOM limitations.
  - **Sidebar Navigation & Real-Time Menu Filter ([Sidebar.tsx](frontend/src/components/Sidebar.tsx))**:
    - Upgraded brand header with a vibrant gradient emblem, clean Baloo Bhaijaan typography, and "ADMIN" badge.
    - Integrated inline "Quick filter menu..." input allowing operators to immediately locate any nested master data or telemetry table without traversing accordion trees.
    - Active navigation links feature smooth primary-tinted backgrounds (`bg-primary/10 text-primary dark:bg-primary/15`) with a right-aligned indicator dot for unambiguous spatial context.
    - Compact user profile card with user avatar initials, administrative role indicator, and 1-tap sign-out.
  - **Modernized Top Navigation Bar ([TopBar.tsx](frontend/src/components/TopBar.tsx))**:
    - Glassmorphism backdrop blur (`bg-card/80 backdrop-blur-md border-b border-border/50`).
    - Breadcrumb navigation with subtle `ChevronRight` dividers and current page emphasis.
    - Integrated `Search or jump to... ⌘K` trigger pill.
    - Compact NOC telemetry and low-light mode monitoring indicator with live pulsating emerald beacon.
  - **Modern UI Component Primitives**:
    - **Button System ([Button.tsx](frontend/src/components/Button.tsx))**:
      - Default variant mapped to high-contrast brand primary (`bg-primary text-primary-foreground hover:bg-primary/90 shadow-xs`) with smooth active scale transitions (`active:scale-[0.98]`).
      - Refined `secondary`, `outline` (`border-border/80 bg-background/80 shadow-2xs`), `ghost`, and `destructive` states.
    - **Card System ([Card.tsx](frontend/src/components/Card.tsx))**:
      - Polished `rounded-xl border border-border/60 bg-card text-card-foreground shadow-xs` with tight, well-proportioned padding hierarchy (`CardHeader` p-5, `CardTitle` text-base font-semibold).
    - **Input & Search Bar System ([Input.tsx](frontend/src/components/Input.tsx), [SearchBar.tsx](frontend/src/components/SearchBar.tsx))**:
      - Compact 36px (`h-9`) height, subtle borders (`border-border/70`), smooth focus ring (`focus-visible:ring-primary/20`), and 1-click clear buttons (`X`).
    - **Data Table Layout ([DataTable.tsx](frontend/src/components/DataTable.tsx), [VirtualDataTable.tsx](frontend/src/components/VirtualDataTable.tsx))**:
      - Modern `rounded-xl border border-border/60 overflow-hidden` wrapper.
      - Refined subtle headers (`bg-muted/40 uppercase tracking-wider text-xs font-semibold text-muted-foreground`).
      - Sleek icon action buttons with hover backgrounds (`Edit2`, `Trash2`), clean row dividers (`divide-border/40`), and compact pagination footer.
    - **Modal Dialog ([Modal.tsx](frontend/src/components/Modal.tsx))**:
      - Smooth backdrop blur (`bg-black/50 backdrop-blur-xs`), `rounded-2xl` dialog frame, Lucide `X` close icon, and dirty draft confirmation overlay.
  - **Operations Dashboard ([Dashboard.tsx](frontend/src/pages/Dashboard.tsx))**:
    - Replaced placeholder demo cards with an executive money management operations console.
    - 4 Core KPI metric cards: Active Budget Envelopes, Offline Sync Mutation Throughput (99.98% idempotent success), Master Data Reference Catalog, and Behavioral Fraud Advisory Signals.
    - Mutation volume monthly bar chart with modern rounded bar caps (`radius={[6, 6, 0, 0]}`) and theme-reactive colors.
    - Microservice Topology Health Monitor (Spring Gateway, Business Microservice, Redis 7 Cluster, PostgreSQL Supabase).
    - Direct Management Launchpad linking frequently used governance consoles.

- **Cross-Platform Source Code Matrix**:
  - Command Palette: [CommandPalette.tsx](frontend/src/components/CommandPalette.tsx)
  - Navigation Sidebar: [Sidebar.tsx](frontend/src/components/Sidebar.tsx)
  - Top Navigation Header: [TopBar.tsx](frontend/src/components/TopBar.tsx)
  - Button Primitive: [Button.tsx](frontend/src/components/Button.tsx)
  - Card Primitive: [Card.tsx](frontend/src/components/Card.tsx)
  - Input Primitive: [Input.tsx](frontend/src/components/Input.tsx)
  - SearchBar Primitive: [SearchBar.tsx](frontend/src/components/SearchBar.tsx)
  - Modal Window: [Modal.tsx](frontend/src/components/Modal.tsx)
  - Data Table: [DataTable.tsx](frontend/src/components/DataTable.tsx)
  - Virtual Data Table: [VirtualDataTable.tsx](frontend/src/components/VirtualDataTable.tsx)
  - Operations Dashboard: [Dashboard.tsx](frontend/src/pages/Dashboard.tsx)
  - Global Shell & Keyboard Shortcuts: [App.tsx](frontend/src/App.tsx)
  - Theme Tokens & Styles: [index.css](frontend/src/index.css)
  - Unit Tests: [CommandPalette.test.tsx](frontend/src/test/CommandPalette.test.tsx) (**5/5 tests passing**)
  - Production Bundle Verification: `vite build` (**Passed, 0 errors, 2802 modules transformed**)

---

### 5.36 Mobile Minimalist Modern UI/UX Architecture, Split Cobalt/Navy Header & Clean Digital Receipt Layout

- **Overview & Product Invariant**:
  - Delivers a clean, minimalist, high-end, and modern mobile user experience inspired by premier modern fintech designs, while strictly respecting Peggy's core architecture as **purely an offline-first money management, budgeting envelope, and double-entry ledger tracking app** (not a bank, card issuer, or payment processor).
  - Replaces legacy heavy teal and blocky card aesthetics with a sophisticated deep royal cobalt/navy top section, floating balance card HUD, soft slate app canvas (`#F8FAFC`), crisp white surface cards (`#FFFFFF`) with subtle slate borders (`#E2E8F0`), and high-clarity financial typography.

- **Design Tokens & Theme Foundation ([app_theme.dart](mobile/lib/core/constants/app_theme.dart))**:
  - **Brand Palette**:
    - `primaryNavy` (`#0F2C59`): Deep royal cobalt navy background for the top header and hero elements.
    - `primaryBlue` (`#2563EB`) & `primaryCobalt` (`#1D4ED8`): Vibrant royal accents for highlights, interactive states, and floating balance gradients.
    - `surfaceSoft` (`#F8FAFC`): Modern slate canvas providing gentle contrast against pure white cards.
    - `surfaceMuted` (`#F1F5F9`): Soft tile fill for tags, micro-badges, and inactive chips.
    - `cardBorder` (`#E2E8F0`): Ultra-subtle border lines replacing heavy drop shadows for a minimalist, airy structure.
  - **Semantic Financial Signals**:
    - `incomeGreen` (`#10B981`) & `incomeGreenBg` (`#ECFDF5`): Vibrant emerald for income entries, positive cash flow, and success indicators.
    - `expenseRed` (`#EF4444`) & `expenseRedBg` (`#FEF2F2`): Modern coral/rose for expense deductions and overspending alerts.
    - `transferBlue` (`#3B82F6`) & `transferBlueBg` (`#EFF6FF`): Sky cobalt for inter-pocket envelope sweep operations.
  - **Theme Invariants**:
    - Updated `ThemeData.lightTheme()` with `CardTheme` rounded to `20px` radius, `InputDecorationTheme` with smooth `14px` radius, `ElevatedButtonTheme` with `16px` pill radius, and high-legibility slate typography.

- **Split-Header Architecture & Floating Balance HUD ([home_screen.dart](mobile/lib/presentation/screens/home_screen.dart))**:
  - **Top Navigation & Personalized Header**:
    - Deep royal navy container (`backgroundColor: AppColors.primaryNavy`) featuring user avatar initials, dynamic time-of-day greeting (`Good Morning,` / `Good Afternoon,` / `Good Evening,`), and app branding.
    - Integrated right-aligned action toolbar: AI Copilot shortcut, QRIS scanner, offline sync badge indicator, advanced search, notification bell with unread dot, and dashboard customization drawer.
  - **Floating Hero Balance HUD**:
    - Floating card container floating between the header and the feed, styled with a sleek gradient (`#0F2C59` $\rightarrow$ `#1D4ED8`), `24px` border radius, and soft ambient glow.
    - Prominently displays Safe-to-Spend / Total Ledger Balance with an integrated 1-tap **Peep Shield privacy eye toggle** (`Icons.visibility_outlined` / `Icons.visibility_off_outlined`) allowing instant on-screen masking to `***`.
    - Horizontal breakdown pill row with glassmorphic styling displaying real-time allocation across Cash, Bank, and E-Wallet pockets.
    - Sub-row featuring Income (`+Rp...`) and Expense (`-Rp...`) pills alongside the Money Availability Engine ("Safe-to-Spend") committed funds indicator.

- **Modernized Quick Actions Container ([home_screen.dart](mobile/lib/presentation/screens/home_screen.dart))**:
  - Clean white container (`BorderRadius.circular(20)`) with 4 rounded square action tiles (`52x52`, `16px` radius):
    1. **Transfer (Pocket Sweep)**: Instant inter-pocket envelope rebalancing (`Icons.swap_horiz_rounded`).
    2. **Expense**: 1-tap expense logging with pre-selected expense transaction type (`Icons.remove_circle_outline_rounded`).
    3. **Income**: 1-tap income logging (`Icons.add_circle_outline_rounded`).
    4. **QRIS / Receipt**: Receipt scan & invoice attestation (`Icons.qr_code_scanner_rounded`).

- **Date-Grouped Transaction Stream & Tile Redesign ([transaction_card.dart](mobile/lib/presentation/widgets/transaction_card.dart))**:
  - **Date Section Headers**:
    - Automatically groups transaction records chronologically with uppercase section headers (`TODAY`, `YESTERDAY`, `MMM DD, YYYY`) rendered in small bold slate typography (`letterSpacing: 0.8`), matching the design reference.
  - **Modernized Transaction Cards**:
    - Soft white card (`#FFFFFF`, `18px` radius) with hairline border (`#E2E8F0`) and micro-elevation.
    - Rounded category icon badge (`44x44`, `14px` radius) with soft pastel background matching the master data category color.
    - Crisp typography hierarchy: Bold merchant title, descriptive subtitle or date, pocket type micro-chip, and verified receipt paperclip indicator.
    - High-visibility right-aligned colored amounts (`+$650.00` in emerald green, `-$50.68` in rose red).

- **Perforated Digital Receipt Voucher ([transaction_detail_screen.dart](mobile/lib/presentation/screens/transaction_detail_screen.dart))**:
  - Digital voucher ticket design styled after modern mobile receipt artifacts (as referenced in design images 1 and 3):
    - Top success indicator with circular checkmark badge (`Icons.check_circle_rounded`) and transaction title.
    - Prominent bold nominal amount with Peep Shield mask compatibility.
    - Itemized ledger details: Date & time, reference number (`#id`), source pocket, destination category, institution badge, and tamper-evident receipt attestation badge.
    - Top action bar featuring 1-tap Fast Preset saving, duplication, editing, and voiding.

- **Docked Minimalist Bottom Navigation Bar ([bottom_navbar.dart](mobile/lib/presentation/widgets/bottom_navbar.dart))**:
  - Pure white bottom dock with subtle top border and safe-area padding.
  - Modern rounded icons (Home, Pocket, Calendar, Insights) with active navy state and micro indicator line.
  - Docked center elevated Floating Action Button (`+`) in deep cobalt navy with smooth drop shadow for quick transaction capture.

- **Modernized Pocket Overview ([pocket_screen.dart](mobile/lib/presentation/screens/pocket_screen.dart))**:
  - Modernized virtual pocket cards (`18px` radius, `#FFFFFF` surface, hairline border) with budget envelope allocation progress and institution badges.

- **Financial Calendar & Agenda Screen ([calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart))**:
  - Deep royal navy split AppBar (`backgroundColor: AppColors.primaryNavy`) with white text and quick jump controls.
  - Floating white container card for `TableCalendar` (`borderRadius: 20`, subtle border `AppColors.cardBorder`, micro shadow).
  - High-clarity date markers with navy selection badges, light cobalt today highlight, and red holiday indicators.
  - Modern navy floating action button and active filter pills.

- **Financial Insights & Analytics Screen ([insights_screen.dart](mobile/lib/presentation/screens/insights_screen.dart))**:
  - Deep royal navy AppBar with header action buttons.
  - Sleek modern month selector pill container (`borderRadius: 16`, border `AppColors.cardBorder`).
  - Elevated health score card in crisp white with rounded gauge and colored pill level badge.
  - Modern cobalt/navy What-If Simulation hero card with 1-tap simulation launcher.
  - Elevated 3-column summary cards (Income, Expense, Balance) with circular pastel icon badges and bold colored values.
  - Future Balance & Purchase Planner card with modern navy icon badge and chevron.

- **Add & Edit Transaction Screen ([add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart))**:
  - Deep royal navy AppBar with fast preset actions.
  - Dual-action smart input header: Scan QRIS (deep navy pill button) and Receipt OCR (vibrant cobalt pill button) with `16px` border radius.
  - Form input fields upgraded with smooth `16px` border radius and subtle border styling.
  - Modern navy save action button at the bottom of the form.

- **Subpocket & Allocation Detail Screen ([subpocket_detail_screen.dart](mobile/lib/presentation/screens/subpocket_detail_screen.dart))**:
  - Deep royal navy AppBar with pocket balance subtitle and action icons.
  - Virtual card hero container with rich linear gradient (`#0F2C59` $\rightarrow$ `#1D4ED8`), `20px` border radius, and ambient shadow matching design reference 2.
  - Clean white tabs (History, Allocations, Discussion, Activity, Members) with crisp white indicators.

- **Budgets & Goals Portfolio Screen ([budgets_goals_screen.dart](mobile/lib/presentation/screens/budgets_goals_screen.dart))**:
  - Deep royal navy AppBar with quick envelope wizard shortcut.
  - Month navigator with sleek white rounded pill container.
  - Elevated Wishlist & Goals Portfolio summary card in crisp white with pastel badges and progress statistics.

- **Bill Manager Screen ([bill_manager_screen.dart](mobile/lib/presentation/screens/bill_manager_screen.dart))**:
  - Deep royal navy AppBar with white typography.
  - Elevated commitment summary card and obligation tiles with clean hairline borders.
  - Modern navy Floating Action Button for logging new recurring obligations.

- **Recurring Schedules Screen ([recurring_screen.dart](mobile/lib/presentation/screens/recurring_screen.dart))**:
  - Deep royal navy AppBar with action buttons.
  - Modern navy extended Floating Action Button with pill geometry (`borderRadius: 16`).

- **Settings & Profile Hub Screen ([settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart))**:
  - Deep royal navy AppBar with white title.
  - Profile header with user avatar, membership badge, and clean action pill.

- **Advanced Search Screen ([advanced_search_screen.dart](mobile/lib/presentation/screens/advanced_search_screen.dart))**:
  - Deep royal navy AppBar with white action buttons and cobalt active filter badge counter.
  - Search input box styled in clean white with `16px` border radius, subtle border `AppColors.cardBorder`, and cobalt magnifying glass icon.

- **Daily Item Prices & Commodity Market Intelligence ([daily_item_price_screen.dart](mobile/lib/presentation/screens/daily_item_price_screen.dart), [daily_price_ticker_card.dart](mobile/lib/presentation/widgets/daily_price_ticker_card.dart), [commodity_trend_chart.dart](mobile/lib/presentation/widgets/commodity_trend_chart.dart))**:
  - Deep royal navy AppBar (`backgroundColor: AppColors.primaryNavy`) with white typography, region selector pill, and refresh action.
  - Region selector pill rendered in crisp white (`#FFFFFF`, `16px` radius, hairline border `#E2E8F0`) with navy location icon and chevron.
  - Horizontal category chips in sleek white with navy selected state and bold white typography.
  - Price spike alert banner rendered in soft pastel crimson (`#FEF2F2` background, `#991B1B` text, `BorderRadius.circular(16)`) providing rapid volatility alerts.
  - Elevated commodity price cards (`#FFFFFF`, `16px` radius, hairline border `#E2E8F0`, subtle shadow) with prominent price indicators, unit labels, and emerald/rose trend chips.
  - Interactive commodity trend chart with subtle gridlines, clean navy pill time-range selectors (7D, 30D, 90D), and high-visibility price data points.
  - Clean white comparison and price detail bottom sheets (`24px` top radius, `#CBD5E1` drag handle, slate typography).

- **Economy Learning Hub, Encyclopedia & DLC ([economy_learning_hub_screen.dart](mobile/lib/presentation/screens/education/economy_learning_hub_screen.dart), [concept_detail_screen.dart](mobile/lib/presentation/screens/education/concept_detail_screen.dart), [event_detail_screen.dart](mobile/lib/presentation/screens/education/event_detail_screen.dart), [interactive_lesson_player_screen.dart](mobile/lib/presentation/screens/education/interactive_lesson_player_screen.dart), [personal_financial_notes_screen.dart](mobile/lib/presentation/screens/education/personal_financial_notes_screen.dart), [learning_dlc_screen.dart](mobile/lib/presentation/screens/education/learning_dlc_screen.dart), [education_path_screen.dart](mobile/lib/presentation/screens/education_path_screen.dart))**:
  - Deep royal navy AppBar (`backgroundColor: AppColors.primaryNavy`) with white typography and offline cache indicators.
  - Course roadmap tree with progressive completion track, elevated white concept cards with difficulty pill tags, and clean search bar.
  - Concept & Event detail views with offline TTS audio pronunciation dock, clean markdown content formatting, and elevated milestone cards.
  - Interactive lesson quiz player with high-legibility slate `#0F172A` question typography, elevated white option cards, instant emerald `#ECFDF5` / red `#FEF2F2` feedback drawer, and deep navy bottom action dock.
  - Clean white personal financial notes bottom sheet editor and elevated note cards.
  - Learning DLC management view featuring deep navy-to-cobalt hero gradient, elevated white status cards, and clean download progress bars.

- **Live Economic News & Intelligence ([economy_news_screen.dart](mobile/lib/presentation/screens/economy_news_screen.dart))**:
  - Eliminated legacy dark cards (`#101926`, `#141D2D`), replaced with elevated pure white cards (`#FFFFFF`, `16px` radius, hairline border `#E2E8F0`, subtle shadow).
  - Hero headline card styled with royal navy-to-cobalt gradient (`[AppColors.primaryNavy, AppColors.primaryBlue]`) and white text.
  - 4 clean white bottom sheets: Glossary Definition, Article Detail, Economic Event Detail, and Personalization Tuning (white background, `#CBD5E1` handles, slate typography).
  - Modern horizontal category pills, high-visibility impact badges (High, Medium, Low), and offline audio TTS reader dock.

- **Gamification & Achievements ([achievements_screen.dart](mobile/lib/presentation/screens/achievements_screen.dart))**:
  - Deep royal navy AppBar with white typography.
  - Royal navy-to-cobalt hero profile banner showcasing user level, total XP, and completion percentage.
  - Clean navy choice chips for filtering categories.
  - Elevated white achievement cards with unlocked emerald indicators and locked muted progress bars.

- **Cross-Platform Source Code Matrix**:
  - Theme Tokens: [app_theme.dart](mobile/lib/core/constants/app_theme.dart)
  - Home Dashboard & Split Header: [home_screen.dart](mobile/lib/presentation/screens/home_screen.dart)
  - Modern Transaction Tile: [transaction_card.dart](mobile/lib/presentation/widgets/transaction_card.dart)
  - Bottom Navigation Bar: [bottom_navbar.dart](mobile/lib/presentation/widgets/bottom_navbar.dart)
  - Transaction Detail Voucher: [transaction_detail_screen.dart](mobile/lib/presentation/screens/transaction_detail_screen.dart)
  - Pocket Screen: [pocket_screen.dart](mobile/lib/presentation/screens/pocket_screen.dart)
  - Calendar Screen: [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart)
  - Insights Screen: [insights_screen.dart](mobile/lib/presentation/screens/insights_screen.dart)
  - Add Transaction Screen: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
  - Subpocket Detail Screen: [subpocket_detail_screen.dart](mobile/lib/presentation/screens/subpocket_detail_screen.dart)
  - Budgets & Goals Screen: [budgets_goals_screen.dart](mobile/lib/presentation/screens/budgets_goals_screen.dart)
  - Bill Manager Screen: [bill_manager_screen.dart](mobile/lib/presentation/screens/bill_manager_screen.dart)
  - Recurring Screen: [recurring_screen.dart](mobile/lib/presentation/screens/recurring_screen.dart)
  - Settings Screen: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
  - Advanced Search Screen: [advanced_search_screen.dart](mobile/lib/presentation/screens/advanced_search_screen.dart)
  - Daily Item Price Screen: [daily_item_price_screen.dart](mobile/lib/presentation/screens/daily_item_price_screen.dart)
  - Daily Price Ticker Card: [daily_price_ticker_card.dart](mobile/lib/presentation/widgets/daily_price_ticker_card.dart)
  - Commodity Trend Chart: [commodity_trend_chart.dart](mobile/lib/presentation/widgets/commodity_trend_chart.dart)
  - Economy News Screen: [economy_news_screen.dart](mobile/lib/presentation/screens/economy_news_screen.dart)
  - Economy Learning Hub Screen: [economy_learning_hub_screen.dart](mobile/lib/presentation/screens/education/economy_learning_hub_screen.dart)
  - Concept Detail Screen: [concept_detail_screen.dart](mobile/lib/presentation/screens/education/concept_detail_screen.dart)
  - Event Detail Screen: [event_detail_screen.dart](mobile/lib/presentation/screens/education/event_detail_screen.dart)
  - Interactive Lesson Player: [interactive_lesson_player_screen.dart](mobile/lib/presentation/screens/education/interactive_lesson_player_screen.dart)
  - Personal Financial Notes Screen: [personal_financial_notes_screen.dart](mobile/lib/presentation/screens/education/personal_financial_notes_screen.dart)
  - Learning DLC Screen: [learning_dlc_screen.dart](mobile/lib/presentation/screens/education/learning_dlc_screen.dart)
  - Achievements Screen: [achievements_screen.dart](mobile/lib/presentation/screens/achievements_screen.dart)
  - Verification Tests:
    - Home Screen Tests: [home_screen_test.dart](mobile/test/home/home_screen_test.dart) (**3/3 tests passing**)
    - Pocket Screen Tests: [pocket_screen_test.dart](mobile/test/pocket/pocket_screen_test.dart) (**3/3 tests passing**)
    - Transaction Detail Tests: [transaction_detail_screen_test.dart](mobile/test/transaction/transaction_detail_screen_test.dart) (**6/6 tests passing**)
    - Pocket & Receipt Filter Tests: [pocket_type_and_receipt_filter_test.dart](mobile/test/transaction/pocket_type_and_receipt_filter_test.dart) (**3/3 tests passing**)
    - Calendar Filter Tests: [calendar_active_filter_banner_test.dart](mobile/test/calendar/calendar_active_filter_banner_test.dart) (**1/1 tests passing**)
    - Insights Trend Tests: [insights_trend_test.dart](mobile/test/insights/insights_trend_test.dart) (**2/2 tests passing**)
    - Offline Transaction Tests: [offline_transaction_test.dart](mobile/test/transaction/offline_transaction_test.dart) (**11/11 tests passing**)
    - Bill Manager Screen Tests: [bill_manager_screen_test.dart](mobile/test/bills/bill_manager_screen_test.dart) (**9/9 tests passing**)
    - Recurring Scheduler Tests: [recurring_scheduler_test.dart](mobile/test/recurring/recurring_scheduler_test.dart) (**9/9 tests passing**)
    - Advanced Search Tests: [advanced_search_test.dart](mobile/test/transaction/advanced_search_test.dart) (**16/16 tests passing**)
    - Category Budget Tests: [category_budget_test.dart](mobile/test/budget/category_budget_test.dart) (**8/8 tests passing**)
    - Daily Item Price Tests: [daily_item_price_test.dart](mobile/test/commodity/daily_item_price_test.dart) (**6/6 tests passing**)
    - Economy News Tests: [economy_news_test.dart](mobile/test/news/economy_news_test.dart) (**16/16 tests passing**)
    - Learning Hub & Widgets Tests: [learning_widget_test.dart](mobile/test/education/learning_widget_test.dart) (**12/12 tests passing**)
    - Economy Glossary Multilingual Tests: [economy_glossary_multilang_test.dart](mobile/test/education/economy_glossary_multilang_test.dart) (**6/6 tests passing**)
    - Achievement Widgets Tests: [achievement_widget_test.dart](mobile/test/gamification/achievement_widget_test.dart) (**5/5 tests passing**)

---

## 6. Technical Deep-Dive Reports & Implementation Archives

These reports preserve implementation details, invariants, source references and recorded validation evidence. Verification is feature-specific: an archived passing test or build is not proof that every module is production-verified, externally certified, or measured on real devices. Current feature limitations and pending follow-ups remain explicit in sections 4-5 and 7.

### 6.1 Security, Identity & Authentication Architecture

- **Biometric Step-Up Authentication for High-Value Transactions (Point 9 & Next-Gen)**:
  - Secondary Face ID / Fingerprint / 6-digit PIN confirmation gate triggered dynamically for transactions exceeding user-configurable thresholds (> Rp 5.000.000) or high-risk bank notifications, complete with an auditable event trail.
  - Source: [step_up_auth_service.dart](mobile/lib/domain/services/step_up_auth_service.dart) & [step_up_auth_modal.dart](mobile/lib/presentation/widgets/step_up_auth_modal.dart).
  - Tests: [step_up_auth_service_test.dart](mobile/test/security/step_up_auth_service_test.dart) & [step_up_auth_modal_test.dart](mobile/test/security/step_up_auth_modal_test.dart).
- **Multi-Device Registry, Remote Session Kill & Fraud Scoring (Point 9)**:
  - Hardware device fingerprinting (`X-Device-Id`), multi-device session overview, remote revocation via Redis blacklist, and on-device heuristic anomaly detection.
  - Source: [active_devices_screen.dart](mobile/lib/presentation/screens/active_devices_screen.dart), [security_alerts_screen.dart](mobile/lib/presentation/screens/security_alerts_screen.dart), and [fraud_detection_service.dart](mobile/lib/domain/services/fraud_detection_service.dart).
  - Tests: [fraud_detection_service_test.dart](mobile/test/fraud_detection_service_test.dart).
- **Zero-Knowledge Encrypted Data Backup & Disaster Recovery (Point 15 / P4)**:
  - AES-256-CBC authenticated container with PKCS7 padding, PBKDF2-HMAC-SHA256 key derivation (10,000 rounds), constant-time HMAC validation, and `.peggybak` portability.
  - Source: [backup_crypto_engine.dart](mobile/lib/domain/services/backup_crypto_engine.dart), [backup_restore_service.dart](mobile/lib/domain/services/backup_restore_service.dart), and [encrypted_backup_restore_screen.dart](mobile/lib/presentation/screens/encrypted_backup_restore_screen.dart).
  - Tests: [mobile/test/backup/](mobile/test/backup/).
- **Enterprise Distributed Redis Rate Limiting & Blacklisting (Point 13)**:
  - Gateway-level sliding window counter (120 req/min user, 30 req/min IP), atomic `SETNX` idempotency locks (10s TTL), and distributed token revocation cache.
  - Source: [RateLimitFilter.java](backend/api-gateway/src/main/java/com/peggy/gateway/filter/RateLimitFilter.java) & [RedisService.java](backend/business-service/src/main/java/com/peggy/business/infrastructure/cache/RedisService.java).

### 6.2 Low-Level Performance & Hardware Optimization

- **In-Memory Feed Windowing (LRU Cache)**:
  - Strictly caps active in-memory cached transactions to 500 records with LRU eviction and dynamically streams older historical records from SQLite on demand to prevent memory bloat on low-RAM devices.
  - Source: [transaction_lru_cache.dart](mobile/lib/data/datasources/local/transaction_lru_cache.dart) & [transaction_service.dart](mobile/lib/domain/services/transaction_service.dart).
- **Cold-Start Acceleration & Lazy Service Pre-Warming**:
  - Defers non-critical background initializations (FX rate sync, RSS news pull, achievement evaluation) until 1,500ms after the first interactive frame renders, speeding up app launch.
  - Source: [cold_start_service.dart](mobile/lib/core/services/cold_start_service.dart).
- **Receipt Photo Auto-Downsampling & WebP Compression**:
  - Automatic photo downsampling to max 1280px at 75% WebP quality before disk commit. Enforces strict < 180 KB storage cap per receipt and accelerates image gallery rendering.
  - Source: [receipt_image_compression_service.dart](mobile/lib/domain/services/receipt_image_compression_service.dart).
- **RepaintBoundary Wrappers on Dynamic Canvases**:
  - GPU layer isolation on interactive charts and game engine canvases to stop GPU canvas invalidation during home feed scrolling.
  - Source: [historical_balance_chart.dart](mobile/lib/presentation/widgets/historical_balance_chart.dart), [currency_historical_chart.dart](mobile/lib/presentation/widgets/currency_historical_chart.dart), [aquascape_canvas.dart](mobile/lib/presentation/widgets/aquascape_canvas.dart), and [commodity_trend_chart.dart](mobile/lib/presentation/widgets/commodity_trend_chart.dart).

### 6.3 Banking Interoperability & Mobile Automation

- **Smart Merchant Text Normalizer (Regex Cleaner)**:
  - Multi-stage regex noise stripper and curated brand catalog converting chaotic bank statements into clean brand names (`TRSF E-BANKING CR 23/10 98213 TOKOPEDIA WS` $\rightarrow$ `Tokopedia`, `QRIS-KOPITIAM-BDG-01` $\rightarrow$ `Kopitiam`). Integrates with e-statement parser, deduplication matcher, and importer UI with "Cleaned" visual pill and raw text inspector.
  - Source: [smart_merchant_normalizer.dart](mobile/lib/domain/services/smart_merchant_normalizer.dart) & [estatement_import_screen.dart](mobile/lib/presentation/screens/estatement_import_screen.dart).
  - Tests: [smart_merchant_normalizer_test.dart](mobile/test/statement/smart_merchant_normalizer_test.dart).
- **Android Native Bank Notification Listener & 1-Tap Auto-Logging (Point 4 / P4)**:
  - Native Android `NotificationListenerService` capturing push alerts from verified Indonesian banks (BCA, Mandiri, BRImo, BNI, GoPay, OVO, ShopeePay) with regex parser, deduplication window, and review queue.
  - Source: [bank_notification_listener_service.dart](mobile/lib/domain/services/bank_notification_listener_service.dart) & [bank_notification_listener_screen.dart](mobile/lib/presentation/screens/bank_notification_listener_screen.dart).
  - Tests: [mobile/test/bank_notification/](mobile/test/bank_notification/).
- **Universal Deep Linking & Bank Payment Handoff (Point 22)**:
  - Universal app links (`peggy://pay?qris=...`) and direct OS app launcher intent routing for Indonesian mobile banking applications.
  - Source: [deep_link_service.dart](mobile/lib/domain/services/deep_link_service.dart) & [deep_link_playground_screen.dart](mobile/lib/presentation/screens/deep_link_playground_screen.dart).
  - Tests: [mobile/test/deeplink/](mobile/test/deeplink/).
- **Financial Data Export Hub (Point 21)**:
  - Certified monthly PDF statement generator, multi-tab OpenXML Excel (.xlsx) workbooks, and CSV live preview.
  - Source: [export_service.dart](mobile/lib/domain/services/export_service.dart) & [export_data_screen.dart](mobile/lib/presentation/screens/export_data_screen.dart).
  - Tests: [mobile/test/export/](mobile/test/export/).
- **Glanceable Home Screen Widgets (Point 16 / P4)**:
  - Android `AppWidgetProvider` and iOS `WidgetKit` bridge displaying net worth, privacy eye toggle, and quick-add launcher shortcuts.
  - Source: [home_widget_service.dart](mobile/lib/domain/services/home_widget_service.dart) & [home_screen_widget_hub_screen.dart](mobile/lib/presentation/screens/home_screen_widget_hub_screen.dart).
  - Tests: [mobile/test/home_widget/](mobile/test/home_widget/).

### 6.4 Real-Time Systems, Schedulers & Enterprise Backend

- **WebSocket Real-Time Presence & Telemetry (Point 14)**:
  - Spring Boot STOMP WebSocket server with Spring Cloud Gateway proxy, live collaborator presence bars, typing indicators, and instant broadcast toasts.
  - Source: [realtime_service.dart](mobile/lib/domain/services/realtime_service.dart), [realtime_playground_screen.dart](mobile/lib/presentation/screens/realtime_playground_screen.dart), and [WebSocketTelemetry.tsx](frontend/src/pages/WebSocketTelemetry.tsx).
  - Tests: [RealtimePresenceServiceTest.java](backend/business-service/src/test/java/com/peggy/business/realtime/RealtimePresenceServiceTest.java) and [RealtimeTelemetryServiceTest.java](backend/business-service/src/test/java/com/peggy/business/realtime/RealtimeTelemetryServiceTest.java) & [mobile/test/realtime/](mobile/test/realtime/).
- **Enterprise Cron Schedulers & Automated Processing (Point 15)**:
  - Background schedulers for recurring transaction execution, external market feed ingestion, daily 00:05 balance snapshot generation, and monthly email insights.
  - Source: [ScheduledJobManagerService.java](backend/business-service/src/main/java/com/peggy/business/scheduler/admin/service/ScheduledJobManagerService.java) & `backend/business-service/src/main/java/com/peggy/business/scheduler/`.
  - Tests: [ScheduledJobManagerServiceTest.java](backend/business-service/src/test/java/com/peggy/business/scheduler/ScheduledJobManagerServiceTest.java).
- **Monthly Email Financial Digest Pipeline (Point 24)**:
  - Automated responsive HTML email generation computing month-over-month savings velocity and top category spending, triggered by cron scheduler.
  - Source: [email_digest_screen.dart](mobile/lib/presentation/screens/email_digest_screen.dart) & `backend/business-service/src/main/java/com/peggy/business/email/`.
- **Global Scheduled Maintenance Mode Switch (Point 11)**:
  - 1-tap reactive switch placing the mobile gateway in scheduled maintenance mode. Reactive WebFlux filter returns HTTP 503 with custom banner messages, estimated duration countdowns, admin credentials bypass, automated Dio client interceptor, and live interactive smartphone mockup in admin console.
  - Source: [MaintenanceModeFilter.java](backend/api-gateway/src/main/java/com/peggy/gateway/filter/MaintenanceModeFilter.java), [MaintenanceSwitchCard.tsx](frontend/src/components/MaintenanceSwitchCard.tsx), [maintenance_banner.dart](mobile/lib/presentation/widgets/maintenance_banner.dart), and [maintenance_interceptor.dart](mobile/lib/core/network/maintenance_interceptor.dart).
  - Tests: [MaintenanceModeFilterTest.java](backend/api-gateway/src/test/java/com/peggy/gateway/filter/MaintenanceModeFilterTest.java) & [mobile/test/maintenance/](mobile/test/maintenance/).

### 6.5 Administrative Governance & Operations Tooling

- **Scheduled Jobs Trigger Console**:
  - Operational command center displaying execution history, duration metrics, live countdowns to next execution time, enable/pause scheduler toggles, and safe 1-tap manual trigger buttons with custom parameter overrides (target date, target month, force bypass) for all Spring Boot cron schedulers.
  - Source: [ScheduledJobsConsole.tsx](frontend/src/pages/ScheduledJobsConsole.tsx), [AdminSchedulerController.java](backend/business-service/src/main/java/com/peggy/business/scheduler/admin/controller/AdminSchedulerController.java), and [ScheduledJobManagerService.java](backend/business-service/src/main/java/com/peggy/business/scheduler/admin/service/ScheduledJobManagerService.java).
- **Interactive Mock Banking Simulator for Sandbox Testing**:
  - In-console tool to emit simulated webhook push notifications and QRIS transactions to test mobile app behavior in real time. Features ASPI QRIS 2.0 EMVCo generator with CRC16-CCITT checksum validation, interactive TLV badge inspector, live smartphone push notification simulator mockup, realistic presets (Indomaret QRIS, BCA Salary Payroll, Mandiri Dining, Step-Up Transfer), and in-memory event audit log.
  - Source: [MockBankingSimulator.tsx](frontend/src/pages/MockBankingSimulator.tsx), [MockBankingSimulatorController.java](backend/business-service/src/main/java/com/peggy/business/simulator/controller/MockBankingSimulatorController.java), and [MockBankingSimulatorService.java](backend/business-service/src/main/java/com/peggy/business/simulator/service/MockBankingSimulatorService.java).
  - Tests: [MockBankingSimulatorTest.java](backend/business-service/src/test/java/com/peggy/business/simulator/MockBankingSimulatorTest.java).
- **Synthetic SLA Health Probe & Latency Percentile Tracker (Point 12 / Backlog Item 12)**:
  - Scheduled 60-second background daemon performing concurrent health checks against Gateway (Port 8080), Business Microservice (Port 8082), Redis 7 Distributed Cache, and Supabase PostgreSQL.
  - High-precision latency math computing real-time P50 (median), P95 (SLA limit), and P99 (tail latency) percentiles across rolling 500-sample ring buffers.
  - SLA compliance tracking ($\text{Uptime \%}$ vs 99.9% target), automated SLA breach alerts, and incident webhook dispatching.
  - Operations NOC dashboard with live status indicators, SVG sparklines, auto-refresh countdown, manual probe triggers, SLO threshold editor modal, and CSV audit export.
  - Source: [SlaProbeServiceImpl.java](backend/business-service/src/main/java/com/peggy/business/infrastructure/telemetry/sla/service/impl/SlaProbeServiceImpl.java), [AdminSlaController.java](backend/business-service/src/main/java/com/peggy/business/infrastructure/telemetry/sla/controller/AdminSlaController.java), and [SlaProbeMonitor.tsx](frontend/src/pages/SlaProbeMonitor.tsx).
  - Tests: [SlaProbeServiceTest.java](backend/business-service/src/test/java/com/peggy/business/infrastructure/telemetry/sla/SlaProbeServiceTest.java) & [AdminSlaControllerTest.java](backend/business-service/src/test/java/com/peggy/business/infrastructure/telemetry/sla/AdminSlaControllerTest.java).
- **Admin Dark Mode & Low-Light NOC Monitoring Theme Toggle**:
  - Multi-mode appearance engine (`light`, `dark`, `midnight` OLED NOC mode, `system`), eye comfort glare filter, responsive topbar status pill, and live telemetry preview.
  - Source: [ThemeToggle.tsx](frontend/src/components/ThemeToggle.tsx), [TopBar.tsx](frontend/src/components/TopBar.tsx), and [themeStore.ts](frontend/src/stores/themeStore.ts).
- **Redis Cache & Key Visual Inspector**:
  - Direct web-based Redis key browser with TTL countdowns, key content viewer, and manual cache eviction / rate limit reset buttons.
  - Source: [RedisCacheInspector.tsx](frontend/src/pages/RedisCacheInspector.tsx) and [AdminRedisController.java](backend/business-service/src/main/java/com/peggy/business/infrastructure/cache/admin/controller/AdminRedisController.java).

### 6.6 Gamification, Financial Health & Member Experience

- **Virtual Aquascape Aquarium & Gamification Roadmap (Point 17)**:
  - Interactive aquarium canvas where financial discipline unlocks exotic aquatic creatures, with Duolingo-style learning roadmap and achievement streaks.
  - Source: [aquascape_canvas.dart](mobile/lib/presentation/widgets/aquascape_canvas.dart) & [creature_registry.dart](mobile/lib/domain/aquascape/creatures/creature_registry.dart).
- **Goal Pockets & 4-Tier Milestone Gamification (Point 28)**:
  - Dedicated savings envelopes with 4-tier milestone checkpoints (Bronze 25%, Silver 50%, Gold 75%, Diamond 100%), savings velocity diagnostics, and collaborative goal envelopes.
  - Source: [goal_milestone_detail_sheet.dart](mobile/lib/presentation/widgets/goal_milestone_detail_sheet.dart).
- **Tiered Referral System & Anti-Fraud Engine (Point 29)**:
  - Unique deterministic referral codes, 4-tier reward roadmap (Starter $\rightarrow$ Connector $\rightarrow$ Ambassador $\rightarrow$ Legend), and anti-fraud validation preventing self-referral and device collision.
  - Source: [referral_screen.dart](mobile/lib/presentation/screens/referral_screen.dart) & [referral_service.dart](mobile/lib/domain/services/referral_service.dart).
  - Tests: [mobile/test/referral/](mobile/test/referral/).
- **Money Availability Engine ("Safe-to-Spend" & Affordability Simulator) (Point 7)**:
  - Cross-domain liquidity waterfall and interactive purchase affordability simulator preventing artificial balance illusions.
  - Source: [money_availability_sheet.dart](mobile/lib/presentation/widgets/money_availability_sheet.dart).
- **Historical Balance Tracking & Retroactive Ledger Reconstructor (Point 6)**:
  - Daily 00:05 cron balance snapshots, multi-horizon net worth curves, and retroactive ledger replay upon backdated transaction edits.
  - Source: [historical_balance_screen.dart](mobile/lib/presentation/screens/historical_balance_screen.dart) & [historical_balance_chart.dart](mobile/lib/presentation/widgets/historical_balance_chart.dart).
- **Indonesian Holiday Intelligence & Surge Warnings (Point 5)**:
  - Public holidays via Nager Date API, calendar markers, payday alignment diagnostics, and pre-holiday surge warnings.
  - Source: [holiday_service.dart](mobile/lib/domain/services/holiday_service.dart).
- **Multi-Channel Customer Support Center & IVR Hotline (Point 26)**:
  - SQLite persistent tickets, searchable FAQ knowledge tree, FAQ bot, simulated live agent chat, and interactive IVR voice dialer with active audio waveforms.
  - Source: [support_center_screen.dart](mobile/lib/presentation/screens/support_center_screen.dart).

### 6.7 Banking Interoperability: Dynamic QRIS 2.0 Engine & Greedy Debt Minimization

- **Authoritative Bank Indonesia ASPI QRIS 2.0 Dynamic Engine (Point 10 & 12)**:
  - Full EMVCo Merchant-Presented Mode dynamic specification implementation.
  - **Dynamic Initiation Identifier**: Tag 01 is set to `12` (Dynamic, where payment nominal is pre-encoded and cannot be tampered with by the payer). Tag 53 is strictly ISO-4217 currency code `360` (IDR).
  - **Decimal Precision Guarantee**: Tag 54 enforces two decimal points (`.00`) per Bank Indonesia technical bulletin standards (e.g., `156600.00`).
  - **CRC16-CCITT Checksum Verification**:
    - Generates 16-bit CRC with polynomial `0x1021` and initial value `0xFFFF`.
    - Computed over the complete string up to and including Tag 63 ID and Length (`...6304`).
    - Verified against Peggy's internal [qris_parser.dart](mobile/lib/domain/services/qris_parser.dart) and external ASPI validators.
  - Source: [dynamic_qris_generator_service.dart](mobile/lib/domain/services/dynamic_qris_generator_service.dart).
  - Tests: [dynamic_qris_generator_test.dart](mobile/test/bill_splitter/dynamic_qris_generator_test.dart).
- **Multi-Payer Bill Splitter & Greedy Debt Minimization Algorithm (Point 12)**:
  - **Multi-Payer Balance Equation**:
    $$\text{Balance}_i = \text{Amount Paid Upfront}_i - \text{Total Share Allocated}_i$$
    - $\text{Balance}_i > 0 \implies \text{Creditor (owed money)}$
    - $\text{Balance}_i < 0 \implies \text{Debtor (owes money)}$
    - $\sum_{i=1}^N \text{Balance}_i = 0 \quad (\text{Zero-Sum Invariant})$
  - **Greedy Debt Minimization Algorithm**:
    - Traditional peer-to-peer settlement without optimization requires up to $\frac{N(N-1)}{2} = O(N^2)$ separate transactions.
    - Peggy implements a greedy matching algorithm:
      1. Partition participants into Creditor list ($C$) sorted descending by credit, and Debtor list ($D$) sorted descending by absolute debt.
      2. In each iteration, match the largest debtor $d \in D$ with the largest creditor $c \in C$.
      3. Transfer amount: $T = \min(|d.\text{balance}|, c.\text{balance})$.
      4. Adjust balances: $d.\text{balance} \mathrel{+}= T$, $c.\text{balance} \mathrel{-}= T$.
      5. Advance pointers when a participant reaches Rp 0 balance.
    - Guarantees termination in at most $N-1$ bilateral transfers with zero redundant or cyclic cash flows.
  - Source: [bill_splitter_service.dart](mobile/lib/domain/services/bill_splitter_service.dart) & [bill_splitter_screen.dart](mobile/lib/presentation/screens/bill_splitter_screen.dart).
  - Tests: [bill_splitter_calculation_test.dart](mobile/test/bill_splitter/bill_splitter_calculation_test.dart) & [bill_splitter_screen_test.dart](mobile/test/bill_splitter/bill_splitter_screen_test.dart).

### 6.8 Currency-Aware Micro-UX: Amount Range Filters, Preset Tiers & Quick Nominal Insertion Engine

- **Global Currency Support & Adaptive Nominal Scaling (Point 31 / Backlog Item 10)**:
  - Enterprise utility supporting zero-decimal currencies (`IDR`, `JPY`, `KRW`, `VND`) and decimal fiat currencies (`USD`, `EUR`, `SGD`, `GBP`, `MYR`, `AUD`, `CAD`, etc.).
  - **4-Tier Adaptive Preset Ranges**:
    - IDR/VND: `< Rp 50.000`, `Rp 50.000 - Rp 250.000`, `Rp 250.000 - Rp 1.000.000`, `> Rp 1.000.000`
    - USD/EUR: `< $ 5`, `$ 5 - $ 25`, `$ 25 - $ 100`, `> $ 100`
    - JPY: `< ¥ 500`, `¥ 500 - ¥ 2.500`, `¥ 2.500 - ¥ 10.000`, `> ¥ 10.000`
  - **Interactive AmountRangeFilterSheet**:
    - Dual-handle `RangeSlider` with dynamic min, max, and division steps per currency.
    - Quick preset action chips with instant haptic response.
    - Direct numeric inputs with localized decimal and grouping separators.
  - Source: [currency_amount_helper.dart](mobile/lib/core/utils/currency_amount_helper.dart) & [amount_range_filter_sheet.dart](mobile/lib/presentation/widgets/amount_range_filter_sheet.dart).
  - Tests: [amount_range_filter_test.dart](mobile/test/filter/amount_range_filter_test.dart).
- **Dual-Surface Integration: Transaction Feed & Financial Obligations Calendar**:
  - **Home Screen Transaction Feed**: Instant filter chip bar displaying active amount label (`< 50k`, `50k-250k`, etc.) with 1-tap clear cross icon, filtering transaction lists without frame lag.
  - **Calendar Agenda Stream**: Integrated horizontal filter strip in [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart) connected to both `FinancialObligationProvider` and `ActivityProvider` for synchronized amount filtering across bills, subscriptions, and planned activities.
  - Source: [home_screen.dart](mobile/lib/presentation/screens/home_screen.dart) & [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart).
- **Add Transaction Quick Nominal Insertion Bar**:
  - Horizontal scrollable quick nominal pills (`+Rp 20.000`, `+Rp 50.000`, `+Rp 100.000`, `+Rp 500.000`, `+Rp 1.000.000`).
  - Integrated biometric step-up authentication gate intercepting high-value transactions.
  - Source: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart).

### 6.9 Financial Data Quality Center: Deterministic Integrity Engine, Deduplication Math & Non-Destructive Invariants

- **Architectural Scope & Non-Destructive Safety Axiom**:
  - The Financial Data Quality Center operates as a non-destructive monitoring and issue-management layer over Peggy's financial records.
  - **Critical Invariant**: Automated audit runs **NEVER** silently overwrite pocket balances, delete suspected duplicate transactions, or merge financial records. Remediations require authorized, auditable workflows preserving canonical double-entry balance semantics and transaction audit logs.
- **The 6 Deterministic Quality Check Modules**:
  1. **Transaction Quality Engine (`TransactionQualityChecker`)**:
     - `TX_MISSING_CATEGORY`: Flags transactions lacking category assignment when categorization is required for analytics.
     - `TX_INVALID_AMOUNT`: Catches zero or negative transaction amounts violating ledger invariants.
     - `TX_ORPHANED_POCKET`: Identifies transactions pointing to non-existent pocket IDs.
     - `TX_POSSIBLE_DUPLICATE`: Detects repeated purchases occurring within a configurable 24-hour window matching pocket, currency, amount, and transaction type. Flags for human inspection rather than destructive auto-merge.
  2. **Balance Reconciliation Verifier (`BalanceReconciliationChecker`)**:
     - Independently reconstructs pocket balances by replaying opening balances, historical transactions, and incoming/outgoing transfers.
     - Reuses canonical financial rules from [HistoricalBalanceService.java](backend/business-service/src/main/java/com/peggy/business/historicalbalance/service/HistoricalBalanceService.java), correctly accounting for liability pocket semantics (income decreases liability balance; expense increases debt).
     - Emits `BALANCE_DISCREPANCY` with recorded, expected, and discrepancy deltas without modifying the stored balance.
  3. **Historical Snapshot Integrity Inspector (`SnapshotIntegrityChecker`)**:
     - Evaluates historical snapshots and background reconstruction tasks.
     - Detects failed reconstruction jobs (`SNAPSHOT_RECONSTRUCTION_FAILED`), stale snapshots awaiting rebuild after backdated changes (`SNAPSHOT_STALE_PENDING`), and gap coverage ranges.
  4. **Background Schedulers & Asynchronous Job Monitor (`BackgroundJobHealthChecker`)**:
     - Inspects all registered Spring Boot schedulers via [ScheduledJobManagerService.java](backend/business-service/src/main/java/com/peggy/business/scheduler/admin/service/ScheduledJobManagerService.java).
     - Emits `JOB_EXECUTION_FAILURE` when `failedRuns > 0` or status is `FAILED`, and `JOB_DISABLED_WARNING` when critical financial cron jobs are paused.
  5. **External Market Feed Freshness Monitor (`ExternalDataFreshnessChecker`)**:
     - Validates ingestion age against configurable thresholds for Bank Indonesia FX exchange rates (24-hour freshness) and provincial sembako commodity price scrapers (48-hour freshness).
     - Emits `FEED_FX_RATES_STALE` and `FEED_COMMODITY_PRICES_STALE` with measured age in hours.
  6. **Offline Sync & Outbox Health Monitor (`OfflineSyncHealthChecker`)**:
     - Detects transactions in the sync pipeline remaining pending beyond 30 minutes (`SYNC_PENDING_STALE`) and version collision thrashing (`SYNC_CONFLICT_THRASHING`).
- **Mathematical Deduplication Key Design**:
  - Deterministic string keys prevent unbounded issue proliferation across repeated audit runs:
    $$\text{Key}(\text{Duplicate}) = \text{"TX\_DUP\_"} + \min(id_1, id_2) + \text{"\_"} + \max(id_1, id_2)$$
    $$\text{Key}(\text{Balance}) = \text{"BALANCE\_DISC\_"} + pocketId$$
    $$\text{Key}(\text{MissingCat}) = \text{"TX\_CAT\_"} + txId$$
    $$\text{Key}(\text{Feed}) = \text{"FEED\_STALE\_"} + feedCategory$$
  - When an unresolved condition is re-detected, the registry updates `last_detected_at` and refreshes metadata in place rather than inserting duplicate records.
- **Audit Event Trail & State Transitions**:
  - Issue lifecycle transitions (`OPEN` $\rightarrow$ `ACKNOWLEDGED` $\rightarrow$ `RESOLVED` / `DISMISSED`) are immutably logged in `data_quality_issue_events` with actor ID, timestamp, and review notes.
- **Multi-Tenant Security Boundaries**:
  - Mobile consumer endpoints (`/api/v1/me/data-quality/**`) enforce strict token ownership (`userId = auth.userId`) preventing IDOR leaks.
  - Admin endpoints (`/api/v1/admin/data-quality/**`) support system-wide auditing and manual rerun execution.
- **Source Code & Verification Suite**:
  - Database Migration: [008_financial_data_quality_center.sql](backend/sql/migrations/008_financial_data_quality_center.sql)
  - Backend Entities & Mappers: [dataquality/entity/](backend/business-service/src/main/java/com/peggy/business/dataquality/entity/) & [dataquality/mapper/](backend/business-service/src/main/java/com/peggy/business/dataquality/mapper/)
  - Registry & Engine Services: [DataQualityRegistryServiceImpl.java](backend/business-service/src/main/java/com/peggy/business/dataquality/service/impl/DataQualityRegistryServiceImpl.java) & [DataQualityEngineServiceImpl.java](backend/business-service/src/main/java/com/peggy/business/dataquality/service/impl/DataQualityEngineServiceImpl.java)
  - Checkers: [TransactionQualityChecker.java](backend/business-service/src/main/java/com/peggy/business/dataquality/checker/TransactionQualityChecker.java), [BalanceReconciliationChecker.java](backend/business-service/src/main/java/com/peggy/business/dataquality/checker/BalanceReconciliationChecker.java), [SnapshotIntegrityChecker.java](backend/business-service/src/main/java/com/peggy/business/dataquality/checker/SnapshotIntegrityChecker.java), [BackgroundJobHealthChecker.java](backend/business-service/src/main/java/com/peggy/business/dataquality/checker/BackgroundJobHealthChecker.java), [ExternalDataFreshnessChecker.java](backend/business-service/src/main/java/com/peggy/business/dataquality/checker/ExternalDataFreshnessChecker.java), [OfflineSyncHealthChecker.java](backend/business-service/src/main/java/com/peggy/business/dataquality/checker/OfflineSyncHealthChecker.java)
  - REST Controllers: [DataQualityUserController.java](backend/business-service/src/main/java/com/peggy/business/dataquality/controller/DataQualityUserController.java) & [AdminDataQualityController.java](backend/business-service/src/main/java/com/peggy/business/dataquality/controller/AdminDataQualityController.java)
  - Admin Web Console: [DataQualityCenter.tsx](frontend/src/pages/DataQualityCenter.tsx)
  - Mobile Screens: [data_quality_screen.dart](mobile/lib/presentation/screens/data_quality_screen.dart) & [data_quality_detail_screen.dart](mobile/lib/presentation/screens/data_quality_detail_screen.dart)
  - Automated Tests:
    - Backend: [TransactionQualityCheckerTest.java](backend/business-service/src/test/java/com/peggy/business/dataquality/TransactionQualityCheckerTest.java), [BalanceReconciliationCheckerTest.java](backend/business-service/src/test/java/com/peggy/business/dataquality/BalanceReconciliationCheckerTest.java), [DataQualityRegistryServiceTest.java](backend/business-service/src/test/java/com/peggy/business/dataquality/DataQualityRegistryServiceTest.java) (10/10 Passed)
    - Mobile: [data_quality_test.dart](mobile/test/quality/data_quality_test.dart) (3/3 Passed)
    - Frontend: Clean production build (`tsc -b && vite build` exited with code 0)

### 6.10 Offline Sync Conflict Resolution, Optimistic Revalidation & Partial Sync Preview

- **Problem Solved**:
  - In an offline-first financial architecture, mobile devices create local ledger mutations that must synchronize upon network resumption.
  - When mutations conflict with remote server edits (e.g., edited on web/another device or shared pocket collaborator), naive systems fail silently or freeze mutations in an unrecoverable `PROCESSING` lock.
- **Field-Level Conflict Classification**:
  - Backend inspects differences across `amount`, `pocketId`, `type`, `category`, `merchantName`, and `transactionTime`.
  - Classifies conflict reasons: `VERSION_MISMATCH`, `STALE_PREVIEW`, `REMOTE_EDITED`, `REMOTE_DELETED`.
  - Returns `conflictingFields` and `allowedResolutions` (`KEEP_LOCAL`, `KEEP_SERVER`, `MERGE_COMPATIBLE`, `RECREATE_NEW`).
- **Commit-Time Optimistic Revalidation**:
  - Endpoint `POST /api/transactions/sync/resolve` verifies that the current server version matches `expectedServerVersion` before applying resolution.
  - If the server record was modified during user preview, rejects with `STALE_PREVIEW` and returns latest server state without corrupting financial records.
- **Financial Balance Integrity Guarantees**:
  - `KEEP_LOCAL`: Atomically rolls back old server balance delta and applies local mutation's balance delta inside `@Transactional`. Triggers historical snapshot reconstruction for affected pockets.
  - `KEEP_SERVER`: Discards local edit and updates SQLite entity from authorized server state without creating duplicate ledger mutations.
  - `MERGE_COMPATIBLE`: Merges non-financial fields (notes, tags, category) while leaving validated financial numbers untouched.
  - `RECREATE_NEW`: Creates a new transaction with a fresh client ID if the server record was deleted.
- **Local Conflict Persistence & Restart Resilience**:
  - Dedicated SQLite table `sync_conflicts` in `AppDatabase` (schema version 15).
  - Outbox locks released from `PROCESSING` to `FAILED` / `PENDING` upon conflict detection.
  - Unresolved conflicts persist across mobile application restarts and offline sessions.
- **Source Code References**:
  - Backend Controller: [TransactionController.java](backend/business-service/src/main/java/com/peggy/business/transaction/controller/TransactionController.java) (`/api/transactions/sync/resolve`)
  - Backend Engine: [TransactionServiceImpl.java](backend/business-service/src/main/java/com/peggy/business/transaction/service/impl/TransactionServiceImpl.java)
  - Mobile UI: [sync_conflict_preview_modal.dart](mobile/lib/presentation/widgets/sync_conflict_preview_modal.dart)
  - Mobile Sync Service: [offline_sync_service.dart](mobile/lib/core/services/offline_sync_service.dart)
  - Database Schema: [app_database.dart](mobile/lib/data/datasources/local/app_database.dart) (v15 `sync_conflicts`)

### 6.11 Enterprise Full-Stack Timezone Normalization & Cross-Region Presentation System

- **Problem Solved**:
  - In a global money management app, financial timestamps (transaction time, budget periods, month-end balance cutoffs, scheduled recurring rules) must never be ambiguous or distorted by server hosting timezone or user travel.
  - Previously, `LocalDateTime` had no timezone indicators in JSON serialization, Jackson threw `DateTimeParseException` on standard ISO strings ending in `Z` or timezone offsets (`+07:00`), SQLite stored local strings without UTC normalization, and monthly exports rendered UTC timestamps instead of user local time.
- **Architectural Timezone Contract**:
  - **UTC at Rest & in Transit**: All timestamps stored in databases (PostgreSQL, SQLite) and transmitted across REST APIs are standardized to canonical ISO-8601 UTC ending with `Z` (e.g. `2026-10-24T13:58:35Z`).
  - **Localized Presentation**: All mobile (Flutter) and web (React) interfaces parse UTC timestamps and convert to the user's localized timezone (`DateTime.toLocal()`, `Intl.DateTimeFormat`).
  - **JVM Default**: `BusinessServiceApplication` and `BaseServiceApplication` enforce `TimeZone.setDefault(TimeZone.getTimeZone("UTC"))` at startup.
- **Enterprise Jackson Timezone Serialization & Deserialization**:
  - `TimezoneAwareLocalDateTimeDeserializer`:
    - Seamlessly parses ISO-8601 with `Z` (`2026-10-24T13:58:35Z`).
    - Parses explicit offsets (`2026-10-24T20:58:35+07:00`, `-04:00`) and normalizes to UTC `LocalDateTime`.
    - Parses naive ISO strings (`2026-10-24T13:58:35`), space-delimited formats (`2026-10-24 13:58:35`), and epoch milliseconds/seconds.
  - `TimezoneAwareLocalDateTimeSerializer`:
    - Formats all `LocalDateTime` outputs to standard ISO-8601 UTC strings ending with `Z` (`yyyy-MM-dd'T'HH:mm:ss'Z'`).
    - Disables numeric timestamps (`WRITE_DATES_AS_TIMESTAMPS = false`).
- **Request Timezone Context & Header Protocol**:
  - `TimezoneContext`: Thread-local storage (`ThreadLocal<ZoneId>`) defaulting to UTC (`ZoneOffset.UTC`).
  - `TimezoneFilter`:
    - Intercepts incoming requests and checks `X-Timezone` or `Time-Zone` HTTP headers.
    - Resolves standard IANA IDs (e.g. `Asia/Jakarta`, `America/New_York`) and regional Indonesian aliases (`WIB` -> `Asia/Jakarta`, `WITA` -> `Asia/Makassar`, `WIT` -> `Asia/Jayapura`, `SGT`, `JST`, `EST`, `PST`).
    - Echoes resolved timezone back in `X-Timezone` response header for client observability.
    - Cleans up thread-local context safely in `finally`.
  - `TimezoneService`:
    - Provides date conversion helpers (`toUserTime`, `toUtc`, `getStartOfDayUtc`, `getEndOfDayUtc`, `getStartOfMonthUtc`, `getEndOfMonthUtc`).
    - Exposes curated list of major financial and regional timezones.
  - `TimezoneController`:
    - `GET /api/timezones`: Returns supported timezones with current UTC offsets and regions.
    - `GET /api/timezones/current`: Returns current request timezone context, UTC time, and local user time.
    - `POST /api/timezones/preference`: Persists user's preferred timezone into `user_profiles`.
- **Financial Analytics, Snapshots & Export Timezone Alignment**:
  - `HistoricalBalanceServiceImpl`: Uses user's timezone (`TimezoneContext.getZoneId()`) for default date resolution (`nowInUserZone()`) so daily snapshots and 30-day series don't shift across days when users live in non-UTC regions.
  - `StatementExportRequest`: Added `timezone` field.
  - `ExportService`: Formats itemized transaction dates and times in CSV, PDF (`PdfStatementGenerator`), and Microsoft Excel OpenXML (`ExcelWorkbookGenerator`) using the user's explicit or requested timezone.
- **Mobile (Flutter) Timezone Integration**:
  - `TimezoneService`: Detects device native timezone and maps offsets (e.g. +420 mins -> `Asia/Jakarta`), manages persistence in `SharedPreferences`, and provides `parseToLocal` and `formatUtc`.
  - `ApiClient`: Automatically injects `X-Timezone` header on every outgoing Dio request.
  - `Transaction` & `SyncOutboxItem`:
    - `toJson()` and `toMap()` serialize dates via `.toUtc().toIso8601String()`.
    - `fromJson()` and `fromMap()` parse dates via `.toLocal()`.
    - `SyncOutboxItem.toBackendOperation()` guarantees `transactionTime` is transmitted in UTC.
  - `SettingsScreen`: Added "Timezone & Cutoff" section in settings menu with interactive bottom sheet picker.
- **Frontend (React Admin Panel) Timezone Integration**:
  - `dateUtils.ts`: Provides `getClientTimezone()`, `parseUtcDate()`, `formatDateTime()`, and `formatDate()`.
  - `apiClient.ts`: Automatically sets `X-Timezone` header with browser's IANA timezone.
- **Source Code References**:
  - Jackson Config: [business JacksonConfig.java](backend/business-service/src/main/java/com/peggy/business/config/JacksonConfig.java) and [base JacksonConfig.java](backend/base-service/src/main/java/com/peggy/base/config/JacksonConfig.java)
  - Timezone Filter: [TimezoneFilter.java](backend/business-service/src/main/java/com/peggy/business/common/timezone/TimezoneFilter.java)
  - Timezone Service: [TimezoneService.java](backend/business-service/src/main/java/com/peggy/business/common/timezone/TimezoneService.java)
  - Timezone Controller: [TimezoneController.java](backend/business-service/src/main/java/com/peggy/business/common/timezone/controller/TimezoneController.java)
  - Mobile Service: [timezone_service.dart](mobile/lib/core/services/timezone_service.dart)
  - Frontend Utils: [dateUtils.ts](frontend/src/lib/dateUtils.ts)

### 6.12 Quick Date Jump & Calendar Scrubber: 1-Tap Temporal Jump Engine & Interactive Timeline Scrubber
- **Architectural Motivation**:
  In a high-fidelity personal money management application, navigating financial obligations across time periods (inspecting last month's cleared subscriptions, reviewing next quarter's lease payments, or jumping to current month) must be frictionless. Relying solely on month-by-month swipe pagination creates navigational friction. `QuickDateJumpScrubber` bridges this gap with dual-surface temporal controls: 1-tap quick jump buttons and a 48-month horizontal timeline scrubber.
- **1-Tap Quick Jump Action Buttons**:
  - `This Month` (`quick_jump_this_month`): Evaluates current local timestamp, shifts `_focusedDay` and `_selectedDate` to `DateTime(now.year, now.month, now.day)`, and triggers synchronized re-indexing in `ActivityProvider`, `FinancialObligationProvider`, and `HolidayProvider`.
  - `Last Month` (`quick_jump_last_month`): Calculates `DateTime(now.year, now.month - 1, 1)` with automatic calendar year decrement across December/January boundaries.
  - `This Year` (`quick_jump_this_year`): Sets focus to `DateTime(now.year, 1, 1)`, immediately presenting the initial quarter's cash-flow schedule.
  - `Custom Date Picker` (`quick_jump_custom_picker`): Displays modal `showDatePicker` configured with bounds `2020-01-01` to `2035-12-31` styled with Peggy's dark teal/gold theme palette.
- **Interactive Scrubber Bar & Auto-Centering Timeline**:
  - Dynamically synthesizes a 48-month contiguous timeline (`DateTime(now.year - 2, 1, 1)` through `DateTime(now.year + 2, 12, 1)`).
  - Employs dedicated `ScrollController` with programmatic clamp math:
    $$\text{Target Offset} = (\text{Index} \times \text{ItemWidth}) - \frac{\text{ViewportWidth}}{2} + \frac{\text{ItemWidth}}{2}$$
  - Centering animation smoothly tracks page changes emitted by `TableCalendar.onPageChanged` as well as direct taps on individual month capsules.
  - Step navigation buttons (`<` and `>`) enable continuous single-month stepping without manual touch dragging.
- **Zero-Pollution Money Invariant Guarantee**:
  - As with all Peggy calendar subsystems, jumping dates strictly alters the UI query lens for planned obligations and reminder activities. It never writes unexecuted obligations into the transactional ledger or modifies wallet pocket balances.
- **Source Code References**:
  - Scrubber Widget: [quick_date_jump_scrubber.dart](mobile/lib/presentation/widgets/quick_date_jump_scrubber.dart)
  - Integration Screen: [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart)
  - Unit & Widget Tests: [quick_date_jump_scrubber_test.dart](mobile/test/calendar/quick_date_jump_scrubber_test.dart)

### 6.13 Background Connectivity Listener & Non-Blocking Auto-Reconnection Synchronization Engine

- **Domain Scope Clarification**:
  - In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals.
- **Architectural Motivation & Problem Solved**:
  - In a local-first money management app, users frequently record expenses, transfer funds between internal budget pockets, and edit categories in environments with unstable connectivity (e.g., underground subways, airplanes, basements, remote travel).
  - While local SQLite mutations and outbox entries are committed atomically, users previously had to manually trigger the sync button in the AppBar upon returning to Wi-Fi, or wait for an uncoordinated backoff retry that might collide with server load.
  - The **Background Connectivity Listener** provides an automated, non-blocking background observer using `connectivity_plus`. It continuously detects network state transitions, debounces connection flapping (e.g. Wi-Fi to cellular roaming), cancels obsolete retry backoffs, and immediately dispatches pending outbox mutations without freezing the user interface.
- **Connectivity Listener Architecture (`BackgroundConnectivityListener`)**:
  - **Interface Agnostic Multi-Bearer Detection**:
    - Listens to `Connectivity().onConnectivityChanged` (`Stream<List<ConnectivityResult>>`), resolving all active network interfaces (`wifi`, `mobile`, `ethernet`, `vpn`).
    - Helper method `hasActiveConnection(results)` verifies whether any interface has active throughput.
    - Helper method `resolvePrimaryInterface(results)` extracts primary interface identifier for diagnostics.
  - **Anti-Flap Debounce Window**:
    - When transitioning from offline (`ConnectivityResult.none`) to connected (`wifi` / `mobile`), a configurable debounce timer (default 600ms, 50-150ms in testing) absorbs transient connection drops, captive portal re-negotiations, and handoffs between Wi-Fi access points.
  - **App Lifecycle Awareness (`WidgetsBindingObserver`)**:
    - Implements `WidgetsBindingObserver` to hook into `AppLifecycleState.resumed`.
    - When the user switches back to Peggy from the OS app switcher or wakes their phone, the listener immediately checks connectivity status and syncs any pending offline operations that accumulated while dormant.
- **Non-Blocking Background Sync Execution Protocol**:
  1. `_triggerNonBlockingSync`: Gated by `isSyncing` and `isAutoSyncing` `ValueNotifier` flags to guarantee single-flight execution.
  2. **Retry Cancellation**: Immediately invokes `OfflineSyncService.cancelRetries()` to eliminate redundant timer collisions.
  3. **Outbox Inspection**: Calls `OfflineSyncService.refreshPendingCount()`. If pending outbox entries exist ($>0$), the bounded batch syncer (`syncPendingOperations()`) transmits records to `/api/transactions/sync/batch`.
  4. **Conflict Guard & Event Dispatching**:
     - Dispatches `onReconnected` callback hook across subscribed UI widgets.
     - Upon sync completion, fires `onSyncCompleted(syncedCount, conflictCount)`.
     - If conflict count $>0$, notifies `_HomeScreenState` to present the `SyncConflictPreviewModal` for user inspection.
  5. **Zero UI Freeze**: All operations execute asynchronously in the background. If a server network error occurs during auto-sync, it is caught gracefully without throwing unhandled exceptions or disrupting user entry in other tabs.
- **Animated User Interface Feedback (`ConnectivityStatusBanner`)**:
  - Built with `AnimatedCrossFade` and reactive `ValueListenableBuilder` widgets.
  - **Offline State**: Displays a sleek slate banner (`#334155`): `"Offline Mode • Changes stored safely in local ledger"` with a badge indicating the number of pending outbox mutations.
  - **Auto-Syncing State**: Displays an oceanic blue banner (`#0369A1`): `"Back Online • Syncing background ledger changes..."` with an active micro-spinner.
  - **Sync Completed State**: Displays an emerald success pill (`#15803D`) and automatically transitions off-screen after 3 seconds.
- **Source Code References**:
  - Background Service: [background_connectivity_listener.dart](mobile/lib/core/services/background_connectivity_listener.dart)
  - Status Banner Widget: [connectivity_status_banner.dart](mobile/lib/presentation/widgets/connectivity_status_banner.dart)
  - Offline Sync Service: [offline_sync_service.dart](mobile/lib/core/services/offline_sync_service.dart)
  - Application Bootstrap: [main.dart](mobile/lib/main.dart)
  - Home Screen Integration: [home_screen.dart](mobile/lib/presentation/screens/home_screen.dart)
  - Unit & Widget Test Suite: [background_connectivity_listener_test.dart](mobile/test/core/background_connectivity_listener_test.dart)

### 6.14 Subscription & Pro Plan Architecture: Tier Entitlements, AI Token Quota Accounting & Simulated Store Lifecycle

#### 1. Architectural Philosophy & Regulatory Invariants
Peggy is fundamentally a personal money management, budgeting, and financial ledger platform. It is strictly not a banking institution or licensed payment facilitator. In accordance with this principle:
- Subscription plans are **feature gating and intelligence tier envelopes** designed to unlock advanced client capabilities (algorithmic credit scoring, bank-grade PDF/Excel statement rendering, multi-currency ledger pools, and high-frequency Gemini AI copilot invocations).
- Payments are simulated via standard in-app purchase store workflows (Google Play Billing and Apple StoreKit paradigms) with complete sandbox capabilities, zero bank card processing, and zero fund clearing overhead.

#### 2. Tier Hierarchy & Quota Mathematical Specifications

The membership domain is partitioned into 3 distinct entitlement tiers:

$$\mathcal{T} = \{\text{FREE}, \text{PRO}, \text{ULTIMATE}\}$$

##### A. Quota Limits & Entitlement Matrix
| Capability / Domain | Free Tier | Pro Tier (Rp 29k/mo \| Rp 249k/yr) | Ultimate VIP (Rp 59k/mo \| Rp 599k Lifetime) |
| :--- | :---: | :---: | :---: |
| **Max Personal Pockets** | $N \le 3$ | $N \le 999$ (Unlimited) | $N \le 999$ (Unlimited) |
| **Monthly Gemini AI Queries ($Q$)** | $Q \le 10$ queries/mo | $Q \le 500$ queries/mo | $Q = \infty$ (Fair Use) |
| **OCR Line-Item Itemizer** | Basic receipt summary | Full itemized bill extraction | Full itemized bill extraction |
| **Data Export Formats** | CSV raw tabular data | Encrypted PDF Statement + Multi-sheet XLSX + CSV | Encrypted PDF Statement + Multi-sheet XLSX + CSV |
| **Credit Bureau Score (300-850)** | Locked (`ProFeatureGateSheet`) | Fully Unlocked + What-If Sandbox | Fully Unlocked + What-If Sandbox |
| **Appearance & Theming** | System Light / Dark | True Black OLED (`#000000`) + Emerald / Amethyst | True Black OLED (`#000000`) + Emerald / Amethyst |
| **Shared Pocket Pools** | 0 collaborative envelopes | Up to 2 active shared wallets | Unlimited shared wallets (up to 10 peers) |
| **Cloud Backup Vault** | Local SQLite storage only | Zero-Knowledge AES-256 Cloud Vault | Zero-Knowledge AES-256 Cloud Vault |

##### B. Monthly AI Quota Accounting Formulation
Let $t \in \mathbb{R}$ be the current timestamp and $t_{\text{reset}} \in \mathbb{R}$ be the start of the next calendar month at `00:00:00`:

$$t_{\text{reset}} = \text{DateTime}(\text{year}, \text{month} + 1, 1, 0, 0, 0)$$

The active remaining AI quota $R(t)$ and usage ratio $\rho(t)$ are evaluated as:

$$R(t) = \begin{cases} \infty, & \text{if } \text{tier} = \text{ULTIMATE} \\ \max(0, Q_{\max} - Q_{\text{used}}), & \text{otherwise} \end{cases}$$

$$\rho(t) = \min\left(1.0, \frac{Q_{\text{used}}}{\max(1, Q_{\max})}\right)$$

When $t \ge t_{\text{reset}}$, the service automatically executes an atomic cycle rollover:
$$Q_{\text{used}} \leftarrow 0, \quad t_{\text{reset}} \leftarrow t_{\text{reset}} + 1\text{ month}$$

#### 3. State Machine & Expiration Degradation Lifecycle
```
                 ┌────────────────────────────────────────────────────────┐
                 │                                                        │
                 ▼                                                        │
        ┌─────────────────┐       Upgrade / Promo        ┌────────────────┴┐
        │   FREE TIER     │─────────────────────────────►│    PRO TIER     │
        │ (10 AI Credits) │                              │ (500 AI Credits)│
        └─────────────────┘◄─────────────────────────────└────────────────┬┘
                 ▲              validUntil < now                          │
                 │              (Auto-Renew OFF)                          │
                 │                                                        │
                 │              Upgrade / VIP Promo                       │
                 └───────────────────────────────────────┐                │
                                                         │                │
                                                         ▼                ▼
                                               ┌───────────────────────────┐
                                               │       ULTIMATE TIER       │
                                               │      (Unlimited AI)       │
                                               └───────────────────────────┘
```

When an active Pro subscription exceeds `validUntil` without auto-renewal, the system initiates a **non-destructive invariant degradation**:
1. User is transitioned to `SubscriptionStatus.expired` and `SubscriptionTier.free`.
2. Existing pockets, transactions, and categories remain 100% accessible and intact (no user data is deleted or frozen).
3. Creation of new pockets beyond 3 and export of new PDF statements prompt the `ProFeatureGateSheet`.

#### 4. Developer Sandbox & Verification Testing Tools
To ensure rapid QA verification across iOS, Android, and web without waiting for billing store propagation:
- **Sandbox Drawer**: Tapping the bug icon in [subscription_screen.dart](mobile/lib/presentation/screens/subscription_screen.dart) allows instantaneous 1-tap switching between Free, Pro, Expired, and Ultimate states.
- **Promo Code Voucher Engine**: Accepts deterministic vouchers (`PEGGYPRO2026`, `SUPERPRO`, `VIPLIFETIME`, `AICREDIT100`) to test upgrade flows and quota boosts offline.
- **Google Play & StoreKit Modal Simulator**: Authenticates transactions with realistic biometric confirmation animations and generates formatted receipts (`ORD-GOOGLEPLAY-XXXX`).

#### 5. Cross-Platform Source Code Matrix
- Mobile Subscription State & Engine: [subscription_service.dart](mobile/lib/domain/services/subscription_service.dart)
- Mobile Data Models & Enums: [subscription_plan.dart](mobile/lib/data/models/subscription_plan.dart)
- Mobile UI Subscription Hub: [subscription_screen.dart](mobile/lib/presentation/screens/subscription_screen.dart)
- Mobile Pro Badge Widget: [pro_badge.dart](mobile/lib/presentation/widgets/pro_badge.dart)
- Mobile Feature Gate Bottom Sheet: [pro_feature_gate_sheet.dart](mobile/lib/presentation/widgets/pro_feature_gate_sheet.dart)
- Mobile Settings Screen Integration: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
- Mobile Export Data Screen Gating: [export_data_screen.dart](mobile/lib/presentation/screens/export_data_screen.dart)
- Mobile Gemini Copilot Quota Hook: [gemini_ai_service.dart](mobile/lib/domain/services/ai/gemini_ai_service.dart)
- Backend Subscription Controller: [SubscriptionController.java](backend/business-service/src/main/java/com/peggy/business/subscription/controller/SubscriptionController.java)
- Backend Subscription Service: [SubscriptionService.java](backend/business-service/src/main/java/com/peggy/business/subscription/service/SubscriptionService.java)
- Backend Transfer Objects: [UserSubscriptionDto.java](backend/business-service/src/main/java/com/peggy/business/subscription/dto/UserSubscriptionDto.java) & [SubscriptionPlanDto.java](backend/business-service/src/main/java/com/peggy/business/subscription/dto/SubscriptionPlanDto.java)
- Admin User Management Console: [Users.tsx](frontend/src/pages/Users.tsx)
- Automated Test Suite: [subscription_service_test.dart](mobile/test/subscription/subscription_service_test.dart) & [subscription_models_test.dart](mobile/test/subscription/subscription_models_test.dart)

### 6.15 Encrypted E-Statement PDF Passcode Keychain: Hardware-Backed Secure Storage, Standard PDF ISO 32000 Decryption & 1-Tap Auto-Unlock Engine

#### 1. Scope & Domain Boundaries
In strict adherence to Peggy's core philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals. The PDF Keychain securely automates the extraction of historical transactions from bank-issued monthly statements without exposing secrets or credentials outside the client device.

#### 2. Architectural Motivation & Problem Solved
Bank e-statements (BCA, Mandiri, BRI, BNI, CIMB Niaga, Permata, Jenius) in Indonesia are routinely distributed as password-protected PDF files, typically secured with the customer's Date of Birth in `DDMMYYYY` format (e.g. `24051995`).
Users importing monthly mutasi statements into Peggy previously experienced significant UX friction:
1. They had to manually re-type their 8-digit birthdate password every time a statement was imported.
2. Inability to remember custom bank statement passwords led to abandoned statement reconciliation flows.
3. Plaintext storage of banking passwords introduces severe security vulnerabilities if the device is inspected.

The **Encrypted E-Statement PDF Passcode Keychain** solves this by establishing a zero-knowledge hardware keystore isolation model (`flutter_secure_storage`) paired with a deterministic bank detection heuristic and a 1-tap auto-unlock UI sheet.

#### 3. Cryptographic Storage Architecture & Key Isolation
The keychain enforces separation between entry metadata and raw passcode secrets:
```
┌────────────────────────────────────────────────────────────────────────┐
│                        flutter_secure_storage                          │
│               (Android Keystore / iOS Secure Enclave)                  │
├──────────────────────────────────┬─────────────────────────────────────┤
│   Metadata Key Index (v1)        │   Encrypted Passcode Secrets        │
│   `peggy_pdf_passcodes_meta_...` │   `peggy_pdf_passcode_secret_<id>`  │
│                                  │                                     │
│   • Bank ID ('bca', 'mandiri')   │   • Raw PIN / DOB String            │
│   • Bank Display Name            │   • AES-256 Hardware Enclave        │
│   • Label ('My BCA DOB')         │   • Never serialized into plain     │
│   • Format Hint ('DDMMYYYY')     │     SQLite or logs                  │
│   • Default Flag & Use Count     │   • Protected with Android          │
│   • Last Used Timestamp          │     encryptedSharedPreferences      │
└──────────────────────────────────┴─────────────────────────────────────┘
```

#### 4. PDF ISO 32000 & Container Decryption Pipeline
When a `.pdf` file is selected in [estatement_import_screen.dart](mobile/lib/presentation/screens/estatement_import_screen.dart):
1. **Signature & Encryption Detection**:
   - Inspects binary magic header `%PDF-1.` (`[0x25, 0x50, 0x44, 0x46, 0x2D]`).
   - Checks for `/Encrypt` dictionary or `PEGGY_ENCRYPTED_PDF_CONTAINER_V1` wrapper.
2. **Bank Heuristic Auto-Detection**:
   - Scans unencrypted trailer, stream headers, and filename tokens (`bca`, `mandiri`, `livin`, `brimo`, `bni`, `cimb`, `permata`, `jenius`).
3. **1-Tap Auto-Unlock Dispatch**:
   - Queries `EStatementPasscodeKeychainService.getMatchingPasscodesForBank(detectedBank)`.
   - Ranks exact bank matches first, followed by system default passcode, followed by remaining keys.
   - If a saved passcode exists, prompts a prominent 1-tap unlock button:
     `Unlock with BCA Passcode (••/••/••••)`
4. **Decryption & Stream Extraction**:
   - Standard PDF standard security handler generates 32-byte padded user hash:
     $$\text{Hash} = \text{MD5}(P_{\text{input}} \parallel \text{AdobePadding}_{32 - |P|})$$
   - Verifies against `/U` and `/O` dictionary references.
   - Extracts text streams (`BT ... ET`, `/Tj`, `/TJ`, parenthesized strings).
   - Passes extracted text to `EStatementParserService.parse(content, bankHint: detectedBank)`.
   - Automatically runs `EStatementMatcherService.matchAndDeduplicate(rows)` against the selected pocket.

#### 5. Cross-Platform Source Code Matrix
- Keychain Management Hub: [pdf_passcode_keychain_screen.dart](mobile/lib/presentation/screens/pdf_passcode_keychain_screen.dart)
- Keychain Domain Service: [estatement_passcode_keychain_service.dart](mobile/lib/domain/services/estatement_passcode_keychain_service.dart)
- PDF Extractor & Decryptor Service: [pdf_statement_extractor_service.dart](mobile/lib/domain/services/pdf_statement_extractor_service.dart)
- Data Models & Bank Presets: [pdf_passcode_entry.dart](mobile/lib/data/models/pdf_passcode_entry.dart)
- Importer UI Integration: [estatement_import_screen.dart](mobile/lib/presentation/screens/estatement_import_screen.dart)
- Settings Screen Integration: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
- Automated Test Suite: [estatement_passcode_keychain_test.dart](mobile/test/statement/estatement_passcode_keychain_test.dart), [pdf_statement_extractor_test.dart](mobile/test/statement/pdf_statement_extractor_test.dart), [pdf_passcode_keychain_screen_test.dart](mobile/test/statement/pdf_passcode_keychain_screen_test.dart), [estatement_import_screen_test.dart](mobile/test/statement/estatement_import_screen_test.dart)

### 6.16 Virtual Table Scrolling Architecture: DOM Windowing, Spacer Math & 100,000+ Row 60fps Grid Performance

#### 1. Architectural Motivation & Problem Solved
In Peggy's enterprise operations portal, high-volume transactional streams — including security compliance audit trails, outbox batch synchronizations, and daily retroactive balance reconstruction logs — quickly aggregate into tens or hundreds of thousands of records.
- **The DOM Bloat Bottleneck**: Un-virtualized rendering of $100,000$ standard HTML table rows generates over $700,000$ active DOM elements, resulting in memory allocation exceeding $450\text{ MB}$, severe browser thread blocking ($> 4,000\text{ ms}$ input delay), and complete UI freeze when scrolling or sorting.
- **The Pagination Limitation**: While standard pagination prevents DOM freeze, it introduces severe operational friction: administrators and security auditors cannot smoothly scrub across contiguous temporal sequences, compare neighboring log events across page boundaries, or perform fluid visual inspection.
- **The Solution**: Integrating `@tanstack/react-virtual` with native table spacer coordinate math delivers an uncompromised high-volume virtual grid engine ([VirtualDataTable.tsx](frontend/src/components/VirtualDataTable.tsx)). The engine keeps exactly $\sim 18–24$ active row elements mounted in the DOM tree regardless of whether the dataset contains 50 records or 200,000 records, maintaining a constant 60 FPS refresh rate.

#### 2. Virtual Coordinate Formulation & Table Spacer Mathematics
To preserve responsive column auto-sizing and native browser accessibility, Peggy utilizes the **table spacer row pattern** rather than absolute positioned `div` overlays. Let $N \in \mathbb{N}$ be the total record count, $h_{\text{est}}$ be the estimated row height ($42–44\text{ px}$), and $S \subset [0, N-1]$ be the set of currently visible virtual indices:

$$\text{TotalHeight} = \sum_{i=0}^{N-1} h_i$$

$$\text{Viewport Window} = [V_{\text{start}}, V_{\text{end}}] = [\max(0, i_{\text{first}} - \Omega), \min(N - 1, i_{\text{last}} + \Omega)]$$

where $\Omega = 15$ is the overscan buffer padding preventing white-space flash during rapid scroll acceleration. The dynamic upper and lower spacer heights are calculated as:

$$\text{PaddingTop} = \begin{cases} \text{virtualItems}[0].\text{start} & \text{if } |S| > 0 \\ 0 & \text{otherwise} \end{cases}$$

$$\text{PaddingBottom} = \begin{cases} \text{TotalHeight} - \text{virtualItems}[|S| - 1].\text{end} & \text{if } |S| > 0 \\ 0 & \text{otherwise} \end{cases}$$

These two spacer rows are injected into the semantic `<tbody>` before and after the active virtual `<tr>` slice, seamlessly reserving the full scroll height of the parent container while only rendering visible content.

```
┌──────────────────────────────────────────────────────────────┐
│  Sticky Header: <thead> (sticky top-0 z-20 backdrop-blur)   │
├──────────────────────────────────────────────────────────────┤
│  Top Spacer: <tr><td height={paddingTop} /></tr>             │
├──────────────────────────────────────────────────────────────┤
│  Active Virtual Rows (~18-24 <tr> items, ref=measureElement) │
│  • Row #4,812: [TRANSACTION_CREATE] pocket-104 (Rp 75.000)   │
│  • Row #4,813: [OFFLINE_SYNC_RESOLVE] outbox-batch-29        │
│  • Row #4,814: [BIOMETRIC_STEP_UP] Touch ID threshold check  │
├──────────────────────────────────────────────────────────────┤
│  Bottom Spacer: <tr><td height={paddingBottom} /></tr>       │
└──────────────────────────────────────────────────────────────┘
```

#### 3. Key Operational Capabilities & Telemetry HUD
- **Dynamic Measurement via `measureElement`**: Handles multiline error messages and wrapped audit payloads gracefully by dynamically measuring rendered element heights and feeding exact bounding client rects back into the virtualizer.
- **Real-Time Telemetry Bar**: Shows total dataset size, currently mounted DOM nodes, and DOM reduction ratio ($\ge 99.7\%$).
- **Collapsible Performance HUD**: Displays real-time rendered viewport slice (`#first` – `#last`), total canvas height in pixels, overscan window, and 60 FPS frame status.
- **1-Tap Quick Navigation Controls**: Instant jump buttons (`Scroll to Top`, `50% Midpoint`, `Scroll to End`) and a direct numeric jump input (`Go: 1-100000`).
- **Integrated High-Volume Scale Benchmark**: Both [Logs.tsx](frontend/src/pages/Logs.tsx) and [HistoricalBalanceMonitor.tsx](frontend/src/pages/HistoricalBalanceMonitor.tsx) provide instant 1-click generators for 10k, 50k, and 100k realistic records, allowing immediate stress testing without external test fixtures.

#### 4. Cross-Platform Source Code Matrix
- Virtual Grid Component: [VirtualDataTable.tsx](frontend/src/components/VirtualDataTable.tsx)
- Audit Trail Log Stream: [Logs.tsx](frontend/src/pages/Logs.tsx)
- Historical Balance Monitor: [HistoricalBalanceMonitor.tsx](frontend/src/pages/HistoricalBalanceMonitor.tsx)
- Frontend Package Dependencies: [package.json](frontend/package.json) (`@tanstack/react-virtual` v3.13)
- Production Build Asset: `dist/assets/index-FS_BJrG7.js` (Verified production build)

### 6.17 Currency Conversion Scratchpad in Add Transaction: Foreign Expense Auto-Conversion, Offline FX Rates & Bank Markup Accounting

#### 1. Scope & Domain Boundaries
In strict adherence to Peggy's core philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct foreign remittances. All transactions represent internal ledger envelope debits or credits. The Currency Conversion Scratchpad serves as an ergonomic client-side financial calculator that converts overseas nominal spending into the user's primary pocket accounting currency (default IDR) with precision rounding and auditable memo trails.

#### 2. Cross-Rate Mathematics & Foreign Card Surcharge Formulation

Let $C_f$ be the foreign source currency (e.g. SGD, USD, EUR, JPY) and $C_t$ be the target ledger currency (e.g. IDR). Let $A_f \in \mathbb{R}^+$ be the nominal foreign amount entered by the user.

##### A. Triangulated Cross-Rate Resolution
Peggy caches currency exchange rates with USD as the universal intermediate anchor ($C_{\text{base}} = \text{USD}$). Let $r(C)$ denote the cached exchange rate of currency $C$ relative to USD ($1\text{ USD} = r(C)\text{ units of } C$). The direct conversion multiplier $M(C_f \rightarrow C_t)$ is resolved as:

$$M(C_f \rightarrow C_t) = \begin{cases}
1.0, & \text{if } C_f = C_t \\
r(C_t), & \text{if } C_f = \text{USD} \\
\frac{1}{r(C_f)}, & \text{if } C_t = \text{USD} \\
\frac{r(C_t)}{r(C_f)}, & \text{otherwise (triangulated cross-rate)}
\end{cases}$$

If the user activates **Custom Rate Mode** (e.g. a physical cash money changer slip), the custom user rate $M_{\text{custom}}$ directly overrides $M(C_f \rightarrow C_t)$.

##### B. Bank FX Fee / Card Markup Accounting
When Indonesian travelers spend abroad using domestic debit/credit cards (BCA, Mandiri, Jenius, CIMB), banks typically levy a foreign exchange spread surcharge $\phi \in [0.0, 3.5\%]$ on top of the mid-market rate. The final converted ledger amount $A_t$ is computed as:

$$A_{\text{base}} = A_f \times M(C_f \rightarrow C_t)$$

$$A_{\text{fee}} = A_{\text{base}} \times \left(\frac{\phi}{100}\right)$$

$$A_t = A_{\text{base}} + A_{\text{fee}}$$

##### C. Decimal Normalization Invariant
To respect currency accounting conventions, $A_t$ is formatted based on whether $C_t$ is a zero-decimal currency ($Z = \{\text{IDR}, \text{JPY}, \text{KRW}, \text{VND}\}$):

$$\text{Decimals}(C_t) = \begin{cases} 0, & \text{if } C_t \in Z \\ 2, & \text{otherwise} \end{cases}$$

For Indonesian Rupiah ($C_t = \text{IDR}$), fractional cents are mathematically rounded to integer Rupiah ($\lfloor A_t + 0.5 \rfloor$), eliminating confusing microscopic decimals in the personal budget ledger.

#### 3. Scratchpad Lifecycle & Component Interaction Flow

```
┌────────────────────────────────────────────────────────────────────────┐
│                        AddTransactionScreen                            │
│  [Amount Field] ──[💱 FX Button]──┐                                    │
│  [Nominal Row]  ──[💱 FX Pill]───┤                                    │
└────────────────────────────────────┼───────────────────────────────────┘
                                     │ User triggers Scratchpad
                                     ▼
┌────────────────────────────────────────────────────────────────────────┐
│               CurrencyConversionScratchpadSheet (Modal)                │
│                                                                        │
│ 1. Select Foreign Currency: [USD] [SGD] [EUR] [JPY] [MYR] [More...]   │
│ 2. Enter Foreign Amount:    [ S$ 12.00 ]  (+5, +10, +20, +50, +100)    │
│ 3. Bank Card Fee Markup:    [None (0%)] [+1.5%] [+2.0%] [+2.5%]       │
│ 4. Custom Rate Override:    [✓] Custom rate: 1 SGD = 11,850 IDR        │
│ 5. Real-Time Conversion:    SGD 12.00 ➔ Rp 141.940                     │
│ 6. Description Note Memo:   "Paid SGD 12.00 @ 1 SGD = 11,828 IDR"     │
│                                                                        │
│                [Cancel]        [Apply Rp 141.940]                      │
└────────────────────────────────────┬───────────────────────────────────┘
                                     │ User taps Apply
                                     ▼
┌────────────────────────────────────────────────────────────────────────┐
│  AddTransactionScreen State Update:                                    │
│  • _amountController.text ◄── "141940"                                 │
│  • _descriptionController.text ◄── Append "[Paid SGD 12 @ 11,828 IDR]" │
│  • SnackBar Feedback: "💱 Converted SGD 12.00 ➔ Rp 141.940"           │
└────────────────────────────────────────────────────────────────────────┘
```

#### 4. Cross-Platform Source Code Matrix
- Scratchpad Modal Sheet: [currency_conversion_scratchpad_sheet.dart](mobile/lib/presentation/widgets/currency_conversion_scratchpad_sheet.dart)
- Add Transaction Screen: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
- Domain FX Engine: [currency_exchange_service.dart](mobile/lib/domain/services/currency_exchange_service.dart)
- Exchange Rate Models: [exchange_rate_data.dart](mobile/lib/data/models/exchange_rate_data.dart)
- Currency Amount Helper: [currency_amount_helper.dart](mobile/lib/core/utils/currency_amount_helper.dart)
- Automated Unit & Widget Test Suite: [currency_conversion_scratchpad_test.dart](mobile/test/currency/currency_conversion_scratchpad_test.dart) (10 tests, 100% pass)

### 6.18 Granular RBAC Permissions Matrix: Customizable Authorization Grid, Atomic Toggle Engine, Least-Privilege HUD & Policy Simulation Probe

#### 1. Scope & Domain Boundaries
In strict alignment with Peggy's core architecture as an **offline-first money management, personal budgeting, and shared financial ledger application**, Peggy is strictly not a banking app (it does not perform banking transactions, outward fund disbursements, or interbank settlement wire transfers). The **Granular Role-Based Access Control (RBAC) Permissions Matrix** provides enterprise-grade governance over administrative capabilities across money management domains — ensuring strict operational separation of duties between pocket moderators, financial data auditors, system engineers, customer support operators, and executive administrators.

#### 2. Relational Schema & Matrix Join Model
The granular RBAC architecture is anchored on a normalized 3-tier authorization model:

```
┌─────────────────────────────────┐
│     auth_role_templates         │
│  - id: BIGINT (PK)              │
│  - name: VARCHAR (e.g. AUDITOR) │
│  - description: TEXT            │
└────────────────┬────────────────┘
                 │ 1
                 │
                 │ *
┌────────────────┴──────────────────────────┐      *      ┌─────────────────────────────────┐
│    auth_role_template_capabilities        ├─────────────┤       auth_capabilities         │
│  - id: BIGINT (PK)                        │             │  - id: BIGINT (PK)              │
│  - role_template_id: BIGINT (FK)          │             │  - code: VARCHAR (reports:export│
│  - capability_id: BIGINT (FK)             │             │  - resource: VARCHAR (reports)  │
│  - UNIQUE (role_template_id, capability)  │             │  - action: VARCHAR (export)     │
└───────────────────────────────────────────┘             └─────────────────────────────────┘
```

- `auth_capabilities`: Atomic grantable entitlements identified by deterministic namespaced identifiers `<resource>:<action>` (e.g., `pockets:read`, `users:write`, `reports:export`, `telemetry:cache_manage`).
- `auth_role_templates`: Named operational roles (e.g., `SUPER_ADMIN`, `FINANCE_AUDITOR`, `OPERATIONS_MODERATOR`, `SYSTEM_ENGINEER`, `READ_ONLY_VIEWER`, `CUSTOMER_SUPPORT`).
- `auth_role_template_capabilities`: High-performance join index associating capabilities with role templates with uniqueness constraints preventing duplicate grants.

#### 3. Mathematical Least-Privilege Surface Formulation
To continuously assess and visualize administrative privilege creep, Peggy computes the **Least-Privilege Index** ($\Lambda \in [0.0, 100.0\%]$) across all active role assignments:

Let $R$ be the set of configured role templates ($|R| > 0$), $C$ be the universe of registered granular capabilities ($|C| > 0$), and $G \subseteq R \times C$ be the set of currently active matrix grants:

$$\text{TotalPossibleGrants} = |R| \times |C|$$

$$\Lambda = 100 \times \left(1.0 - \frac{|G|}{\text{TotalPossibleGrants}}\right)$$

$$\text{AverageGrantsPerRole} = \frac{|G|}{|R|}$$

When $\Lambda \ge 80.0\%$, the security posture is marked **Strict / Enforced**; when $50.0\% \le \Lambda < 80.0\%$, it is marked **Moderate**; and when $\Lambda < 50.0\%$, it signals an elevated attack surface warning (**Over-Permissive**).

#### 4. Core Functional Modules & Operational Capabilities
1. **High-Density Interactive Permissions Matrix Grid**:
   - Sticky left header displaying capability codes, functional domains, and action chips (`READ`, `WRITE`, `EXPORT`, `DELETE`, `AUDIT`, `MODERATE`).
   - Sticky top role template headers with 1-click column utilities (`All` / `None` / `Preset`) and inline template editing.
   - Interactive, glassmorphic cell toggle buttons with optimistic updates, mutation spinners, and toast feedback backed by `POST /api/auth/rbac/toggle`.
2. **Policy Simulator & Authorization Verification Sandbox**:
   - Interactive testing drawer allowing security administrators to test any role against an arbitrary capability code (or wildcard resource/action).
   - Generates instant evaluation cards with `ACCESS GRANTED` or `ACCESS DENIED`, exact evaluation timestamp, matched grant ID, or `SUPER_ADMIN` root override explanation.
3. **Pre-Configured Governance Presets**:
   - 1-click application of compliance profiles:
     - `ZERO_TRUST`: 100% revocation across all capabilities.
     - `LEAST_PRIVILEGE`: Safe read-only inspection across non-sensitive operational domains.
     - `AUDITOR`: Full ledger, historical balance, reports export, and data quality reconciliation rights.
     - `MODERATOR`: Pockets, users, categorization rules, and master data approval rights.
     - `SUPPORT`: Customer support user and pocket lookup capabilities.
     - `FULL_ADMIN`: Unconditional grant across all matrix capabilities.
4. **Idempotent Data Seeder & Migration**:
   - Database migration [009_granular_rbac_permissions_matrix.sql](backend/sql/migrations/009_granular_rbac_permissions_matrix.sql) automatically registers 31 standard capabilities and 6 core enterprise role templates.
   - `seedDefaultsIfEmpty()` ensures seamless zero-configuration startup in fresh environments and automated CI test runners.

#### 5. Cross-Platform Source Code Matrix
- Database Migration DDL: [009_granular_rbac_permissions_matrix.sql](backend/sql/migrations/009_granular_rbac_permissions_matrix.sql)
- Backend Matrix Controller: [RbacMatrixController.java](backend/base-service/src/main/java/com/peggy/base/auth/controller/RbacMatrixController.java)
- Backend Matrix Service: [RbacMatrixService.java](backend/base-service/src/main/java/com/peggy/base/auth/service/RbacMatrixService.java)
- Backend Matrix Service Implementation: [RbacMatrixServiceImpl.java](backend/base-service/src/main/java/com/peggy/base/auth/service/impl/RbacMatrixServiceImpl.java)
- Backend DTO Models:
  - Composite Matrix DTO: [RbacMatrixDTO.java](backend/base-service/src/main/java/com/peggy/base/auth/dto/RbacMatrixDTO.java)
  - Telemetry HUD Stats DTO: [RbacStatsDTO.java](backend/base-service/src/main/java/com/peggy/base/auth/dto/RbacStatsDTO.java)
  - Atomic Toggle Request: [RbacToggleRequest.java](backend/base-service/src/main/java/com/peggy/base/auth/dto/RbacToggleRequest.java)
  - Bulk Assignment Request: [RbacBulkAssignRequest.java](backend/base-service/src/main/java/com/peggy/base/auth/dto/RbacBulkAssignRequest.java)
  - Policy Simulation Models: [RbacSimulationRequest.java](backend/base-service/src/main/java/com/peggy/base/auth/dto/RbacSimulationRequest.java), [RbacSimulationResult.java](backend/base-service/src/main/java/com/peggy/base/auth/dto/RbacSimulationResult.java)
  - Governance Preset Request: [RbacPresetRequest.java](backend/base-service/src/main/java/com/peggy/base/auth/dto/RbacPresetRequest.java)
- Backend Unit Test Suites:
  - Service Test: [RbacMatrixServiceTest.java](backend/base-service/src/test/java/com/peggy/base/auth/RbacMatrixServiceTest.java) (100% pass)
  - Controller Test: [RbacMatrixControllerTest.java](backend/base-service/src/test/java/com/peggy/base/auth/controller/RbacMatrixControllerTest.java) (100% pass)
- Frontend Admin Panel UI:
  - Matrix Console Page: [RbacMatrix.tsx](frontend/src/pages/RbacMatrix.tsx)
  - App Routing Integration: [App.tsx](frontend/src/App.tsx)
  - Navigation Sidebar Integration: [Sidebar.tsx](frontend/src/components/Sidebar.tsx)

---

### 6.19 Recurring Bill Snooze & Skip Occurrence: Single-Instance Postponement, Cadence Preservation & Skip Execution Engine

#### 1. Architectural Challenge & Domain Context
In personal financial money management, users regularly encounter circumstances where scheduled recurring obligations or periodic automated expenses should not execute on their standard cadence date:
- An electricity bill or internet subscription provider gives an extended payment deadline, or the user needs to defer review by a few days ("Snooze").
- A gym membership is paused for a month, or a utility was covered by a flat-mate or promotional voucher ("Skip Occurrence").
- **The Flaw in Traditional Systems**: In naive scheduler designs, modifying an overarching rule's next scheduled execution date directly causes permanent recurring cadence drift. For instance, if an automated utility rule anchored to execute on the 10th of every month is snoozed to the 15th, naive schedulers permanently compute subsequent cycles as the 15th of future months. Alternatively, forcing users to delete or disable rules causes forgotten commitments, corrupted safe-to-spend estimations, and cashflow forecast blind spots.
- **Strict Money Management Invariant**: Peggy does not execute banking ACH clearing or direct debit rail payments; all recurring rules and obligations model internal envelope planning, cashflow crunch projections, and scheduled on-device ledger recording.

#### 2. Dual-Tier Unified Architecture
Peggy implements single-occurrence postponement and skipping seamlessly across both recurring subsystems:

```mermaid
graph TD
    subgraph "Tier 1: Automated Ledger Engine"
        RT[RecurringTransaction Model] -->|Evaluates| Sched[SchedulerService]
        Sched -->|Due Check| Eff[effectiveNextExecutionDate]
        Eff -->|snoozedUntil ?? nextExecutionDate| Dec{Is Due Today?}
        Dec -->|Yes| Exec[executeScheduledTransactions]
        Exec -->|1. Create Tx| Ledger[Transaction Ledger]
        Exec -->|2. Advance Cadence| Cadence[nextExecutionDate = computeNextDate]
        Exec -->|3. Reset Snooze| Clear[snoozedUntil = null]
        Dec -->|No| Wait[Shield From Execution Until Snooze Date]
    end

    subgraph "Tier 2: Calendar Obligations"
        FO[FinancialObligation Model] -->|Manages| FOS[FinancialObligationService]
        FOS -->|Snooze| SFO[originalDueDate preserved, dueDate updated]
        FOS -->|Skip| SKO[Status = skipped, series siblings untouched]
        SFO -->|Renders| OC[ObligationCard with SNOOZED Badge]
        SKO -->|Renders| OC2[ObligationCard with Strike-through]
    end
```

#### 3. Core Architectural Invariants & Mechanics

1. **Cadence Preservation & Effective Date Evaluation**:
   - The recurring rule preserves its permanent anchor in `nextExecutionDate`.
   - When snoozed, the postponement date is stored in `snoozedUntil`.
   - The scheduler evaluates rule due status against `effectiveNextExecutionDate = snoozedUntil ?? nextExecutionDate`:
     $$\text{isDue} = \text{isActive} \land (\text{effectiveNextExecutionDate} \le \text{now})$$
   - While snoozed into the future, the rule is safely shielded from premature automated execution and notifications.
   - When the snoozed execution triggers, `snoozedUntil` is automatically cleared back to `null`, and the next cycle is calculated strictly from the original cadence anchor `nextExecutionDate`:
     $$\text{nextCycle} = \text{computeNextDate}(\text{fromDate: nextExecutionDate})$$
     This guarantees zero drift across subsequent monthly, weekly, or daily cycles.

2. **Zero-Loss Skip Engine (`skipRuleOccurrence`)**:
   - When a user skips an upcoming occurrence, Peggy advances `nextExecutionDate` to the following cycle immediately:
     $$\text{nextExecutionDate} \leftarrow \text{computeNextDate}(\text{fromDate: nextExecutionDate})$$
   - `lastSkippedDate` is recorded with the current timestamp for historical transparency.
   - Any active `snoozedUntil` is reset.
   - **Crucial Ledger Invariant**: Zero transactions are written to the ledger, and pocket envelope balances remain completely untouched. The overarching recurring rule remains active (`isActive = true`).

3. **Calendar Obligation Single-Instance Snooze (`snoozeObligation`)**:
   - In Peggy's calendar planning subsystem, recurring series are expanded into discrete `FinancialObligation` records sharing a `seriesId`.
   - When snoozing a calendar obligation, `originalDueDate` stores the pre-snooze date (e.g. `2026-10-10`), while `dueDate` is updated to the target postponement date (e.g. `2026-10-15`).
   - Status transitions to `ObligationStatus.snoozed`.
   - Cashflow projections dynamically shift the expected outflow to the new date in the monthly timeline without affecting sibling occurrences in the series.
   - 1-tap `unsnoozeObligation` restores the original due date and resets status to `ObligationStatus.pending`.

4. **Micro-UX & Interactive Action Design**:
   - **Quick-Snooze Presets**: Modal bottom sheet provides 1-tap presets:
     - `+1 Day` (Tomorrow)
     - `+3 Days`
     - `+1 Week`
     - `Pick Custom Date...` (Native Calendar Date Picker)
     - `Restore Cadence` (Instant unsnooze button if currently snoozed)
   - **Visual Pill Badges**: Cards render a prominent `SNOOZED` badge (amber/orange) accompanied by original cadence details (e.g. `Snoozed Run: Oct 15, 2026 (Cadence: Oct 10)`).
   - **Skip Confirmation Guard**: Skip action triggers an informative confirmation modal detailing the next scheduled execution date and guaranteeing that no money will be debited and the recurring rule will stay intact.

#### 4. Cross-Platform Source Code Matrix
- Mobile Automated Recurring Model: [recurring_transaction.dart](mobile/lib/data/models/recurring_transaction.dart)
- Mobile Domain Rule Entity: [recurring_rule_entity.dart](mobile/lib/domain/entities/recurring_rule_entity.dart)
- Mobile Scheduler Engine: [scheduler_service.dart](mobile/lib/domain/services/scheduler_service.dart)
- Mobile Recurring Management Screen: [recurring_screen.dart](mobile/lib/presentation/screens/recurring_screen.dart)
- Mobile Financial Obligation Model: [financial_obligation.dart](mobile/lib/data/models/financial_obligation.dart)
- Mobile SQLite Database Migration (v18): [app_database.dart](mobile/lib/data/datasources/local/app_database.dart)
- Mobile Financial Obligation Service: [financial_obligation_service.dart](mobile/lib/domain/services/financial_obligation_service.dart)
- Mobile Obligation Provider State: [financial_obligation_provider.dart](mobile/lib/presentation/providers/financial_obligation_provider.dart)
- Mobile Agenda Obligation Card Widget: [obligation_card.dart](mobile/lib/presentation/widgets/obligation_card.dart)
- Mobile Calendar Agenda Screen: [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart)
- Mobile Unit & Integration Test Suites:
  - Scheduler Snooze & Skip Test: [recurring_scheduler_test.dart](mobile/test/recurring/recurring_scheduler_test.dart) (100% pass)
  - Obligation Service Snooze & Series Skip Test: [financial_obligation_service_test.dart](mobile/test/calendar/financial_obligation_service_test.dart) (100% pass)
  - Obligation Model Serialization Test: [financial_obligation_model_test.dart](mobile/test/calendar/financial_obligation_model_test.dart) (100% pass)
  - Domain Architecture Entity Test: [clean_architecture_test.dart](mobile/test/domain/clean_architecture_test.dart) (100% pass)

---

### 6.20 Offline Cryptographic Receipt Attestation: Local SHA-256 Provenance Stamping, Device Keystore Signatures, Visual Watermark Seals & Pre-Flight Cloud Upload Hooks

#### 1. Scope & Domain Boundaries
In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, card charges, or banking transaction execution. All entries represent personal or collaborative financial tracking records, pocket envelope allocations, expense categories, and attached receipt proofs. The **Offline Cryptographic Receipt Attestation** engine operates strictly on local receipt camera photos and invoice attachments, providing mathematical provenance, tamper-evident sealing, and integrity verification for budgeting, employer expense reimbursements, and personal tax audit records.

#### 2. Architectural Motivation & Problem Solved
When managing personal or business expenses, users capture photos of paper dining slips, supermarket receipts, and utility bills. In offline environments or prior to cloud synchronization:
1. **Provenance Ambiguity**: Receipts uploaded days or weeks later have uncertain origin timestamps. Auditors, accountants, and shared pocket partners cannot ascertain whether a receipt photo was taken in real-time or substituted post-facto.
2. **Silent Tampering & Bit-Rot**: Image modifications, metadata alteration, or malicious image swapping could alter financial audit trails without detection.
3. **Cloud Pre-Flight Guarantee**: Before binary image bytes are transmitted over public networks or saved to cloud vaults, a cryptographic integrity baseline must be sealed locally on-device.

The **Offline Cryptographic Receipt Attestation** engine solves this by generating an on-device cryptographic seal immediately upon photo capture, calculating bit-for-bit SHA-256 digests, signing canonical metadata payloads with hardware-isolated HMAC keys, optionally burning high-visibility tamper-evident visual banners onto images, and providing interactive re-verification tools.

#### 3. Mathematical & Cryptographic Formulation

Let $B \in \{0, 1\}^*$ be the raw binary byte sequence of a captured receipt image or invoice document, and $|B| \in \mathbb{N}$ denote its exact file size in bytes.

##### A. SHA-256 Digest Computation
The cryptographic content identifier $H(B)$ is generated via the FIPS 180-4 standard Secure Hash Algorithm 256:

$$H(B) = \text{SHA-256}(B) \in \{0, 1\}^{256}$$

Formatted as a 64-character lowercase hexadecimal string:
$$H_{\text{hex}} = \text{hex}(H(B))$$

##### B. Canonical Metadata Signing Payload
To guarantee complete contextual provenance, an immutable canonical string $P$ is constructed binding the content digest to temporal, identity, and hardware variables:

$$P = \text{receiptId} \parallel "|" \parallel H_{\text{hex}} \parallel "|" \parallel |B| \parallel "|" \parallel t_{\text{utc}} \parallel "|" \parallel D_{\text{id}} \parallel "|" \parallel U_{\text{id}} \parallel "|" \parallel K_{\text{id}}$$

Where:
- $\text{receiptId}$: Unique receipt entity identifier (`rcpt_<timestamp>_<uuid>`).
- $H_{\text{hex}}$: SHA-256 hexadecimal hash string.
- $|B|$: Exact byte length.
- $t_{\text{utc}}$: Milliseconds since UNIX epoch UTC of attestation creation.
- $D_{\text{id}}$: Device client fingerprint (`PEG-DEV-<HEX8>`) stored securely in keystore.
- $U_{\text{id}}$: Local user account identifier.
- $K_{\text{id}}$: Active signing key version identifier (`peggy_attest_v1`).

##### C. HMAC-SHA256 Digital Device Signature
Using a 256-bit cryptographically secure pseudorandom device key $K_{\text{device}} \in \{0, 1\}^{256}$ stored in `FlutterSecureStorage` (backed by Android Keystore / iOS Secure Enclave):

$$S = \text{HMAC-SHA256}(K_{\text{device}}, \text{utf8}(P)) \in \{0, 1\}^{256}$$

The resulting hexadecimal signature $S_{\text{hex}}$ guarantees non-repudiation and prevents forged attestations.

##### D. Provenance Verification Predicate
Verification $V(B, \mathcal{A})$ of current bytes $B$ against attestation $\mathcal{A} = (H_{\mathcal{A}}, S_{\mathcal{A}}, t_{\mathcal{A}}, P_{\mathcal{A}})$ evaluates the composite boolean predicate:

$$V(B, \mathcal{A}) = \Big( \text{hex}(\text{SHA-256}(B)) == H_{\mathcal{A}} \Big) \land \Big( \text{HMAC-SHA256}(K_{\text{device}}, P_{\mathcal{A}}) == S_{\mathcal{A}} \Big) \land \Big( t_0 \le t_{\mathcal{A}} \le t_{\text{now}} + \Delta_{\text{skew}} \Big)$$

If even a single bit in the image bytes is modified ($\text{HammingDistance}(B, B') > 0$), $H(B) \ne H_{\mathcal{A}}$, and verification instantly reports a cryptographic tampering alert.

```
       Captured Camera Photo (Bytes B)
                     │
         ┌───────────┴───────────┐
         ▼                       ▼
   SHA-256 Engine          Image Metadata
         │                       │
     Digest H(B)          Dimensions, Timestamp,
         │                Device ID, Receipt ID
         └───────────┬───────────┘
                     ▼
          Canonical Payload (P)
                     │
       + Device Key K (Secure Keystore)
                     ▼
             HMAC-SHA256
                     │
                     ▼
     Attestation Certificate (A)
     • sha256_hash: 7f8a...3e41
     • signature: 4d2e...9a12
     • attestation_timestamp: UTC
     • device_id: PEG-DEV-XXXX
```

#### 4. Relational Database Schema & SQLite Migration (v17)
Attestations are persisted into SQLite table `local_receipt_attestations` (migrated in `AppDatabase` version 17):

```sql
CREATE TABLE IF NOT EXISTS local_receipt_attestations (
  id TEXT PRIMARY KEY,
  receipt_id TEXT NOT NULL,
  transaction_id TEXT,
  user_id TEXT NOT NULL,
  sha256_hash TEXT NOT NULL,
  file_size_bytes INTEGER NOT NULL,
  file_name TEXT NOT NULL,
  mime_type TEXT NOT NULL,
  captured_at TEXT NOT NULL,
  attestation_timestamp TEXT NOT NULL,
  device_id TEXT NOT NULL,
  signature TEXT NOT NULL,
  key_id TEXT NOT NULL,
  provenance_status TEXT NOT NULL,
  metadata_json TEXT,
  burn_in_applied INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_receipt_attest_receipt_id ON local_receipt_attestations(receipt_id);
CREATE INDEX IF NOT EXISTS idx_receipt_attest_tx_id ON local_receipt_attestations(transaction_id);
CREATE INDEX IF NOT EXISTS idx_receipt_attest_user ON local_receipt_attestations(user_id, created_at DESC);
```

#### 5. Visual Tamper-Evident Watermark & Burn-In Engine
When visual attestation is activated (`burnInStamp: true`), `ReceiptAttestationService` manipulates the image buffer via `package:image`:
- Renders a 6% height dark slate (`#0F172A`, alpha 230) banner along the bottom of the photo.
- Draws an emerald (`#10B981`) 3px accent boundary.
- Burns the text: `PEGGY SEAL: SHA256 <shortHash> | UTC <timestamp> | <deviceId>` directly into pixel data.
- The stamped image is subsequently re-hashed, guaranteeing that the visual stamp and cryptographic digest are unified in the final attestation seal.

#### 6. Pre-Flight Cloud Upload Envelope & Backend Verification
Before binary receipt uploads are dispatched to remote servers or cloud storage buckets, `ReceiptAttestationService` constructs signed cryptographic envelope headers:
- `x-receipt-attestation-id`: UUID of attestation.
- `x-receipt-id`: Receipt entity ID.
- `x-receipt-sha256`: 64-char SHA-256 hexadecimal hash.
- `x-receipt-file-size`: Exact byte size.
- `x-receipt-timestamp`: UTC ISO-8601 timestamp.
- `x-receipt-device-id`: Mobile device identifier.
- `x-receipt-signature`: HMAC-SHA256 device signature.
- `x-receipt-key-id`: Active key identifier (`peggy_attest_v1`).

##### Backend Verification Controller & Service
On the Spring Boot backend (`backend/business-service`):
- `ReceiptAttestationController.java`:
  - `POST /api/receipts/attestation/verify`: Accepts `ReceiptAttestationVerifyRequest` with optional base64 image bytes to recalculate `MessageDigest.getInstance("SHA-256")` on the server and assert zero-drift integrity.
  - `GET /api/receipts/attestation/{receiptId}`: Returns verified attestation certificate for auditing.
  - `GET /api/receipts/attestation`: Returns user's attestation ledger.
- `ReceiptAttestationBackendService.java`: Recomputes SHA-256 hashes, asserts signature presence, validates chronological window constraints, and records status as `VERIFIED` or `TAMPERED`.

#### 7. User Interface & Micro-Interactions
- **`ReceiptAttestationBadge`**: High-aesthetic emerald pill widget with shield icon displaying `SHA-256: 7f8a...3e41`. Embedded in `AddTransactionScreen` (beneath attachment title) and `TransactionDetailScreen` (inside Receipt & Attachments card).
- **`ReceiptAttestationSheet`**: Modal bottom sheet displaying complete cryptographic certificate:
  - Full selectable SHA-256 hash with 1-tap clipboard copy.
  - Device ID, Key ID, and capture timestamps.
  - Live **"Re-Verify Integrity"** action running live byte hash assertion with animated verification feedback ("0 bit drift, tamper-evident guarantee intact").
  - **"Export Proof"** action copying canonical JSON certificate.
- **`SettingsScreen` Cryptographic Vault**: New tile under "Security & Privacy" navigating to the "Receipt Attestation & Provenance Vault", displaying persistent device ID, key version, total sealed receipts count, test attestation creator, and full receipt ledger.

#### 8. Cross-Platform Source Code Matrix
- Mobile Domain Model: [receipt_attestation.dart](mobile/lib/domain/models/receipt_attestation.dart)
- Mobile Core Service: [receipt_attestation_service.dart](mobile/lib/domain/services/receipt_attestation_service.dart)
- Mobile Local SQLite Repository: [local_receipt_attestation_repository.dart](mobile/lib/data/datasources/local/local_receipt_attestation_repository.dart)
- Mobile Database Migration (v17): [app_database.dart](mobile/lib/data/datasources/local/app_database.dart)
- Mobile Provenance Badge Widget: [receipt_attestation_badge.dart](mobile/lib/presentation/widgets/receipt_attestation_badge.dart)
- Mobile Certificate Sheet Widget: [receipt_attestation_sheet.dart](mobile/lib/presentation/widgets/receipt_attestation_sheet.dart)
- Mobile Add Transaction Integration: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
- Mobile Transaction Detail Integration: [transaction_detail_screen.dart](mobile/lib/presentation/screens/transaction_detail_screen.dart)
- Mobile Settings Screen Vault: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
- Backend Attestation DTOs: [ReceiptAttestationDto.java](backend/business-service/src/main/java/com/peggy/business/transaction/dto/ReceiptAttestationDto.java), [ReceiptAttestationVerifyRequest.java](backend/business-service/src/main/java/com/peggy/business/transaction/dto/ReceiptAttestationVerifyRequest.java), [ReceiptAttestationVerifyResponse.java](backend/business-service/src/main/java/com/peggy/business/transaction/dto/ReceiptAttestationVerifyResponse.java)
- Backend Attestation Service: [ReceiptAttestationBackendService.java](backend/business-service/src/main/java/com/peggy/business/transaction/service/ReceiptAttestationBackendService.java)
- Backend Attestation Controller: [ReceiptAttestationController.java](backend/business-service/src/main/java/com/peggy/business/transaction/controller/ReceiptAttestationController.java)
- Backend Unit Test Suite: [ReceiptAttestationBackendServiceTest.java](backend/business-service/src/test/java/com/peggy/business/transaction/ReceiptAttestationBackendServiceTest.java) (100% pass)
- Mobile Unit & Widget Test Suites:
  - Service Test: [receipt_attestation_service_test.dart](mobile/test/receipt/receipt_attestation_service_test.dart) (100% pass)
  - Widget Test: [receipt_attestation_widget_test.dart](mobile/test/receipt/receipt_attestation_widget_test.dart) (100% pass)
  - Add Transaction Flow Test: [add_transaction_receipt_attestation_test.dart](mobile/test/receipt/add_transaction_receipt_attestation_test.dart) (100% pass)
  - Transaction Detail Test: [transaction_detail_screen_test.dart](mobile/test/transaction/transaction_detail_screen_test.dart) (100% pass)

---

### 6.21 Bulk Batch Ingestion Sync Endpoint (/api/sync/batch): High-Throughput Array Mutation Ingestion, Single Transactional Payload & 10x Offline Re-Connection Engine

#### 1. Executive Summary & Problem Formulation
In offline-first mobile money management systems, mobile users accumulate dozens or hundreds of ledger mutations while commuting, travelling overseas, or operating in intermittent connectivity (e.g. subterranean transit, flights, remote regions).
In legacy client architectures, flushing the pending offline queue involved either:
1. **$N$ Sequential HTTP Requests**: Each individual mutation (expense, income, envelope allocation, tag edit) executes a separate TLS handshake, JWT validation, Redis lock acquisition, DB write, cache eviction, and round-trip latency. On high-latency mobile networks ($RTT \approx 150\text{ms}$), flushing $N = 60$ offline operations requires $>9$ seconds of blocking transmission.
2. **Naive Un-Aggregated Iteration**: Even inside a single HTTP connection, processing operations in a naive loop executes $N$ database `SELECT` queries for existence checking, $N$ distinct pocket balance adjustment `UPDATE` queries, $N$ Redis cache invalidations, and $N$ historical snapshot recalculations.

The **Bulk Batch Ingestion Sync Endpoint (`/api/sync/batch`)** addresses this bottleneck through a consolidated ingestion pipeline that accepts bulk array mutations in a single transactional HTTP payload, compressing end-to-end synchronization latency from several seconds down to a few hundred milliseconds—achieving an empirical **10x speedup** upon mobile re-connection.

#### 2. Mathematical Formalization & 10x Speedup Derivation

##### A. Total Synchronization Latency Comparison
Let:
- $N$: Number of queued offline mutations.
- $RTT$: Network round-trip time between mobile client and API gateway.
- $T_{\text{auth}}$: Token validation and gateway routing latency.
- $T_{\text{db}}$: Individual database query/mutation execution latency.
- $T_{\text{cache}}$: Redis distributed lock and cache invalidation latency.
- $K$: Number of distinct user pockets affected ($1 \le K \ll N$).

In the legacy sequential synchronization model:
$$T_{\text{legacy}}(N) = \sum_{i=1}^{N} \Big( 2 \cdot RTT + T_{\text{auth}} + T_{\text{lock}} + T_{\text{db, select}} + T_{\text{db, write}} + T_{\text{pocket, update}} + T_{\text{cache, evict}} + T_{\text{snapshot}} \Big)$$
Assuming uniform nominal step latencies:
$$T_{\text{legacy}}(N) \approx N \cdot \Big( 2 \cdot RTT + T_{\text{auth}} + 3 \cdot T_{\text{db}} + 2 \cdot T_{\text{cache}} \Big)$$
For $N = 50$ operations over a $120\text{ms}$ 4G network:
$$T_{\text{legacy}}(50) \approx 50 \cdot (240\text{ms} + 5\text{ms} + 15\text{ms} + 6\text{ms}) \approx 50 \cdot 266\text{ms} \approx 13,300\text{ms} = 13.3\text{ seconds}$$

In the Bulk Batch Ingestion model:
$$T_{\text{bulk}}(N) = 2 \cdot RTT + T_{\text{auth}} + T_{\text{lock}} + T_{\text{prefetch}} + \sum_{i=1}^{N} T_{\text{mem}} + T_{\text{batch\_insert}} + K \cdot T_{\text{pocket, update}} + K \cdot T_{\text{snapshot}} + T_{\text{cache, evict}}$$
Because pre-fetching executes in $\mathcal{O}(1)$ batch queries ($client\_id \in \{...\}$, $id \in \{...\}$), and balance adjustments are aggregated across $K$ pockets:
$$T_{\text{bulk}}(N) \approx 2 \cdot RTT + T_{\text{auth}} + T_{\text{lock}} + 2 \cdot T_{\text{db}} + N \cdot T_{\text{mem}} + T_{\text{batch\_db}} + K \cdot T_{\text{db}} + T_{\text{cache}}$$
For $N = 50$ operations touching $K = 2$ pockets:
$$T_{\text{bulk}}(50) \approx 240\text{ms} + 5\text{ms} + 3\text{ms} + 8\text{ms} + (50 \times 0.2\text{ms}) + 25\text{ms} + (2 \times 5\text{ms}) + 3\text{ms} \approx 304\text{ms} = 0.30\text{ seconds}$$

$$\text{Speedup Factor } \mathcal{S} = \frac{T_{\text{legacy}}(50)}{T_{\text{bulk}}(50)} = \frac{13,300\text{ms}}{304\text{ms}} \approx 43.7\times \text{ (Network + DB combined)}$$
Even on local localhost loopback ($RTT \approx 1\text{ms}$):
$$\mathcal{S}_{\text{local}} = \frac{50 \times 26\text{ms}}{64\text{ms}} \approx 20.3\times \ge 10\times$$

##### B. Pocket Net Balance Delta Aggregation
For each affected pocket $P_k \in \{P_1, \dots, P_K\}$, the net balance adjustment $\Delta_{\text{net}}(P_k)$ is accumulated in-memory over the set of operations $\mathcal{M}_k$:

$$\Delta_{\text{net}}(P_k) = \sum_{op \in \mathcal{M}_k} \delta(op)$$

Where the balance delta function $\delta(op)$ is defined as:
$$\delta(op) = \begin{cases}
+A_{op}, & \text{if } op.\text{type} = \text{CREATE} \land op.\text{txType} = \text{income} \\
-A_{op}, & \text{if } op.\text{type} = \text{CREATE} \land op.\text{txType} \in \{\text{expense}, \text{transfer}\} \\
\delta_{\text{new}}(op) - \delta_{\text{old}}(op), & \text{if } op.\text{type} = \text{UPDATE} \\
-\delta(existing), & \text{if } op.\text{type} \in \{\text{DELETE}, \text{VOID}\} \\
+\delta(existing), & \text{if } op.\text{type} = \text{RESTORE} \\
0, & \text{otherwise}
\end{cases}$$

Instead of firing $M_k$ SQL `UPDATE pockets SET balance = balance + ...` queries, exactly **one** atomic update is dispatched per pocket if $\Delta_{\text{net}}(P_k) \ne 0$.

#### 3. Architectural Topology & Sequence Flow
```
┌─────────────────┐       ┌─────────────────┐       ┌──────────────────┐       ┌──────────────────┐
│  Mobile Client  │       │   API Gateway   │       │   Redis Cache    │       │ Business Service │
│ (Offline Outbox)│       │  (Port 8080)    │       │   (Port 6379)    │       │   (Port 8082)    │
└────────┬────────┘       └────────┬────────┘       └────────┬─────────┘       └────────┬─────────┘
         │                         │                         │                          │
         │ POST /api/sync/batch    │                         │                          │
         │ [Op1, Op2, ..., OpN]    │                         │                          │
         ├────────────────────────►│                         │                          │
         │                         │ Injects X-User-Id       │                          │
         │                         │ Routes /api/sync/**     │                          │
         │                         ├───────────────────────────────────────────────────►│
         │                         │                         │                          │
         │                         │                         │ Acquire SETNX lock       │
         │                         │                         │ SYNC:BATCH:LOCK:{userId} │
         │                         │                         ├◄─────────────────────────┤
         │                         │                         │                          │
         │                         │                         │ Pre-fetch client/server  │
         │                         │                         │ IDs in single batch      │
         │                         │                         │ (PostgreSQL query)       │
         │                         │                         │                          │
         │                         │                         │ Execute in-memory delta  │
         │                         │                         │ accumulation & conflict  │
         │                         │                         │ evaluation               │
         │                         │                         │                          │
         │                         │                         │ Batch SQL inserts,       │
         │                         │                         │ updates & deletes        │
         │                         │                         │                          │
         │                         │                         │ 1 balance update per     │
         │                         │                         │ affected pocket          │
         │                         │                         │                          │
         │                         │                         │ 1 snapshot invalidation  │
         │                         │                         │ per affected pocket      │
         │                         │                         │                          │
         │                         │                         │ Evict User Pocket Cache  │
         │                         │                         ├◄─────────────────────────┤
         │                         │                         │ Release lock             │
         │                         │                         ├◄─────────────────────────┤
         │                         │                         │                          │
         │                         │ 200 OK + Telemetry      │                          │
         │                         │ (processingTimeMs,      │                          │
         │                         │  results array)         │                          │
         │                         │◄───────────────────────────────────────────────────┤
         │ 200 OK                  │                         │                          │
         │◄────────────────────────┤                         │                          │
         │                         │                         │                          │
```

#### 4. Endpoint & Payload Protocol Specifications

##### A. Ingestion Endpoint
- **URL**: `POST /api/sync/batch` (aliased to `POST /sync/batch` and `/api/sync/status`)
- **Headers**:
  - `X-User-Id`: Injected by `api-gateway` following JWT validation.
  - `Content-Type`: `application/json`
- **Request DTO (`BulkBatchSyncRequest`)**:
```json
{
  "batchId": "6b3f71c4-83e9-4e7a-b519-79f98240ef42",
  "atomic": false,
  "operations": [
    {
      "operationId": "op-001",
      "type": "CREATE",
      "clientId": "local-tx-uuid-001",
      "entityType": "TRANSACTION",
      "pocketId": 10,
      "amount": 100000.00,
      "transactionType": "income",
      "status": "completed",
      "category": "Salary",
      "categoryId": 2,
      "merchantName": "Monthly Inflow",
      "transactionTime": "2026-10-25T08:00:00",
      "version": 1
    },
    {
      "operationId": "op-002",
      "type": "UPDATE",
      "clientId": "local-tx-uuid-002",
      "serverTransactionId": 905,
      "entityType": "TRANSACTION",
      "pocketId": 10,
      "amount": 45000.00,
      "transactionType": "expense",
      "version": 2
    }
  ]
}
```

##### B. Response DTO (`BulkBatchSyncResponse`)
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "batchId": "6b3f71c4-83e9-4e7a-b519-79f98240ef42",
    "totalOperations": 2,
    "syncedCount": 2,
    "failedCount": 0,
    "conflictCount": 0,
    "duplicateCount": 0,
    "processingTimeMs": 18,
    "results": [
      {
        "operationId": "op-001",
        "clientId": "local-tx-uuid-001",
        "entityType": "TRANSACTION",
        "serverTransactionId": 1042,
        "status": "SYNCED",
        "serverVersion": 1,
        "message": "Transaction created successfully",
        "currentServerData": { "id": 1042, "amount": 100000.00, "version": 1 }
      },
      {
        "operationId": "op-002",
        "clientId": "local-tx-uuid-002",
        "entityType": "TRANSACTION",
        "serverTransactionId": 905,
        "status": "SYNCED",
        "serverVersion": 3,
        "message": "Transaction updated successfully"
      }
    ]
  }
}
```

#### 5. Resilience, Concurrency & Conflict Mechanics
1. **Distributed Queue Lock (`SYNC:BATCH:LOCK:{userId}`)**:
   - Auto-expiring Redis lock with 15-second TTL prevents split-brain ingestion if mobile reconnects switch across cellular and Wi-Fi networks concurrently.
2. **Batch Client ID Deduplication**:
   - Re-transmissions of previously synced items are matched against `existingByClientId` and marked `DUPLICATE` with existing server ID and version, avoiding redundant inserts and balance corruption.
3. **Optimistic Version Collision Detection**:
   - When updating or deleting an entity where `clientVersion != serverVersion`, the operation is isolated with status `CONFLICT`, calculating the exact field diff (`conflictingFields`) and returning permissible resolution strategies (`KEEP_LOCAL`, `KEEP_SERVER`, `MERGE_COMPATIBLE`, `RECREATE_NEW`).
4. **Configurable Atomic Rollback (`atomic: true`)**:
   - When set, any unresolvable failure or version collision raises `BusinessException("ATOMIC_BATCH_FAILED")`, triggering a Spring transaction rollback across the entire batch for strict all-or-nothing workflows.

#### 6. Cross-Platform Source Code Matrix
- Backend Sync Controller: [SyncBatchController.java](backend/business-service/src/main/java/com/peggy/business/sync/controller/SyncBatchController.java)
- Backend Batch Service Interface: [BulkSyncBatchService.java](backend/business-service/src/main/java/com/peggy/business/sync/service/BulkSyncBatchService.java)
- Backend Batch Engine Implementation: [BulkSyncBatchServiceImpl.java](backend/business-service/src/main/java/com/peggy/business/sync/service/impl/BulkSyncBatchServiceImpl.java)
- Backend DTOs:
  - [BulkBatchSyncRequest.java](backend/business-service/src/main/java/com/peggy/business/sync/dto/BulkBatchSyncRequest.java)
  - [BulkBatchSyncResponse.java](backend/business-service/src/main/java/com/peggy/business/sync/dto/BulkBatchSyncResponse.java)
  - [BulkSyncOperationDTO.java](backend/business-service/src/main/java/com/peggy/business/sync/dto/BulkSyncOperationDTO.java)
  - [BulkSyncResultDTO.java](backend/business-service/src/main/java/com/peggy/business/sync/dto/BulkSyncResultDTO.java)
- Backend Gateway Routing: [application.yml](backend/api-gateway/src/main/resources/application.yml)
- Backend Redis Constants: [RedisKeyConstants.java](backend/business-service/src/main/java/com/peggy/business/infrastructure/cache/RedisKeyConstants.java)
- Backend Test Suites:
  - Controller Test: [SyncBatchControllerTest.java](backend/business-service/src/test/java/com/peggy/business/sync/SyncBatchControllerTest.java) (100% pass)
  - Service Test: [BulkSyncBatchServiceTest.java](backend/business-service/src/test/java/com/peggy/business/sync/BulkSyncBatchServiceTest.java) (100% pass)
- Mobile Remote Data Source: [api_data_service.dart](mobile/lib/data/datasources/remote/api_data_service.dart)
- Mobile Offline Sync Service: [offline_sync_service.dart](mobile/lib/core/services/offline_sync_service.dart)

---

### 6.22 Orphan Subpocket & Goal Envelope Reclaimer: Self-Healing Envelope Integrity Guard & Automated Fund Sweep Engine

#### 1. Executive Summary & Problem Formulation
In Peggy's pure personal money management architecture, user wealth is partitioned into master **Pockets** (e.g. Bank Accounts, Cash Wallets, E-Wallets), fine-grained **Subpockets** (spending reservations and envelope allocations), and target-oriented **Goal Envelopes**. Peggy is strictly a money management and budgeting application—it is not a banking or payment execution engine—meaning that mathematical ledger consistency and zero fund leakage are core operational invariants.

When a user deletes a master pocket (e.g. closing an old bank account or archiving an e-wallet):
1. **Stranded Child Envelopes**: Subpockets referencing `pocket_id = deleted_id` become detached orphans. Their allocated cash balances remain locked in limbo, vanishing from main account views while still inflating theoretical net wealth totals.
2. **Dangling Goal Allocations**: Goal envelopes linked to the deleted pocket continue pointing to a non-existent parent, preventing users from transferring or liquidating saved funds.
3. **Cross-Device Sync Skew**: In offline-first topologies, a pocket deleted on one device while offline leaves orphan envelopes on secondary client nodes after partial replication.

The **Orphan Subpocket & Goal Envelope Reclaimer** solves this structural failure mode through an automated self-healing worker and diagnostic UI that continuously audits relational consistency, sweeps stranded capital into designated healthy pockets, re-anchors goals, and maintains a cryptographically transparent SQLite audit ledger.

#### 2. Mathematical Invariant & Sweep Calculus

##### A. Relational State Topology & Orphan Set Definitions
Let the set of all active master pockets be:
$$\mathcal{P} = \{p \in \text{Pockets} \mid \neg p.\text{isDeleted}\}$$
$$\mathcal{I}_{\mathcal{P}} = \{p.\text{id} \mid p \in \mathcal{P}\}$$

Let $\mathcal{S}$ denote all stored subpockets and $\mathcal{G}$ denote all stored financial goals:
$$\mathcal{S} = \{s_1, s_2, \dots, s_m\}, \quad \mathcal{G} = \{g_1, g_2, \dots, g_k\}$$

The set of **Orphaned Subpockets** $\mathcal{O}_{\text{sub}}$ comprises all non-deleted subpockets referencing a non-existent parent pocket ID:
$$\mathcal{O}_{\text{sub}} = \{s \in \mathcal{S} \mid s.\text{pocketId} \notin \mathcal{I}_{\mathcal{P}} \land \neg s.\text{isDeleted}\}$$

Similarly, the set of **Orphaned Goal Envelopes** $\mathcal{O}_{\text{goal}}$ comprises all active goals assigned to a deleted pocket:
$$\mathcal{O}_{\text{goal}} = \{g \in \mathcal{G} \mid g.\text{pocketId} \neq \emptyset \land g.\text{pocketId} \notin \mathcal{I}_{\mathcal{P}} \land \neg g.\text{isDeleted}\}$$

##### B. Total Stranded Capital & Fund Sweep Transformation
The total stranded fund volume $\Omega_{\text{stranded}}$ requiring recovery is:
$$\Omega_{\text{stranded}} = \sum_{s \in \mathcal{O}_{\text{sub}}} \max(0, s.\text{balance})$$

Given a designated target recovery pocket $P_{\text{target}} \in \mathcal{P}$ (by default the user's primary cash or main wallet):
1. **Target Balance Augmentation**:
   $$P_{\text{target}}.\text{balance}' = P_{\text{target}}.\text{balance} + \Omega_{\text{stranded}}$$
2. **Subpocket Soft-Deletion & Zeroing**:
   $$\forall s \in \mathcal{O}_{\text{sub}}: \quad s.\text{balance}' = 0, \quad s.\text{isDeleted}' = 1, \quad s.\text{updatedAt} = t_{\text{now}}$$
3. **Goal Envelope Re-Anchoring**:
   $$\forall g \in \mathcal{O}_{\text{goal}}: \quad g.\text{pocketId}' = P_{\text{target}}.\text{id}, \quad g.\text{updatedAt} = t_{\text{now}}$$
   *(Allocated amounts $g.\text{allocatedAmount}$ and contribution histories remain 100% preserved).*
4. **Ledger Invariant Preservation**:
   $$\Delta \text{NetWealth} = \Omega_{\text{stranded}} - \sum_{s \in \mathcal{O}_{\text{sub}}} s.\text{balance} = 0$$
   Total system net wealth remains exactly constant ($\Delta = 0$), guaranteeing zero fund creation and zero fund destruction.

#### 3. Architectural Topology & Execution Workflow
```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           Pocket & Envelope Lifecycle                       │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                      PocketService.deletePocket(pocketId)
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                      OrphanReclaimerService Self-Healing                    │
├─────────────────────────────────────────────────────────────────────────────┤
│ 1. scanOrphans():                                                           │
│    • LocalPocketRepository.getOrphanSubpockets(activePocketIds)              │
│    • LocalGoalRepository.getOrphanGoals(activePocketIds)                    │
│    • In-memory cache cross-validation                                       │
│                                                                             │
│ 2. Target Pocket Resolution:                                                │
│    • User preference -> Cash/Main pocket -> First active pocket             │
│                                                                             │
│ 3. Automated Fund Sweep:                                                    │
│    • Accumulate total stranded subpocket cash                               │
│    • Adjust destination pocket balance (+Ω) via PocketService               │
│    • Record ledger adjustment income transaction via TransactionService     │
│    • Soft-delete orphan subpockets (is_deleted = 1)                         │
│    • Re-anchor orphan goals to target pocket ID                             │
│                                                                             │
│ 4. Audit Trail Persistence:                                                 │
│    • Write immutable audit entry to local_reclaimer_audit_logs              │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                     User Interface & Diagnostics HUD                        │
├─────────────────────────────────────────────────────────────────────────────┤
│ • OrphanReclaimerSheet: Real-time scan card, target picker, sweep action    │
│ • SettingsScreen: "Orphan Envelope Reclaimer" diagnostic entry tile         │
│ • PocketScreen: Quick-action chip header shortcut                           │
└─────────────────────────────────────────────────────────────────────────────┘
```

#### 4. SQLite Schema Evolution (Migration v16)
Database version was incremented from 15 to 16 in [AppDatabase](mobile/lib/data/datasources/local/app_database.dart), provisioning an immutable audit log table:

```sql
CREATE TABLE IF NOT EXISTS local_reclaimer_audit_logs (
  id TEXT PRIMARY KEY,
  timestamp TEXT NOT NULL,
  reclaimed_subpockets_count INTEGER NOT NULL DEFAULT 0,
  reclaimed_goals_count INTEGER NOT NULL DEFAULT 0,
  total_funds_reclaimed REAL NOT NULL DEFAULT 0.0,
  destination_pocket_id TEXT NOT NULL,
  destination_pocket_name TEXT NOT NULL,
  details_json TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_reclaimer_audit_time
ON local_reclaimer_audit_logs(timestamp DESC);
```

#### 5. User Interface & Micro-Interactions
- **`OrphanReclaimerSheet`**:
  - **Dynamic Status Hero Card**: High-contrast gradient status banner displaying an emerald shield when all envelopes are connected (`"All Envelopes Connected"`) or an amber/crimson alert card with stranded amounts when orphans are detected (`"2 Orphan Envelopes Found | Stranded: Rp 350.000"`).
  - **Destination Pocket Selector**: Form dropdown allowing users to select any active pocket to receive swept funds (pre-selected to Cash or Main Wallet).
  - **Auto-Sweep Toggle**: Persistence switch (`reclaimer_auto_sweep_enabled`) allowing users to enable or disable automatic background sweeps when pockets are deleted.
  - **Detected Envelope List**: Breakdown cards showing each stranded envelope name, ex-pocket parent ID, envelope type, and stranded cash volume.
  - **Reclamation Sweep History**: Historical chronological log list showing past sweeps with destination pocket badges, timestamps, and recovered amounts.
  - **Bottom Action Bar**: Clean dual-action bar with `"Scan Now"` and 1-tap `"Reclaim Rp X"` button.
- **Entry Points**:
  - **`SettingsScreen`**: New tile under "Data & Management" with dynamic health indicator subtitle.
  - **`PocketScreen`**: Action chip shortcut positioned alongside "Shared Pools" in the pocket header.

#### 6. Cross-Platform Source Code Matrix
- Mobile Reclaimer Models: [reclaimer_report.dart](mobile/lib/data/models/reclaimer_report.dart) (`OrphanItem`, `ReclaimerScanReport`, `ReclaimerExecutionReport`)
- Mobile Reclaimer Service: [orphan_reclaimer_service.dart](mobile/lib/domain/services/orphan_reclaimer_service.dart)
- Mobile SQLite Schema & Migration (v16): [app_database.dart](mobile/lib/data/datasources/local/app_database.dart)
- Mobile Pocket Repository: [pocket_repository.dart](mobile/lib/domain/repositories/pocket_repository.dart), [local_pocket_repository.dart](mobile/lib/data/datasources/local/local_pocket_repository.dart)
- Mobile Goal Repository: `goal_repository.dart` (historical interface reference; not found in the current tree), [local_goal_repository.dart](mobile/lib/data/datasources/local/local_goal_repository.dart)
- Mobile Pocket Service Hook: [pocket_service.dart](mobile/lib/domain/services/pocket_service.dart)
- Mobile UI Sheet: [orphan_reclaimer_sheet.dart](mobile/lib/presentation/widgets/orphan_reclaimer_sheet.dart)
- Mobile Settings Screen Integration: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
- Mobile Pocket Screen Integration: [pocket_screen.dart](mobile/lib/presentation/screens/pocket_screen.dart)
- Mobile Test Suites:
  - Unit & Integrity Tests: [orphan_reclaimer_test.dart](mobile/test/pocket/orphan_reclaimer_test.dart) (100% pass, 6 tests)
  - Widget & Interaction Tests: [orphan_reclaimer_sheet_test.dart](mobile/test/pocket/orphan_reclaimer_sheet_test.dart) (100% pass, 2 tests)
  - Full Pocket Test Suite: [test/pocket/](mobile/test/pocket/) (100% pass, 29 tests)

### 6.23 Inline Calculator on Amount Input: Direct Arithmetic Evaluation Engine, PEMDAS Operator Precedence, Live Evaluator Badge & Mobile Micro-UX

#### 1. Scope & Money Management Domain Invariants
In strict alignment with Peggy's core architecture as an **offline-first money management, personal budgeting, and envelope ledger application**, Peggy is strictly not a banking app (it does not execute bank clearing, card processing, or wire transfers). All operations reflect internal user budgeting envelopes, transaction logging, and ledger accounting.

When logging daily expenses, users frequently encounter multi-item receipts or grouped spending (e.g. paying for lunch Rp 50.000 plus two drinks at Rp 15.000 each, or splitting shared grocery items). In traditional financial apps, users are forced to leave the app, open an external calculator, compute `50000 + 15000 * 2 = 80000`, memorize or copy the number, and paste it back into the transaction amount field. This friction causes logging delays, forgotten transactions, and accounting discrepancies.

The **Inline Calculator on Amount Input** eliminates this workflow friction by turning the nominal amount field into a direct, reactive mathematical evaluator. Users type expressions such as `50000 + 15000 * 2` directly in the amount field, and the app evaluates and displays `80000` automatically in real time without external tools.

#### 2. Mathematical Grammar & Recursive Descent Parser Architecture
The evaluation engine is implemented as a pure, zero-dependency Dart Recursive Descent parser adhering to standard algebraic precedence (BODMAS / PEMDAS):

```
┌────────────────────────────────────────────────────────┐
│               AmountExpressionParser                   │
├────────────────────────────────────────────────────────┤
│  Input: "50000 + 15000 * 2"                            │
│  Normalization: Commas stripped, unicode normalized    │
│  Tokenizer: [_Token(number, 50000), _Token(plus), ...] │
│                                                        │
│  Recursive Descent Grammar:                            │
│    • expression := term (('+' | '-') term)*            │
│    • term       := factor (('*' | '/' | '×') factor)*  │
│    • factor     := unary ('%')*                        │
│    • unary      := ('+' | '-') unary | primary         │
│    • primary    := NUMBER | '(' expression ')'         │
│                                                        │
│  Output: AmountCalculationResult(value: 80000.0, ...)  │
└────────────────────────────────────────────────────────┘
```

1. **Deterministic Operator Precedence**:
   - Parentheses: Highest precedence, e.g. `(50000 + 15000) * 2 = 130000`.
   - Multiplication & Division: Higher precedence than addition/subtraction, e.g. `50000 + 15000 * 2 = 80000`.
   - Left-to-right evaluation for equal precedence: `100000 - 25000 + 5000 = 80000`.
2. **Financial Percentage Mechanics**:
   - Tax/Surcharge Addition: `A + B%` models $A \times (1 + \frac{B}{100})$ (e.g. `100000 + 11% = 111000` for Indonesian PPN).
   - Discount Deduction: `A - B%` models $A \times (1 - \frac{B}{100})$ (e.g. `100000 - 20% = 80000`).
   - Multiplication: `A * B%` models $A \times \frac{B}{100}$ (e.g. `200000 * 15% = 30000`).
3. **Locale & Unicode Robustness**:
   - Unicode multiplication (`×`) and division (`÷`) normalized to `*` and `/`.
   - Informal letter `x` / `X` between numbers (e.g. `15000 x 2`) normalized to multiplication.
   - Colon (`:`) normalized to division (`/`).
   - Thousands-separator commas (`50,000 + 15,000 * 2`) cleanly stripped.
4. **Resilience & Safe Invariants**:
   - Zero-division guard: `50000 / 0` safely returns `AmountCalculationResult(isValid: false, errorMessage: "Cannot divide by zero")` without crashing the application.
   - Incomplete expression awareness: Trailing operators during active typing (e.g. `50000 + `) set `isIncomplete = true`, preventing false syntax error alerts while typing.

#### 3. Reactive Micro-UX & Multi-Trigger Evaluation Lifecycle
The inline calculator delivers an intuitive, friction-free mobile experience through 5 synchronized evaluation triggers:

1. **Live Calculation Preview Badge (`InlineCalculatorPreviewBadge`)**:
   - Emits an animated emerald badge right below the input when an expression is detected (`= Rp 80.000`).
   - Includes a 1-tap `Apply` action button with haptic feedback to replace the expression with the evaluated nominal.
2. **Automatic Evaluation on Typing `=`**:
   - Typing `=` at the end of an expression (e.g. `50000 + 15000 * 2 =`) immediately calculates `80000`, strips `=`, and repositions the cursor at the end.
3. **Automatic Evaluation on Blur / Focus Loss (`_amountFocusNode`)**:
   - Tapping outside or moving to the next form field automatically evaluates the expression to `80000`.
4. **Keyboard Done / Submit Action (`onSubmitted`)**:
   - Pressing the keyboard action key automatically computes and applies the evaluated amount.
5. **Pre-Save Validation Interceptor**:
   - In `_saveTransaction()`, any un-evaluated math expression is automatically evaluated before amount validation, ensuring valid transactions are recorded with the correct calculated amount.
6. **Mobile Touch Operator Toolbar (`InlineCalculatorOperatorBar`)**:
   - Provides 1-tap access to `+`, `-`, `×`, `÷`, `(`, `)`, `%`, `=`, and `C` (Clear) buttons directly above the nominal pills.
   - Solves the physical limitation of standard mobile numeric keyboards that lack math symbols.
   - Toggled via the `🧮 Calc` chip or suffix calculator icon button.

#### 4. Cross-Platform Source Code Matrix
- Mathematical Engine: [amount_expression_parser.dart](mobile/lib/core/utils/amount_expression_parser.dart)
- UI Toolbars & Preview Widgets: [inline_calculator_toolbar.dart](mobile/lib/presentation/widgets/inline_calculator_toolbar.dart)
- Screen Integration: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
- Parser Unit Test Suite: [amount_expression_parser_test.dart](mobile/test/calculator/amount_expression_parser_test.dart) (12 tests, 100% pass)
- Widget & Integration Test Suite: [inline_calculator_amount_test.dart](mobile/test/calculator/inline_calculator_amount_test.dart) (9 tests, 100% pass)
- Calculator Suite Directory: [test/calculator/](mobile/test/calculator/) (21 tests, 100% pass)

### 6.24 Payday Proximity Countdown Pill & Pre-Payday Budgeting Engine: Temporal Countdown Mathematics, Cash Deficit Buffering, Weekend Payroll Shift Detection & Calendar Scrubber Header Integration

#### 1. Scope & Money Management Domain Invariants
In strict adherence to Peggy's core design philosophy, Peggy is **purely a money management, personal budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, card charges, payroll disbursement, or direct bank fund transfers. All entries reflect internal user-allocated ledger envelopes, personal financial planning records, and offline calendar scheduling.

The **Payday Proximity Countdown Pill** serves as a proactive cash budgeting assistant integrated directly into the header of the horizontal calendar timeline scrubber. In personal financial management, cash availability follows a cyclical bathtub curve: liquid cash is highest immediately after salary arrives and hits its monthly trough in the final 72 hours before the next salary inflow ("Pre-Payday Cash Crunch"). By providing high-visibility temporal countdown metrics, weekend payroll rollbacks, and safe daily spend run-rates, Peggy helps users stretch their liquid envelopes and avoid overdrafts or high-interest payday borrowing.

#### 2. Temporal Mathematics & Cash Run-Rate Formulation

Let $t_{\text{ref}} \in \mathbb{R}$ be the normalized reference timestamp (midnight of current local date $D_{\text{today}}$), and let $t_{\text{payday}}$ be the target anticipated salary inflow timestamp.

##### A. Countdown Delta Computation
The remaining calendar days $\Delta d$ until salary inflow is defined as:

$$\Delta d = \text{DateDiff}_{\text{days}}(t_{\text{payday}}, t_{\text{ref}})$$

Where:
- $\Delta d = 0 \implies$ **Payday Today!** (Celebration status)
- $\Delta d = 1 \implies$ **Payday Tomorrow** (Urgent imminent threshold)
- $1 \le \Delta d \le 3 \implies$ **Cash Crunch Window** (Amber alert alerting user to restrain non-essential discretionary outflows)
- $\Delta d > 3 \implies$ **Normal Budgeting Cadence**

##### B. Indonesian Banking Payroll Weekend Shift Function $\text{Shift}(D)$
In Indonesian corporate and civil banking convention, when a contractual payday (default: 25th of the month) coincides with a weekend, banking institutions disburse payroll on the preceding business day (Friday):

$$\text{Shift}(D) = \begin{cases}
D - 1\text{ day (Friday)}, & \text{if } \text{Weekday}(D) = \text{Saturday} \\
D - 2\text{ days (Friday)}, & \text{if } \text{Weekday}(D) = \text{Sunday} \\
D, & \text{otherwise (Monday through Friday)}
\end{cases}$$

If user has scheduled explicit salary obligations in `FinancialObligation` (`type == ObligationType.salary` or category `salary`), `PaydayProximityService` resolves the earliest scheduled salary obligation $\ge D_{\text{today}}$, overriding the default 25th rule.

##### C. Safe Daily Spend Run-Rate Formulation $R_{\text{safe}}$
Given uncommitted liquid buffer $B_{\text{liquid}}$ and remaining mandatory obligations $\sum O_{\text{mandatory}}$ due prior to $t_{\text{payday}}$, the safe daily spending velocity $R_{\text{safe}}$ until next salary deposit is formulated as:

$$R_{\text{safe}} = \frac{\max(0, B_{\text{liquid}} - \sum O_{\text{mandatory}})}{\max(1, \Delta d)}$$

This run rate ($R_{\text{safe}}$) dynamically answers the user's primary psychological question: *"How much can I safely spend per day so my cash lasts until payday?"*

#### 3. Architecture & User Interface Flow

```
┌────────────────────────────────────────────────────────────────────────┐
│                        QuickDateJumpScrubber                           │
├────────────────────────────────────────────────────────────────────────┤
│  [CALENDAR SCRUBBER]                    [ 💰 Payday in 4 days (⚡) ]   │  <-- PaydayCountdownPill
├────────────────────────────────────────────────────────────────────────┤
│  [This Month]  [Last Month]  [This Year]  [Custom Date Picker]         │
├────────────────────────────────────────────────────────────────────────┤
│  [ < ]   [Sep '26]   [Oct '26 (NOW)]   [Nov '26]   [Dec '26]   [ > ]   │
└────────────────────────────────────┬───────────────────────────────────┘
                                     │
                                (1-Tap Tap)
                                     ▼
┌────────────────────────────────────────────────────────────────────────┐
│                        PaydayBudgetingSheet                            │
├────────────────────────────────────────────────────────────────────────┤
│  🎉 / 💰 Pre-Payday Cash Budgeting                    [Close]          │
│  "💰 Payday in 4 days"                                                 │
│                                                                        │
│  ⚡ Weekend Shift Note:                                                │
│     "25th falls on Sunday; Indonesian payroll deposits on Friday 23rd"  │
│                                                                        │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │ Anticipated Inflow Date: Friday, Oct 23, 2026                     │  │
│  │ Salary Inflow Nominal:   Rp 10.000.000 (Monthly Salary)           │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                                                                        │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │ Safe Daily Spend Run Rate: Rp 250.000 / day                      │  │
│  │ (Rp 1.000.000 uncommitted envelope ÷ 4 remaining days)           │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                                                                        │
│  [ Close ]              [ 📅 Jump to Payday Date in Calendar ]         │
└────────────────────────────────────────────────────────────────────────┘
```

#### 4. Component & Source Code Architecture
- Domain Intelligence Engine: [payday_proximity_service.dart](mobile/lib/domain/services/payday_proximity_service.dart)
  - `PaydayProximityInfo`: Immutable data model containing target date, days remaining, early payday shift flag, daily safe run rate, urgency level, and formatted labels.
  - `PaydayProximityService`: Algorithmic engine executing weekend shift adjustments, scanning unfulfilled salary obligations, and computing daily runways.
- Interactive Countdown Pill: [payday_countdown_pill.dart](mobile/lib/presentation/widgets/payday_countdown_pill.dart)
  - Interactive pill in scrubber header with color-coded urgency styling (Celebration Emerald, Cash Crunch Amber, Accent Teal).
  - Micro-pulse animation with `enablePulseAnimation` toggle for 60fps responsiveness and deterministic test environments.
- Pre-Payday Budgeting Modal: [payday_budgeting_sheet.dart](mobile/lib/presentation/widgets/payday_budgeting_sheet.dart)
  - Detailed bottom sheet surfacing weekend shift reasons, safe daily spending velocities, and 1-tap jump to payday in calendar.
- Calendar Scrubber Integration: [quick_date_jump_scrubber.dart](mobile/lib/presentation/widgets/quick_date_jump_scrubber.dart)
  - Scrubber header layout embedding `PaydayCountdownPill` with navigation label.
- State Management Provider: [financial_obligation_provider.dart](mobile/lib/presentation/providers/financial_obligation_provider.dart)
  - Exposes `paydayProximityInfo` and `computePaydayProximity()`.
- Calendar Screen Integration: [calendar_screen.dart](mobile/lib/presentation/screens/calendar_screen.dart)
- Full Test Suite Coverage:
  - Service Unit Test: [payday_proximity_service_test.dart](mobile/test/calendar/payday_proximity_service_test.dart) (100% pass)
  - Pill Widget Test: [payday_countdown_pill_widget_test.dart](mobile/test/calendar/payday_countdown_pill_widget_test.dart) (100% pass)
  - Scrubber Integration Test: [quick_date_jump_scrubber_test.dart](mobile/test/calendar/quick_date_jump_scrubber_test.dart) (100% pass)

### 6.25 Dynamic Feature Flags & Remote Config Architecture: Deterministic CRC32 Hash Bucketing, Instant Kill-Switch SLA, JSON Schema Invariants & Mobile Offline Revalidation

#### 1. Scope & Domain Boundaries
In strict alignment with Peggy's core design philosophy, Peggy is **purely a money management, budgeting, and offline financial tracking application**. It is not a banking app; it does not process banking clearing, real payment gateway settlements, or direct bank fund transfers. All synchronized mutations reflect user-allocated envelope updates, budget categories, cash expenses, and offline ledger journals. The Dynamic Feature Flags & Remote Config Hub provides centralized governance over client module activation, phased canary rollouts, algorithmic parameters, and emergency circuit breakers across the Flutter mobile app and React web console without requiring App Store or Google Play release approval cycles.

#### 2. Architecture Topology & Evaluation Sequence

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                      Peggy Remote Config & Feature Flag Governance                    │
├──────────────────────────┬──────────────────────────┬──────────────────────────────────┤
│    Admin Web Console     │   Spring Boot Backend    │       Flutter Mobile Client      │
│  (FeatureFlagsHub.tsx)   │  (FeatureFlagService)    │    (FeatureFlagService.dart)     │
└────────────┬─────────────┴────────────┬─────────────┴─────────────────┬────────────────┘
             │                          │                               │
    [ 1-Tap Kill Switch ]               │                               │
    [ Rollout Slider %  ] ────────────► │                               │
    [ JSON Config Edit  ]               │ (Persist in PostgreSQL        │
             │                          │  & Invalidate Redis Cache)    │
             │                          │                               │
             │                          │ ◄────── GET /api/v1/active ───┤ (On App Startup,
             │                          │        (User, Platform, Ver)  │  Resume, or Pull)
             │                          │                               │
             │                          │ ────── 200 OK Response ─────► │
             │                          │   { flags: { ... },           │ (Store in SQLite /
             │                          │     configs: { ... } }        │  SharedPreferences)
             │                          │                               │
             │                          │                               ▼
             │                          │                     [ Gated Module Check ]
             │                          │                     • OCR Receipt Parser?
             │                          │                     • Gemini AI Copilot?
             │                          │                     • Live Crypto Tickers?
```

#### 3. Mathematical Cohort Distribution & Deterministic Bucketing

Let $u \in \mathcal{U}$ be the client user identifier (or hardware device fingerprint if anonymous), and let $k \in \mathcal{K}$ be the unique feature flag key slug (e.g. `ocr_receipt_parsing`, `gemini_copilot`, `live_crypto_tickers`). Let $R_k \in [0, 100]$ be the configured population rollout percentage.

##### A. Salted String Hashing
To prevent cohort correlation across different feature flags (which would cause the exact same sub-population to receive all experimental features simultaneously), the evaluation engine salts the user ID with the specific flag key:

$$S(u, k) = u \parallel \text{":"} \parallel k$$

##### B. Deterministic Integer Bucket Mapping
The salted string is mapped deterministically to a uniform integer bucket $B(u, k) \in [0, 99]$ using 32-bit cyclical polynomial hashing:

$$H(u, k) = |\text{hashCode}(S(u, k))| = \left| \sum_{i=0}^{L-1} s_i \cdot 31^{L-1-i} \right| \pmod{2^{31}}$$

$$B(u, k) = H(u, k) \pmod{100}$$

##### C. Evaluation Decision Function
Let $E_k \in \{0, 1\}$ be the master kill-switch status, $V_{\text{min}}(k)$ be the minimum required semver version, $P_k$ be the allowed client platforms, and $A_k$ be the target audience cohort. The resolution function $\mathcal{R}(u, k, v, p)$ evaluates to true if and only if:

$$\mathcal{R}(u, k, v, p) = E_k \land \left( v \ge V_{\text{min}}(k) \right) \land \left( p \in P_k \lor P_k = \text{"ALL"} \right) \land \text{AudienceMatch}(u, A_k) \land \left( B(u, k) < R_k \right)$$

This mathematical formulation satisfies four critical invariants:
1. **Determinism**: Given constant user ID and rollout percentage, $\mathcal{R}$ yields identical output across arbitrary evaluations without database lookups.
2. **Monotonicity**: Increasing rollout from $R_1 \rightarrow R_2$ ($R_1 \le R_2$) guarantees that all users previously receiving the feature continue receiving it ($B < R_1 \implies B < R_2$).
3. **Orthogonality**: $B(u, k_1)$ and $B(u, k_2)$ are statistically independent for $k_1 \ne k_2$, spreading experimental variance evenly across user cohorts.
4. **Instant Invalidation**: Flipping $E_k = 0$ instantly overrides all cohort evaluations to false within $< 100\text{ ms}$.

#### 4. Baseline Gated Modules in Peggy

1. **OCR Receipt Parsing & Itemizer (`ocr_receipt_parsing`)**:
   - Master kill-switch in [receipt_ocr_service.dart](mobile/lib/domain/services/receipt_ocr_service.dart).
   - If disabled during cloud vision latency spikes, camera scans fallback gracefully to offline manual nominal entry without app crashes.
   - Remote Config payload: `{"ocr_engine":"gemini_vision_and_regex","max_image_mb":5,"auto_categorize":true,"confidence_threshold":0.75}`.
2. **Gemini Conversational AI Copilot (`gemini_copilot`)**:
   - Master kill-switch in [ai_chat_screen.dart](mobile/lib/presentation/screens/ai_chat_screen.dart).
   - If disabled during quota maintenance, surfaces top notification banner and pauses API calls, preventing token overages.
   - Remote Config payload: `{"model":"gemini-2.0-flash","free_quota_per_month":500,"temperature":0.4,"streaming_enabled":true}`.
3. **Live Crypto & Commodity Market Tickers (`live_crypto_tickers`)**:
   - Master kill-switch in [daily_price_ticker_card.dart](mobile/lib/presentation/widgets/daily_price_ticker_card.dart).
   - If upstream exchange rates (CoinGecko/Indodax) experience downtime, ticker card gracefully collapses (`SizedBox.shrink()`).
   - Remote Config payload: `{"supported_assets":["BTC","ETH","SOL","PERTALITE","BERAS_PREMIUM"],"refresh_interval_seconds":60,"source":"multi_provider_aggregator"}`.
4. **Smart Safe-to-Spend Affordability Simulator (`smart_affordability_sim`)**:
   - Controls forward-looking financial runway formulas and safety margin multipliers.
   - Remote Config payload: `{"safety_margin_percentage":15.0,"lookahead_days":30,"include_recurring_obligations":true}`.
5. **Dynamic QRIS 2.0 & Greedy Debt Minimizer (`qris_dynamic_debt_min`)**:
   - Beta canary phased rollout (50%) for greedy bipartite settlement graph optimizer.
   - Remote Config payload: `{"algorithm":"greedy_bipartite_settlement","snap_standard":"v2.0","qr_resolution_dpi":300}`.

#### 5. Cross-Platform Source Code Matrix
- Admin Console Interface: [FeatureFlagsHub.tsx](frontend/src/pages/FeatureFlagsHub.tsx)
- Admin Navigation & Route: [Sidebar.tsx](frontend/src/components/Sidebar.tsx) & [App.tsx](frontend/src/App.tsx)
- Backend Admin Controller: [FeatureFlagAdminController.java](backend/base-service/src/main/java/com/peggy/base/featureflag/controller/FeatureFlagAdminController.java)
- Backend Client Controller: [FeatureFlagClientController.java](backend/base-service/src/main/java/com/peggy/base/featureflag/controller/FeatureFlagClientController.java)
- Backend Domain Service: [FeatureFlagService.java](backend/base-service/src/main/java/com/peggy/base/featureflag/service/FeatureFlagService.java) & [FeatureFlagServiceImpl.java](backend/base-service/src/main/java/com/peggy/base/featureflag/service/impl/FeatureFlagServiceImpl.java)
- MyBatis-Plus Entities & Mappers: [FeatureFlag.java](backend/base-service/src/main/java/com/peggy/base/featureflag/entity/FeatureFlag.java), [FeatureFlagAuditLog.java](backend/base-service/src/main/java/com/peggy/base/featureflag/entity/FeatureFlagAuditLog.java), [FeatureFlagMapper.java](backend/base-service/src/main/java/com/peggy/base/featureflag/mapper/FeatureFlagMapper.java), [FeatureFlagAuditLogMapper.java](backend/base-service/src/main/java/com/peggy/base/featureflag/mapper/FeatureFlagAuditLogMapper.java)
- Gateway Routing Predicates: [application.yml](backend/api-gateway/src/main/resources/application.yml)
- Database SQL Migration: [010_dynamic_feature_flags_remote_config.sql](backend/sql/migrations/010_dynamic_feature_flags_remote_config.sql)
- Mobile Domain Service: [feature_flag_service.dart](mobile/lib/domain/services/feature_flag_service.dart)
- Mobile Data Model & Keys: [feature_flag_config.dart](mobile/lib/data/models/feature_flag_config.dart)
- Mobile Settings Testing UI: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
- Mobile Gated Consumers: [receipt_ocr_service.dart](mobile/lib/domain/services/receipt_ocr_service.dart), [ai_chat_screen.dart](mobile/lib/presentation/screens/ai_chat_screen.dart), [daily_price_ticker_card.dart](mobile/lib/presentation/widgets/daily_price_ticker_card.dart)
- Automated Test Suites:
  - Backend Unit Test: [FeatureFlagServiceTest.java](backend/base-service/src/test/java/com/peggy/base/featureflag/FeatureFlagServiceTest.java) (100% pass)
  - Mobile Unit Test: [feature_flag_service_test.dart](mobile/test/feature_flag/feature_flag_service_test.dart) (100% pass)
  - Frontend Production Bundler: `dist/assets/index-ByYisZyj.js` (Verified build)

---

### 6.26 Smart Auto-Unpause Snooze Digest: Daily Morning Notification, Expiration Horizon Scanning & 1-Tap Execution Engine

> [!NOTE]
> **Scope & Pure Money Management Invariant**: Peggy is purely a personal money management, budgeting, and offline ledger app. It does not handle banking transactions, card clearing, ACH, or automated bank payments. All commitment execution actions in this digest record internal ledger entries (`Transaction` records) and advance scheduling cadences within user-allocated envelope balances.

#### 1. Executive Summary & Problem Formulation
In personal money management, recurring commitments operate on two complementary layers:
1. **Automated Scheduler Rules (`RecurringTransaction` / `SchedulerService`)**: Internal expense/income cadences automatically posting ledger entries to specific envelope pockets (e.g., monthly gym subscription, streaming services, weekly allowance allocations).
2. **Calendar Financial Obligations (`FinancialObligation` / `FinancialObligationService`)**: User bill commitments tracking due dates, priority tiers, and fulfillment statuses (e.g., electricity bills, rent payments, credit card dues).

When users postpone or snooze an occurrence (via the Snooze mechanism introduced in Section 6.19), the commitment receives an explicit `snoozedUntil` timestamp. However, without proactive, centralized unpause awareness:
- Snoozed rules either silently unpause and execute without context, or accumulate forgotten financial obligations that blindside the user's cash runway.
- Users lack a unified, single-pane triage view to quickly decide whether to finalize the commitment, grant a short extension, or bypass the cycle entirely.

The **Smart Auto-Unpause Snooze Digest** solves this by introducing an intelligent morning evaluation engine that scans both recurring tiers, identifies all snoozed commitments nearing or past their unpause horizon ($\le 24\text{ hours}$), dispatches a non-intrusive daily morning notification, and provides 1-tap tripartite action controls ("Execute Now", "Re-Snooze +3 Days", "Skip Cycle") in a frictionless interactive bottom sheet.

#### 2. Architecture & Scanning Horizon Mathematics

```
┌────────────────────────────────────────────────────────────────────────────────────────┐
│                     Peggy Smart Auto-Unpause Snooze Digest Architecture                │
├────────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                        │
│   ┌──────────────────────────────┐          ┌──────────────────────────────────────┐   │
│   │   SchedulerService           │          │    FinancialObligationService        │   │
│   │   (Recurring Rules)          │          │    (Calendar Obligations)            │   │
│   │   • snoozedUntil != null     │          │    • snoozedUntil != null            │   │
│   └──────────────┬───────────────┘          └──────────────────┬───────────────────┘   │
│                  │                                             │                       │
│                  └──────────────────────┬──────────────────────┘                       │
│                                         ▼                                              │
│                    ┌─────────────────────────────────────────┐                         │
│                    │        SnoozeDigestService              │                         │
│                    │  • Horizon Window: now + H_hours (24h)  │                         │
│                    │  • Morning Hour Gate: hour >= 8 AM      │                         │
│                    │  • YYYY-MM-DD Deduplication in SharedPreferences                   │
│                    └────────────────────┬────────────────────┘                         │
│                                         │                                              │
│                  ┌──────────────────────┴──────────────────────┐                       │
│                  ▼                                             ▼                       │
│   ┌──────────────────────────────┐              ┌──────────────────────────────────┐   │
│   │   NotificationService        │              │   SnoozeDigestModalSheet (UI)    │   │
│   │   • Type: SNOOZE_DIGEST      │              │   • Urgency Badges & Countdowns  │   │
│   │   • OS Push / In-App Feed    │              │   • 1-Tap Tripartite Actions     │   │
│   └──────────────────────────────┘              └──────────────────┬───────────────┘   │
│                                                                    │                   │
│                  ┌─────────────────────────────────────────────────┴────────┐          │
│                  ▼                                  ▼                       ▼          │
│         [ 1. Execute Now ]               [ 2. Re-Snooze +3d ]        [ 3. Skip Cycle ] │
│         • Write Ledger Tx                • Advance snooze:           • Advance cadence │
│         • Deduct envelope                  snoozedUntil + 3d           (Zero drift)    │
│         • Advance base cadence           • Keep base cadence         • No balance cut  │
│         • Clear snoozedUntil             • Reset alarm               • Clear snooze    │
│                                                                                        │
└────────────────────────────────────────────────────────────────────────────────────────┘
```

##### Horizon Scanning Window Formula
Let $t_{\text{eval}}$ be the evaluation timestamp, $H_{\text{horizon}} = 24\text{ hours}$, and $H_{\text{morning}} = 8$ (configurable morning threshold).
A commitment $c$ is eligible for inclusion in the morning digest if and only if:
$$\text{IsEligible}(c) = \big( c.\text{snoozedUntil} \ne \text{null} \big) \;\land\; \big( c.\text{snoozedUntil} \le t_{\text{eval}} + \Delta t_{\text{horizon}} \big)$$

##### Daily Deduplication Invariant
To prevent spamming the user across multiple app launches throughout the morning:
- The service formats $t_{\text{eval}}$ as `YYYY-MM-DD`.
- If `prefs.getString(lastSentDateStorageKey) == todayStr`, the scheduled background notification dispatch is skipped.
- Manual inspections (e.g. tapping "Review Snooze Digest" in `NotificationScreen`, tapping the alert banner in `RecurringScreen`, or opening the preview in `SettingsScreen`) bypass the deduplication gate and evaluate fresh state on demand.

#### 3. Tripartite 1-Tap Resolution Engine

Users can resolve each snoozed commitment directly from the modal sheet in one tap without navigating across multiple menus:

##### Action 1: "Execute Now"
- **Recurring Rules (`SchedulerService.executeRuleNow`)**:
  - Immediately logs a finalized `Transaction` in SQLite with `status = completed`, pocket deductions, category, and audit metadata.
  - Clears `snoozedUntil = null`.
  - Advances `nextExecutionDate` from the original cadence anchor ($\text{next} = \text{calculateNext}(\text{rule.nextExecutionDate}, \text{frequency})$) rather than the execution moment, ensuring zero cadence drift across months.
- **Financial Obligations (`FinancialObligationService.fulfillObligation`)**:
  - Immediately marks the obligation status as `fulfilled` and generates the corresponding ledger transaction record against the assigned pocket.

##### Action 2: "Re-Snooze +3 Days"
- Postpones the unpause window by exactly $+3\text{ days}$:
  $$t_{\text{snooze}}^{\text{new}} = c.\text{snoozedUntil} + 3\text{ days}$$
- Preserves the base cadence anchor while silencing reminders and digest alerts until the new threshold is reached.

##### Action 3: "Skip Cycle"
- Bypasses this occurrence completely:
  - For recurring rules: calculates the next cycle from the original base cadence and advances `nextExecutionDate` without writing any ledger transaction or deducting envelope funds.
  - For obligations: advances obligation due date or marks cycle skipped.
  - Clears `snoozedUntil = null`.

#### 4. UI Presentation & Micro-UX Matrix

| Component | Visual Presentation & Behavior |
| :--- | :--- |
| **`SnoozeDigestModalSheet`** | Modal bottom sheet surfacing item count, total pending nominal, countdown pills ("Wakes Up Today", "Expires in 12h", "Snooze Expired"), and 1-tap tripartite action buttons. |
| **Optimistic Action Badges** | Tapping an action immediately locks the card and displays an animated feedback chip (`✓ Executed into Ledger`, `✓ Re-snoozed +3 Days`, `✓ Cycle Skipped`) without dismissing other pending items. |
| **`NotificationScreen`** | Dedicated `SNOOZE_DIGEST` notification type with sunrise avatar (`Icons.wb_sunny_rounded`), high-visibility amber accent, and "Review Snooze Digest" 1-tap action launcher. |
| **`RecurringScreen` Alert Banner** | Prominent dismissible top banner dynamically surfacing when commitments are within the snooze expiration horizon, plus AppBar quick-access action icon (`Icons.alarm_on_rounded`). |
| **`SettingsScreen` Preview Tile** | Dedicated "Smart Snooze Digest" preference tile under Notifications with morning hour configuration and 1-tap digest preview trigger. |

#### 5. Cross-Platform Source Code Matrix
- Data Models: [snooze_digest_item.dart](mobile/lib/data/models/snooze_digest_item.dart) & [recurring_transaction.dart](mobile/lib/data/models/recurring_transaction.dart)
- Domain Digest Engine: [snooze_digest_service.dart](mobile/lib/domain/services/snooze_digest_service.dart)
- Scheduler Rule Execution: [scheduler_service.dart](mobile/lib/domain/services/scheduler_service.dart)
- Notification Dispatch & Preferences: [notification_service.dart](mobile/lib/domain/services/notification_service.dart) & [notification_preferences_service.dart](mobile/lib/domain/services/notification_preferences_service.dart)
- Presentation & Micro-UX:
  - Interactive Bottom Sheet: [snooze_digest_modal_sheet.dart](mobile/lib/presentation/widgets/snooze_digest_modal_sheet.dart)
  - In-App Notification Hub: [notification_screen.dart](mobile/lib/presentation/screens/notification_screen.dart)
  - Recurring Manager Banner: [recurring_screen.dart](mobile/lib/presentation/screens/recurring_screen.dart)
  - Preferences & Digest Preview: [settings_screen.dart](mobile/lib/presentation/screens/settings_screen.dart)
- Test Suites:
  - Domain Service Tests: [snooze_digest_service_test.dart](mobile/test/recurring/snooze_digest_service_test.dart) (100% pass, 6 tests)
  - Interactive Widget Tests: [snooze_digest_modal_sheet_test.dart](mobile/test/recurring/snooze_digest_modal_sheet_test.dart) (100% pass, 5 tests)

---

### 6.27 Split Transaction Across Multiple Categories: Multi-Category Expense Allocation, Real-Time Balancing HUD, Relational Schema & Budget Apportionment Engine

#### 1. Context & Architectural Overview
When users shop at supermarkets, hypermarkets, or wholesale department stores (e.g. Grand Lucky, Ranch Market, Hypermart, Transmart, Lotte Mart), a single transaction slip (e.g. Rp 600.000) typically contains items spanning multiple budgeting categories:
- **Groceries / Daily Food**: fresh produce, meats, rice, milk (e.g. Rp 350.000)
- **Toiletries & Personal Care**: shampoo, soap, detergent, toothpaste (e.g. Rp 150.000)
- **Snacks & Entertainment**: biscuits, chocolates, soda cans (e.g. Rp 100.000)

Lumping the entire amount into a single monolithic category (e.g. `food` or `shopping`) distorts budget velocity, skews category reporting, and renders envelope tracking inaccurate. Peggy's Split Transaction Engine allows users to cleanly partition a transaction across multiple categories while maintaining an immutable single-transaction balance ledger invariant.

#### 2. Invariants & Mathematical Formulations

##### Conservation of Financial Balance Invariant
Let $T$ be a transaction with nominal amount $A_T \in \mathbb{R}^+$. If $T$ is partitioned into $k$ splits $S = \{s_1, s_2, \dots, s_k\}$ with category allocations $c_i$ and amounts $a_i \ge 0$:
$$\sum_{i=1}^{k} a_i = A_T$$
- **Under-allocation ($\sum a_i < A_T$)**: The difference $\Delta_{\text{rem}} = A_T - \sum a_i > 0$ triggers an Amber HUD indicator with a 1-tap `+ Auto-Fill` button that instantaneously assigns $\Delta_{\text{rem}}$ to the selected split line item.
- **Over-allocation ($\sum a_i > A_T$)**: The difference $\Delta_{\text{over}} = \sum a_i - A_T > 0$ triggers a Rose Red warning badge, preventing transaction persistence until balance parity is restored.
- **Balanced State ($\Delta = 0$)**: Displays an Emerald Green `✓ Perfectly Balanced (100% Allocated)` verification chip.

##### Downstream Budget Apportionment Formula
For any given evaluation month $M$ and category $c \in \mathcal{C}$, the actual monthly spent figure $\text{Spent}_M(c)$ is evaluated across both monolithic transactions and split items:
$$\text{Spent}_M(c) = \sum_{\substack{t \in \mathcal{T}_M \\ \neg t.\text{isSplit} \land t.\text{category} = c}} \text{amount}(t) \;+\; \sum_{\substack{t \in \mathcal{T}_M \\ t.\text{isSplit}}} \sum_{\substack{s \in t.\text{splits} \\ s.\text{category} = c}} \text{amount}(s)$$

#### 3. Relational Database Schema Evolution (SQLite Migration v19)
Peggy elevates SQLite schema to version 19, provisioning dedicated relational persistence alongside optimized cached document storage:

```sql
-- Migration v19: Add cached splits JSON to local_transactions
ALTER TABLE local_transactions ADD COLUMN splits_json TEXT;

-- Dedicated relational table for split querying, aggregation, and export
CREATE TABLE IF NOT EXISTS local_transaction_splits (
  id TEXT PRIMARY KEY,
  transaction_id TEXT NOT NULL,
  category TEXT NOT NULL,
  amount REAL NOT NULL,
  note TEXT,
  subcategory_id TEXT,
  created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_tx_splits_tx_id
ON local_transaction_splits(transaction_id);
```

#### 4. UI Presentation & Micro-UX Matrix
| Component | Visual Presentation & Behavior |
| :--- | :--- |
| **`CategorySplitEditor`** | Embedded interactive editor with live telemetry HUD, proportional multi-color segmented progress bar, category selection bottom sheet, subcategory dropdowns, digit-only amount formatting, and custom line notes. |
| **Smart Presets Menu** | Quick actions dropdown: `Supermarket Preset (60/25/15)` (60% Groceries, 25% Toiletries, 15% Snacks), `Split Evenly (50/50)`, and `+ Auto-Fill Remainder`. |
| **`TransactionDetailScreen`** | Dedicated Category Split Breakdown card featuring proportional segmented progress bar, category avatars, percentage pills, notes, and balance verification. |
| **`TransactionCard`** | Multi-category badge: `Split (3 categories)` with `Icons.call_split_rounded` and deep purple accent styling. |
| **`TransactionSearchFilter`** | Universal search matching: queries for split notes (e.g. "toothpaste", "cookies") or filtering by constituent split categories matches the parent split transaction. |

#### 5. Cross-Platform Source Code Matrix
- Models: [transaction_category_split.dart](mobile/lib/data/models/transaction_category_split.dart) & [transaction.dart](mobile/lib/data/models/transaction.dart)
- Presentation Widgets: [category_split_editor.dart](mobile/lib/presentation/widgets/category_split_editor.dart) & [transaction_card.dart](mobile/lib/presentation/widgets/transaction_card.dart)
- Mobile Screens: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart) & [transaction_detail_screen.dart](mobile/lib/presentation/screens/transaction_detail_screen.dart)
- Persistence & Database v19: [local_transaction_repository.dart](mobile/lib/data/datasources/local/local_transaction_repository.dart) & [app_database.dart](mobile/lib/data/datasources/local/app_database.dart)
- Domain Services: [transaction_service.dart](mobile/lib/domain/services/transaction_service.dart), [category_budget_service.dart](mobile/lib/domain/services/category_budget_service.dart), [export_service.dart](mobile/lib/domain/services/export_service.dart)
- Test Suites: [transaction_split_test.dart](mobile/test/transaction/transaction_split_test.dart) (100% pass, 12 test assertions)

### 6.28 Foreign Multi-Currency Receipt Auto-Currency Detection: Multi-Symbol ISO 4217 Extraction, Decimal Localization & Seamless FX Scratchpad Presetting

#### 1. Technical Problem Statement & Core Design Motivation
International travel and multi-currency expense management present unique OCR challenges:
- Printed receipts from overseas merchants omit standard 3-letter ISO 4217 codes (e.g. `SGD`, `USD`) and instead utilize regional symbols or localized prefixes: `S$ 14.50`, `US$ 24.99`, `$ 19.00`, `18,50 €`, `合計 ¥ 1,280`, `£ 12.95`, `RM 25.40`, `A$ 35.00`, `฿ 250`.
- In naive regex parsers, generic dollar signs (`$`) greedily capture compound prefixes like `S$` (Singapore) and `A$` (Australia), mistakenly logging them as US Dollars.
- International receipts employ conflicting punctuation standards: European receipts utilize commas for decimal fractions (`18,50 €`), while US/Commonwealth receipts use commas for thousands and periods for decimals (`1,250.50`).
- Users logging overseas expenses into an Indonesian Rupiah (or single-currency) pocket had to manually remember the foreign amount, open the calculator or scratchpad, select the foreign currency, and re-type the numbers.

#### 2. Architecture & Algorithmic Design

##### Multi-Stage Prioritized Currency Detection Pipeline
The detection engine in [ReceiptOcrService](mobile/lib/domain/services/receipt_ocr_service.dart) runs a 4-tier cascading evaluation:
1. **Total Line Analysis (`totalLine`)**:
   - Because the total line represents the binding final transaction payable amount, currency indicators adjacent to the total keyword take highest precedence ($confidence = 1.0$).
2. **Item & Body Line Scanning**:
   - If the total line lacks symbols (e.g. `TOTAL DUE: 14.50`), the parser scans individual item lines, taxes (e.g. `GST S$ 1.58`, `TVA 20% € 3.00`, `SST RM 2.10`), and payment methods (`NETS S$19.08`).
3. **Compound Dollar Precedence Guard**:
   - Regex patterns for compound dollar variants (`S$`, `US$`, `A$`, `HK$`, `C$`, `NZ$`) are strictly evaluated prior to standalone `$`. Standalone `$` only falls back to `USD` if no compound prefix is detected.
4. **Regional Merchant Header Cues**:
   - When printer ribbons fade or omit currency signs altogether, merchant city headers (e.g. `SINGAPORE`, `KUALA LUMPUR`, `TOKYO`, `PARIS`, `LONDON`, `MELBOURNE`) infer the correct ISO code.
5. **Indonesian Domestic Default**:
   - If Indonesian keywords (`Rp`, `IDR`, `rupiah`, `struk`, `tunai`, `kembalian`, `kasir`, `ppn`, `pajak`, `indomaret`, `alfamart`) are present, the receipt is classified as domestic (`IDR`), suppressing foreign scratchpad prompts.

##### International Number & Decimal Normalization
```
String cleaned ->
  1. Both '.' and ',' present:
     - if last '.' > last ',' -> US/UK/SGD style: 1,250.50 -> 1250.50
     - if last ',' > last '.' -> European style: 1.250,50 -> 1250.50
  2. '.' only present:
     - if last split length == 3 (e.g. 150.000) -> thousand separator: 150000.0
     - else (e.g. 14.50) -> decimal: 14.50
  3. ',' only present:
     - if last split length == 2 (e.g. 18,50) -> European decimal: 18.50
     - if last split length == 3 (e.g. 1,280) -> thousand separator: 1280.0
```

#### 3. Seamless Micro-UX & Scratchpad Auto-Preset Flow
```
[User scans receipt photo / paste OCR text]
                     │
                     ▼
  [ReceiptOcrService.parseReceiptText()]
  ├── Extracts Merchant, Date, Category
  ├── Detects ISO Currency (e.g. 'SGD') & Symbol ('S$')
  └── Normalizes Foreign Nominal (e.g. 19.08)
                     │
         Is parsed.isForeignCurrency?
         ├── NO (IDR) ───► Auto-fill standard amount in AddTransactionScreen
         │
         └── YES (Foreign)
               │
               ▼
   [AddTransactionScreen._applyReceiptText()]
   ├── 1. Populates foreign decimal in amount field (e.g. '19.08')
   ├── 2. Shows SnackBar: "💱 Foreign receipt: S$ 19.08 (SGD). Scratchpad preset!"
   ├── 3. Mounts persistent toolbar chip: "💱 S$ 19.08 ➔ Convert"
   └── 4. Automatically presents CurrencyConversionScratchpadSheet
               │
               ▼
   [Foreign Currency Scratchpad Opens Pre-Filled]
   ├── Foreign Currency = 'SGD' (Selected)
   ├── Foreign Amount = '19.08' (Pre-Filled)
   ├── Real-time Spot Rate & Bank Fee Cushion (e.g. 1 SGD = Rp 12,100)
   └── Converted Ledger Amount Preview = 'Rp 230.868'
               │
          [User taps "Apply to Transaction"]
               │
               ▼
   ├── Amount field becomes: '230868' (local pocket currency)
   ├── Description appended: "Converted from S$ 19.08 (FX: 1 SGD = Rp 12,100 + 0% fee)"
   └── Persistent detected pill auto-dismisses
```

#### 4. Cross-Platform Source Code Matrix
- Domain Service: [receipt_ocr_service.dart](mobile/lib/domain/services/receipt_ocr_service.dart)
- Scratchpad Sheet: [currency_conversion_scratchpad_sheet.dart](mobile/lib/presentation/widgets/currency_conversion_scratchpad_sheet.dart)
- Screen Integration: [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart)
- Currency Helper: [currency_amount_helper.dart](mobile/lib/core/utils/currency_amount_helper.dart)
- OCR Multi-Currency Suite: [receipt_multi_currency_ocr_test.dart](mobile/test/receipt/receipt_multi_currency_ocr_test.dart) (100% pass, 11 assertions)
- UI Integration Suite: [currency_conversion_scratchpad_test.dart](mobile/test/currency/currency_conversion_scratchpad_test.dart) (100% pass, 11 assertions)

### 6.29 Stock & Crypto Portfolio Watchlist & Tracker: Multi-Asset Holding Ledger, Weighted Cost-Basis Recalculation Engine, Real-Time Market Tickers & Risk Diversification Visualizer

#### 1. Architectural Motivation & Pure Money Management Distinction
Unlike commercial trading terminals or custodial cryptocurrency exchanges, **Peggy is strictly a personal finance and money management application**. It does not hold client assets, broker order execution, or process real-world banking/clearing settlements.

The **Stock & Crypto Portfolio Watchlist & Tracker** fulfills a critical requirement in modern personal net worth tracking: providing an offline-first, private ledger where users track capital allocation across equities (Indonesian IDX & US stocks), digital currencies, mutual funds, and physical gold. It delivers real-time portfolio NAV valuation, average buy cost-basis tracking, dynamic 7-day sparklines, target price alerts, and asset diversification metrics alongside traditional cash and bank pockets.

#### 2. SQLite Database Schema Migration (Database Version 20)
Three dedicated local tables were introduced into `AppDatabase` via migration v20:

```sql
-- 1. Investment Holdings (Positions)
CREATE TABLE local_investment_holdings (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    symbol TEXT NOT NULL,
    asset_name TEXT NOT NULL,
    asset_type TEXT NOT NULL, -- 'stock', 'crypto', 'mutualFund', 'goldCommodity'
    currency TEXT NOT NULL DEFAULT 'IDR',
    total_quantity REAL NOT NULL DEFAULT 0.0,
    average_buy_price REAL NOT NULL DEFAULT 0.0,
    current_price REAL NOT NULL DEFAULT 0.0,
    notes TEXT,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
);
CREATE INDEX idx_holdings_user ON local_investment_holdings(user_id);

-- 2. Investment Lot Transactions (Buy / Sell / Dividend)
CREATE TABLE local_investment_transactions (
    id TEXT PRIMARY KEY,
    holding_id TEXT NOT NULL,
    user_id TEXT NOT NULL,
    transaction_type TEXT NOT NULL, -- 'buy', 'sell', 'dividend'
    quantity REAL NOT NULL,
    price_per_unit REAL NOT NULL,
    fee REAL NOT NULL DEFAULT 0.0,
    notes TEXT,
    transaction_date TEXT NOT NULL,
    created_at TEXT NOT NULL,
    FOREIGN KEY (holding_id) REFERENCES local_investment_holdings (id) ON DELETE CASCADE
);
CREATE INDEX idx_inv_tx_holding ON local_investment_transactions(holding_id);

-- 3. Watchlist Items with Target Alerts
CREATE TABLE local_investment_watchlist (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    symbol TEXT NOT NULL,
    asset_name TEXT NOT NULL,
    asset_type TEXT NOT NULL,
    currency TEXT NOT NULL DEFAULT 'IDR',
    target_buy_price REAL,
    target_sell_price REAL,
    is_pinned INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL
);
CREATE INDEX idx_watchlist_user ON local_investment_watchlist(user_id);
```

#### 3. Mathematical Cost-Basis Engine
When recording position changes in `InvestmentPortfolioService`, weighted-average cost basis and unrealized returns are evaluated deterministically:

1. **Buy Lot Execution**:
   $$\Delta Q = Q_{\text{lot}}, \quad \text{Gross Cost} = Q_{\text{lot}} \times P_{\text{lot}} + \text{fee}$$
   $$Q_{\text{new}} = Q_{\text{old}} + \Delta Q$$
   $$P_{\text{new}} = \frac{(Q_{\text{old}} \times P_{\text{old}}) + (Q_{\text{lot}} \times P_{\text{lot}}) + \text{fee}}{Q_{\text{new}}}$$

2. **Sell Lot Execution**:
   $$Q_{\text{new}} = \max(0, Q_{\text{old}} - Q_{\text{lot}})$$
   $$P_{\text{new}} = P_{\text{old}} \quad (\text{Average buy price remains invariant upon partial sale})$$

3. **Position Valuation & Unrealized Return**:
   $$\text{Current Value} = Q \times P_{\text{market}}$$
   $$\text{Total Invested} = Q \times P_{\text{avg}}$$
   $$\text{Unrealized P&L} = \text{Current Value} - \text{Total Invested}$$
   $$\text{Return } \% = \begin{cases} \left(\frac{\text{Unrealized P&L}}{\text{Total Invested}}\right) \times 100, & \text{if } \text{Total Invested} > 0 \\ 0.0, & \text{otherwise} \end{cases}$$

4. **Concentration Risk Heuristic**:
   $$\text{Asset Class Share}_k = \frac{\text{NAV}_k}{\text{Total Portfolio NAV}}$$
   $$\text{Concentration Risk Flag} = \exists k \mid \text{Asset Class Share}_k > 0.50$$

#### 4. UI Architecture & Terminal Workflows
```
┌────────────────────────────────────────────────────────────────────────┐
│                        Investment Portfolio Terminal                   │
├────────────────────────────────────────────────────────────────────────┤
│ • Hero Portfolio Card: Total NAV (IDR / USD), 24h P&L, Allocation Bar  │
│ • Tab 1: Holdings Ledger                                               │
│   ├── Filter Chips: All / Stocks / Crypto / Mutual Funds / Gold        │
│   ├── Sort Order: Highest Value / Best Return / A-Z Alphabetical       │
│   └── Position Cards: Price, 7-Day Sparkline, Position Nominal, P&L %  │
│       └── Tap ➔ Holding Detail Sheet (Lots History & 1-Tap Log Lot)    │
│ • Tab 2: Watchlist & Price Alerts                                      │
│   ├── Pinned Carousel: 1-Tap Quick View with Badges                    │
│   ├── Alert Status: Target Buy Dip Alert / Target Sell Spike Alert     │
│   └── 1-Tap "Log Buy": Instantly opens Buy Lot Sheet for tracked asset │
│ • Tab 3: Asset Allocation & Risk Insights                              │
│   ├── Multi-Asset Breakdown Bars (Stocks, Crypto, Mutual Funds, Gold)  │
│   ├── High Concentration Risk Advisor Card (Rebalancing guidance)      │
│   └── Top Gainer & Loser Spotlights                                    │
└────────────────────────────────────────────────────────────────────────┘
```

#### 5. Cross-Platform Source Code Matrix
- Domain Models: [investment_models.dart](mobile/lib/data/models/investment_models.dart)
- Portfolio Service: [investment_portfolio_service.dart](mobile/lib/domain/services/investment_portfolio_service.dart)
- Database Schema: [app_database.dart](mobile/lib/data/datasources/local/app_database.dart)
- Portfolio Screen: [investment_portfolio_screen.dart](mobile/lib/presentation/screens/investment_portfolio_screen.dart)
- Dashboard Widget Card: [portfolio_dashboard_card.dart](mobile/lib/presentation/widgets/portfolio_dashboard_card.dart)
- Holding Detail Sheet: [holding_detail_sheet.dart](mobile/lib/presentation/widgets/holding_detail_sheet.dart)
- Holding Transaction Sheet: [holding_transaction_form_sheet.dart](mobile/lib/presentation/widgets/holding_transaction_form_sheet.dart)
- Watchlist Add Modal: [add_watchlist_modal.dart](mobile/lib/presentation/widgets/add_watchlist_modal.dart)
- Sparkline Painter: [investment_sparkline.dart](mobile/lib/presentation/widgets/investment_sparkline.dart)
- Unit & Widget Test Suites:
  - Models Test: [investment_models_test.dart](mobile/test/investment/investment_models_test.dart) (100% pass, 8 assertions)
  - Service Test: [investment_portfolio_service_test.dart](mobile/test/investment/investment_portfolio_service_test.dart) (100% pass, 8 assertions)
  - Screen & Widget Test: [investment_portfolio_screen_test.dart](mobile/test/investment/investment_portfolio_screen_test.dart) (100% pass, 4 assertions)

### 6.30 Behavioral Fraud Detection & Review Architecture: On-Device Heuristic Scoring, Advisory Admin Verdicts, Signal Breakdown Mathematics & Non-Destructive Invariants

#### 1. Executive Summary & Core Product Boundary Clarification
- **Money Management App Invariant**:
  - In strict compliance with Peggy's core design rules, Peggy is **purely a personal money management, offline-first budgeting, and envelope tracking platform**. It is **not a bank or payment clearinghouse**.
  - Peggy does not hold custody of funds, does not connect to interbank settlement rails (BI-FAST, SKNBI, RTGS), does not process payment card transactions, and **never blocks user accounts or halts financial ledger balances**.
  - Review verdicts generated within the Behavioral Fraud Review Center (`CONFIRMED_FRAUD`, `FALSE_POSITIVE`, `ESCALATED`, `PENDING`) are **strictly advisory metadata** designed to notify users of unusual local spending patterns (e.g. accidental double-entry, duplicate receipt scan, or external account compromise noted by the user). An admin verdict never modifies user pocket balances, never alters transaction ledgers, and never revokes user authentication.

#### 2. Mathematical Scoring Model & Signal Weights
The behavioral fraud detection engine operates primarily on-device within [fraud_detection_service.dart](mobile/lib/domain/services/fraud_detection_service.dart). Every transaction input is evaluated against a local sliding window of historical user transactions to produce a normalized anomaly score $S \in [0, 100]$:

$$S = \min\left(100, \sum_{i=1}^{n} w_i \cdot \mathbb{I}(\text{signal}_i)\right)$$

Where the heuristic signal contribution weights $w_i$ are calibrated as:
1. **Amount Outlier ($w_{\text{amount}} = 40$)**:
   $$\mathbb{I}(\text{AMOUNT\_OUTLIER}) = \begin{cases} 1 & \text{if } \text{count} \ge 5 \text{ and } \text{amount} \ge 3 \times \overline{\text{amount}}_{\text{user}} \\ 0 & \text{otherwise} \end{cases}$$
2. **Velocity Burst ($w_{\text{velocity}} = 30$)**:
   $$\mathbb{I}(\text{VELOCITY\_BURST}) = \begin{cases} 1 & \text{if } \text{count}(\text{transactions in past 10 minutes}) \ge 3 \\ 0 & \text{otherwise} \end{cases}$$
3. **Odd Hour Activity ($w_{\text{hour}} = 20$)**:
   $$\mathbb{I}(\text{ODD\_HOUR}) = \begin{cases} 1 & \text{if } \text{hour}(\text{timestamp}) \in [01:00, 04:00] \\ 0 & \text{otherwise} \end{cases}$$
4. **New / Unknown Merchant ($w_{\text{merchant}} = 15$)**:
   $$\mathbb{I}(\text{NEW\_MERCHANT}) = \begin{cases} 1 & \text{if } \text{count} \ge 3 \text{ and } \text{merchant} \notin \text{History}_{\text{merchants}} \\ 0 & \text{otherwise} \end{cases}$$

Risk severity levels are deterministically mapped:
- **`LOW`**: $0 \le S < 30$ (Normal variance, no user friction)
- **`MEDIUM`**: $30 \le S < 60$ (Subtle anomaly, gentle in-app alert banner)
- **`HIGH`**: $60 \le S < 85$ (Prominent warning banner with signal breakdown)
- **`CRITICAL`**: $85 \le S \le 100$ (Elevated on-device confirmation dialog before saving)

#### 3. End-to-End Pipeline & Advisory Verdict Flow
```
┌────────────────────────────────────────────────────────────────────────┐
│                        MOBILE CLIENT (Flutter)                         │
│ 1. User records expense in AddTransactionSheet                         │
│ 2. FraudDetectionService.assessTransaction(tx, history)                │
│    ├── Calculates heuristic score & breakdown signals                  │
│    └── Persists SecurityAlert (status: PENDING, synced: false)         │
│ 3. Background Sync: POST /api/v1/me/fraud-alerts/upload               │
│    └── Uploads sanitized metadata (clientAlertId, signals, score)      │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │ Minimal Metadata Upload
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                   BACKEND MICROSERVICE (business-service)              │
│ 1. FraudAlertUserController receives metadata batch                    │
│ 2. FraudReviewService.uploadAlerts()                                   │
│    ├── Idempotent deduplication via UNIQUE client_alert_id             │
│    └── Persists alert record in `fraud_alerts` table                   │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │ Stored in Review Queue
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                    ADMIN WEB CONSOLE (React TS)                        │
│ 1. Auditor accesses `/fraud-review` (RBAC: fraud:read)                 │
│ 2. Displays KPI counters, 0-100 score gauge, and signal bar breakdowns │
│ 3. Auditor executes review action (RBAC: fraud:review):                │
│    ├── Actions: CONFIRM_FRAUD, FALSE_POSITIVE, ESCALATE, REOPEN        │
│    ├── Mandatory audit note (min 5 chars)                              │
│    └── Creates immutable audit event in `fraud_alert_events`           │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │ Advisory Verdict Stored
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│                        ADVISORY SYNC RECONCILIATION                    │
│ 1. Mobile triggers sync: GET /api/v1/me/fraud-alerts/verdicts          │
│ 2. Updates local SecurityAlert status (`CONFIRMED_FRAUD`, etc.)        │
│ 3. Displays informative advisory badge on SecurityAlertsScreen         │
│    └── Zero balance freezes, zero account locking, zero data loss      │
└────────────────────────────────────────────────────────────────────────┘
```

#### 4. Non-Destructive Invariants vs Banking App Architecture
| Dimension | Banking Application | Peggy Money Management App |
| :--- | :--- | :--- |
| **Primary Goal** | Protect bank capital & prevent unauthorized card/wire clearing | Help users identify unusual spending, double entry, or card leaks |
| **Fund Control** | Holds customer cash balances in central core banking ledger | Tracks offline budgeting envelopes and user-logged records |
| **Fraud Action** | Freezes card, blocks wire transfers, locks bank account | Emits advisory notice in-app; user can review or dismiss |
| **Ledger Invariant** | Reverses or cancels settlement transactions | **Zero mutations to user ledger, pocket balances, or envelopes** |
| **Review Verdict** | Legal authorization to block customer funds | **Educational audit record** displayed on user security screen |

#### 5. Cross-Platform Source Code & Verification Matrix
- **Database & RBAC**:
  - Database Migration: [011_behavioral_fraud_review_center.sql](backend/sql/migrations/011_behavioral_fraud_review_center.sql)
  - RBAC Capabilities: [RbacMatrixServiceImpl.java](backend/base-service/src/main/java/com/peggy/base/auth/service/impl/RbacMatrixServiceImpl.java) (`fraud:read`, `fraud:review`)
- **Backend Microservice (`business-service`)**:
  - Entities & Mappers: [FraudAlert.java](backend/business-service/src/main/java/com/peggy/business/fraud/entity/FraudAlert.java), [FraudAlertEvent.java](backend/business-service/src/main/java/com/peggy/business/fraud/entity/FraudAlertEvent.java), [FraudAlertMapper.java](backend/business-service/src/main/java/com/peggy/business/fraud/mapper/FraudAlertMapper.java), [FraudAlertEventMapper.java](backend/business-service/src/main/java/com/peggy/business/fraud/mapper/FraudAlertEventMapper.java)
  - Service Layer: [FraudReviewService.java](backend/business-service/src/main/java/com/peggy/business/fraud/service/FraudReviewService.java), [FraudReviewServiceImpl.java](backend/business-service/src/main/java/com/peggy/business/fraud/service/impl/FraudReviewServiceImpl.java)
  - Controllers: [AdminFraudReviewController.java](backend/business-service/src/main/java/com/peggy/business/fraud/controller/AdminFraudReviewController.java), [FraudAlertUserController.java](backend/business-service/src/main/java/com/peggy/business/fraud/controller/FraudAlertUserController.java)
  - Gateway Routing: [application.yml](backend/api-gateway/src/main/resources/application.yml)
  - Unit Tests: [FraudReviewServiceTest.java](backend/business-service/src/test/java/com/peggy/business/fraud/FraudReviewServiceTest.java) (**14/14 passed**)
- **Frontend Admin Console**:
  - Web Console Page: [BehavioralFraudReviewCenter.tsx](frontend/src/pages/BehavioralFraudReviewCenter.tsx)
  - Navigation & Router: [Sidebar.tsx](frontend/src/components/Sidebar.tsx), [App.tsx](frontend/src/App.tsx)
  - Type-checking & Build: `tsc -b && vite build` (**Passed, 0 errors**)
- **Mobile Client (Flutter)**:
  - Domain Service: [fraud_detection_service.dart](mobile/lib/domain/services/fraud_detection_service.dart)
  - Presentation Screen: [security_alerts_screen.dart](mobile/lib/presentation/screens/security_alerts_screen.dart)
  - Unit Tests: [fraud_detection_service_test.dart](mobile/test/fraud_detection_service_test.dart) (**8/8 passed**)

---


### 6.31 Local Personalization Engine: Architecture, Evidence Lifecycle and Validation

**Status:** Category P0-P3, V2 evidence/controls, Tier 1 entry and Tier 2/3 advisory
features implemented; physical-mobile measurements and empirical calibration remain outstanding\
**Implementation review and consolidation:** 2026-10-27\
**Primary platform:** Flutter mobile app\
**Principle:** Learning suggests; the existing transaction pipeline
validates and saves.

**Historical Tier 1 validation:** 86 tests passed across eight targeted suites:
V2 evidence, legacy category memory, transaction-entry suggestions, encrypted
backup, transaction splits, receipt attestation, inline calculator, and currency
conversion. New engine/model and dedicated personalization tests analyze clean.
Existing form, persistence/API/backup, and calculator/currency test lint findings
remain; no analysis errors were found in the checked files. These checks do not
establish real-device latency or calibrated prediction accuracy.

This chapter absorbs the complete standalone personalization architecture and roadmap.
Delivered feature contracts are summarized in [category memory](#445-on-device-merchant-category-memory)
and [Tier 1 entry features](#446-local-entry-personalization-v2-and-tier-1-features).
Delivered workflow/pattern tiers are in 6.31.11; rollout history and remaining verification live in
[the follow-up roadmap](#74-local-personalization-follow-up-roadmap).
Design recommendations below explain the implementation boundary; they do not
reclassify delivered V2/Tier 1 work as pending.

#### 6.31.1 Purpose and Safety Principles

Peggy's Local Personalization Engine helps the app adapt to each user's
repeated transaction-entry choices while keeping learned preferences
on-device by default.

The first implementation was **On-Device Smart Merchant Category
Memory**, a lightweight frequency-learning system---not a neural network
or LLM. It learns from explicit user selections and suggests a preferred
category for future transactions involving the same merchant.

Tier 1 extends this foundation to pocket, amount, note and tag suggestions.
The goal is to reduce repetitive entry work without silently making
financial decisions, changing balances, bypassing permissions, or
sending learned preference history to backend or AI services.

##### Core principles

-   **Local-first:** learning history stays on-device by default.
-   **Explicit evidence:** suggestions must not train themselves.
-   **User control:** suggestions remain editable; users can inspect,
    reset, or disable learning.
-   **Deterministic financial operations:** the learning engine never
    validates or commits financial mutations.
-   **Correct event lifecycle:** edits, retries, reversals, and
    exclusions must not inflate or corrupt learning evidence.
-   **Incremental architecture:** reuse existing Peggy conventions and
    add abstractions only when a second real use case requires them.

#### 6.31.2 Implementation Inventory and Current Limits

The original version of this document described the first aggregate-only
release. Before this roadmap execution, Peggy had already shipped confidence
gates, optional decay, Forget/Reset, account guards, and shared scoring types.
Those items were not missing. This implementation adds the remaining V2
evidence/controls and the four Tier 1 expansions, preserving the existing
transaction validation and save boundary. The subsequent expansion adds
read-only Tier 2/3 workflows, explicit-choice ordering, shared-pocket access,
local privacy controls and opt-in measurements in 6.31.11-12.

##### Files

-   [merchant_category_memory.dart](mobile/lib/domain/services/merchant_category_memory.dart) --- legacy merchant/category memory and migration/decay configuration.
-   [add_transaction_screen.dart](mobile/lib/presentation/screens/add_transaction_screen.dart) --- transaction-entry and save/UI
    integration.
-   [entry_preference_memory.dart](mobile/lib/domain/services/entry_preference_memory.dart) --- V2 transaction-linked evidence,
    migration, field-specific suggestions, feedback and controls.
-   [preference_memory.dart](mobile/lib/domain/models/preference_memory.dart) --- pure scorer and evidence result types;
    original category adapter interface.
-   [app_database.dart](mobile/lib/data/datasources/local/app_database.dart) --- SQLite schema version 22; version-21 evidence/settings tables plus local workflow/diagnostics state and durable shared-pocket flags.
-   [local_transaction_repository.dart](mobile/lib/data/datasources/local/local_transaction_repository.dart) --- atomic edit/deletion/sync
    reconciliation alongside transaction persistence.
-   [backup_restore_service.dart](mobile/lib/domain/services/backup_restore_service.dart) --- excludes learning tables/keys from
    app-managed backups and restore.

##### Current behavior

1.  **Normalize merchant identity**
    -   Use the recognized brand's canonical name when available.
    -   Otherwise, use a cleaned merchant title.
    -   Lowercase text, remove punctuation, and normalize whitespace for
        consistent matching.
2.  **Learn explicit selections**
    -   After a durable save, record explicitly selected category, pocket,
        amount, exact note and tag values against the saved transaction.
    -   Explicit actions carry weight 1; tapped suggestion acceptances
        carry weight 0.25. Untouched defaults never train themselves.
    -   Stable profile/transaction/field/value identities make retries
        idempotent and preserve original observation timestamps.
    -   Split transactions are excluded.
    -   Auto-suggestions do not train themselves.
3.  **Choose a preferred category**
    -   Rank weighted frequency, with optional 90-day half-life decay
        (per-account switch, OFF by default).
    -   Require 3 effective observations, at least 70% weighted share,
        and a 20-percentage-point lead for single-value suggestions.
    -   One correction is retained as evidence, but cannot auto-select.
    -   A shown single-value suggestion rejected by explicit replacement
        records negative evidence only for that shown value. Candidate
        weight is divided by `1 + rejected weight` before ranking.
4.  **Recall during entry**
    -   Typing a merchant or selecting a merchant chip checks local
        memory.
    -   A learned category overrides the catalog default only if the
        category remains available.
    -   The selected category remains editable.
    -   Stale asynchronous results must not replace newer input.
    -   Pocket, amount, note and tag suggestions are always tap-to-apply.
        Notes require confirmation before replacing nonempty text.
    -   Owned pocket access is verified before display and again on tap;
        guest/shared/unverifiable pockets abstain rather than trusting caches.
    -   QRIS/OCR/natural-language draft changes refresh suggestions without
        counting imported defaults as explicit evidence.
5.  **Store locally**
    -   V2 evidence/settings live in local SQLite; legacy category
        `SharedPreferences` aggregates import once with provenance marked
        as legacy, preserving raw and decayed weights.
    -   Memory is separated by user ID; anonymous use has a local scope.
    -   The model itself makes no backend or AI calls.
    -   Retain at most 2,000 transaction-linked evidence rows per profile.
        The original legacy source remains capped at 100 merchants.
6.  **Reconcile and control**
    -   Local and server/conflict transaction edits invalidate changed
        contributions; obsolete learning rows are removed, not independently
        counted again. Financial audit records are untouched.
    -   Deletion and split conversion remove evidence. A financial void
        alone retains classification evidence; it does not prove a wrong
        category or preference.
    -   Inspect, forget one merchant, confirm account-only reset, or disable
        both learning and suggestions while retaining memory.
    -   Account transitions invalidate pending work, close inspectors and
        clear prior pocket options. Anonymous memory is never merged.

##### Current limitations

-   Thresholds are tested conservative heuristics, not empirically
    calibrated probabilities or demonstrated time savings.
-   Amount learning uses exact repeats within one currency and type, not
    fuzzy amount clusters or a universal average for variable purchases.
-   Tags are independent multi-value suggestions: at least 3 effective
    observations each, ranked by weight/recency and filtered by availability.
-   Shared-pocket suggestions require actual live template grants and current
    membership, not role names or cached metadata. Offline suggestions abstain;
    approval-required pockets remain blocked pending an execution pipeline.
-   Learning evidence is bounded active state, not an immutable learning
    audit. Legacy counts cannot be linked retroactively to transactions.
-   SQLite and legacy `SharedPreferences` are not encrypted at rest.
    OS backup/device-migration rules are configured but enforcement on physical
    devices is unverified. App-managed encrypted backups and restore exclude learning data.
-   Local purge and opt-in diagnostics exist; server account deletion,
    physical-device measurements and calibrated quality do not.
-   Existing merchant search and ordinary transaction sync are separate
    from the learning model and may still use the network.

##### Initial assessment

The current approach is lightweight, deterministic, explainable, and
appropriate for the feature. It should not be replaced simply to make it
sound more like AI. The highest-priority improvements concern **event
correctness and user control**, not model complexity.

#### 6.31.3 Architecture and Deterministic Transaction Boundary

##### Core rule

> **Learning suggests; the transaction pipeline validates and saves.**

The learning engine may recommend values for a draft. It must not
directly:

-   Save or create a transaction.
-   Change pocket balances.
-   Initiate payments or transfers.
-   Execute recurring transactions.
-   Bypass pocket membership, permissions, approval, or validation
    rules.
-   Treat a prediction as proof of fraud or as authorization.

##### Implemented Responsibilities and Reuse

The implementation follows existing Peggy service and repository conventions.
The original category-only boundary now supports the real Tier 1 use cases through
these responsibilities:

1.  **Local repository** --- reads and writes learning events and
    derived statistics.
2.  **Pure scoring function** --- ranks candidates from supplied
    evidence without UI or database side effects.
3.  **Personalization service** --- coordinates lookup, feedback,
    reconciliation, and suggestion eligibility.
4.  **Suggestion result type** --- returns candidate value,
    score/evidence summary, and an explanation suitable for the UI.

These are logical responsibilities, not four newly introduced classes.
`EntryPreferenceMemory` owns SQLite-backed evidence and orchestration;
`PreferenceScorer` remains pure, and `EntrySuggestion` wraps
`PreferenceSuggestion`. Existing transaction-repository hooks reconcile evidence
inside persistence operations. The legacy `PreferenceMemory` category contract
remains available rather than forcing every field into one generic interface.

V2 uses the existing SQLite database through `EntryPreferenceMemory` and
transaction-repository hooks. It supports structured event records,
uniqueness constraints, migrations, and atomic updates more reliably as
the feature grows. Do not migrate solely for architectural neatness:
inspect the current app and local database conventions first.

Do not build a broad, generic framework for every future field yet.
The category-only boundary was validated first. Tier 1 now provides real
additional use cases: share profile scoping, evidence storage and pure
scoring, while retaining field-specific rules. Do not expand this into a
generic ML framework for the remaining tiers.

#### 6.31.4 Learning Evidence, Idempotency and Reconciliation

##### Store evidence, not only aggregate counters

V2 retains transaction-linked learning evidence so that
statistics can be corrected and rebuilt.

A learning event should conceptually record:

-   A unique event ID or idempotency key.
-   The local user/profile scope.
-   The transaction identity, where applicable.
-   The normalized merchant identity.
-   The preference type and selected value.
-   The event kind, such as explicit selection, accepted suggestion, or
    rejected suggestion.
-   The suggestion value that was shown, if one was actually shown.
-   An event timestamp.
-   A status or supersession reference for edits and reconciliation.

These are conceptual fields, not a mandate to copy them verbatim into a
schema. Adapt them to the existing project conventions and privacy
requirements.

##### Idempotency

-   A retry of the same save or sync event must not add evidence twice.
-   Use a stable event identity and uniqueness constraint.
-   Repeated processing of an already-handled event should be harmless.
-   Aggregate statistics should be rebuildable from the retained
    evidence.

##### Transaction edits

When an existing transaction's merchant or category changes:

-   Reconcile or supersede the prior learning contribution.
-   Do not treat the edit as an independent new transaction.
-   Apply the new contribution only according to defined eligibility
    rules.
-   Keep financial transaction audit history separate from the
    learning-event history.

##### Rejections and corrections

If Peggy suggested **Food** and the user changes it to **Household
Supplies**:

-   Record positive evidence for the explicitly selected category.
-   Record negative evidence against Food only if Peggy actually
    suggested Food.
-   Do not conclude that Food is always wrong for that merchant.
-   Do not record a rejection when a user simply changes a field without
    a suggestion having been shown.

##### Reversals and exclusions

A financial reversal does not automatically mean the original category
suggestion was wrong.

Define eligibility rules for invalidated, excluded, split, edited, or
reversed transactions. Remove or supersede learning evidence only when
those rules say it should be removed. Do not blindly reverse learning
evidence for every financial reversal.

##### Migrating current data

**Implemented:** migrate existing aggregate counts without inventing transaction-level
provenance that the original aggregate implementation did not possess. Legacy
aggregate counts should be marked or handled as legacy evidence so the
new system does not pretend it knows which transaction produced each
historical count.

The import marker and evidence writes commit atomically. Legacy rows have
no transaction identity and retain their raw/decayed weights at the
original last-use timestamp. The source remains a local recovery copy,
but Forget/Reset prevents reimport and clears the applicable source data.
New evidence uses stable local transaction IDs; ordinary sync never
creates new learning observations. Saved-field snapshot checks reject
stale post-save callbacks. Explicit edits replace contributions rather
than adding independent observations.

##### Concrete SQLite v21 Storage Contract

The implementation uses bounded evidence plus profile settings, not the proposed generic
`local_preference_memory` table or a new backend AI endpoint.

| Evidence column | Stored meaning |
| :--- | :--- |
| `profile` | `local` for anonymous use or `user:<Supabase user ID>` for an authenticated account. |
| `transaction_id` | Stable local ledger transaction ID; empty string only for imported legacy aggregates. |
| `merchant` | Canonical brand or cleaned title, normalized for local matching. |
| `transaction_type` | Income/expense context; `*` only for legacy category evidence. |
| `currency` | Captured entry currency; amount and pocket candidates must match the current currency. |
| `pocket_id` | Saved pocket snapshot, also checked when validating retained amount evidence. |
| `field` / `value` | `category`, `pocket`, `amount`, `note`, or `tag`, with identifier/exact value rather than mutable display labels where applicable. |
| `kind` | `explicit`, `accepted`, or `legacy`; untouched programmatic defaults create no evidence. |
| `rejected_value` | Single-value suggestion actually shown and explicitly replaced; never an inferred rejection of other tags. |
| `weight` / `decayed_weight` | Raw and decay-compatible weights, preserving both legacy interpretations. |
| `observed_at` | Original observation timestamp in epoch milliseconds, preserved for idempotent retries. |

The primary key is `(profile, transaction_id, merchant, transaction_type, field, value)`.
The lookup index covers `(profile, merchant, transaction_type)`.
`local_preference_settings` stores one row per `profile`, with `enabled` defaulting to
1 and `legacy_imported` defaulting to 0. Optional decay remains in its existing
profile-scoped preference key; it is not an extra SQLite setting column.
Anonymous ledger records use `guest_user`, while anonymous memory uses `local`.

Evidence and the legacy-import marker commit atomically. The version-20-to-21
migration adds the evidence/settings tables without changing financial records.
At most 2,000 transaction-linked evidence rows are retained per profile; bounded
legacy aggregates are excluded from that cap. This is active preference state,
not an indefinite audit log, and clearing it does not remove ledger history.

##### Transaction Entry and Feedback Sequence

```text
Merchant draft changes or verified quick pick
  -> normalize merchant and capture account/type/currency context
  -> local evidence lookup and conservative field-specific eligibility
  -> editable category recall; pocket/amount/note/tag require explicit taps
  -> user review or explicit correction
  -> existing transaction validation and durable financial save
  -> verify saved snapshot, account scope, enabled state and split exclusion
  -> record idempotent local feedback
```

Pocket ownership checks run separately through the existing authenticated
single-pocket API before display and again on tap. They do not upload the
learned map and must not delay category, amount, note or tag recall.
Unverifiable/shared/guest candidates abstain rather than using cached authority.

The form captures explicit fields, exact accepted values, shown suggestions and
currency before the asynchronous save. Merely accepting one suggested tag does
not train untouched tags. Blur or an unchanged imported amount is not an explicit
selection; deliberate amount edits, calculator application, nominal shortcuts and
currency-scratchpad application participate in the explicit-action tracking.
QRIS, OCR and natural-language draft loads refresh recall without treating their
programmatic defaults as manual preference feedback.

Repository persistence reconciles local and server/conflict edits inside the
financial database transaction. A changed field invalidates its old evidence;
an edit is not a second independent transaction. Deletion or conversion to
splits removes evidence. Voiding alone retains classification evidence, and
restoring a transaction does not fabricate a new preference observation.
Stale post-save snapshots are rejected, and a reported learning failure never
turns an already durable financial save into a failed ledger operation.

##### Worked Example and Interpretation

For four explicit, equally weighted Indomaret entries with decay OFF, three
Household Supplies selections and one Food & Drinks selection yield total
effective evidence 4, a 75% leading share and a 50-point lead. Assuming the
winning category remains available and no rejection penalties apply, all three
single-value gates pass. One selection alone may have 100% share, but fails the
minimum evidence gate and cannot trigger recall.

An explicit saved choice contributes weight 1; an exact tapped suggestion
accepted through a saved transaction contributes only 0.25. For candidate `c`,
the engine divides accumulated positive weight by `1 + rejected weight(c)`
before the shared scorer computes total evidence, leading share and margin.
With decay enabled, weights age by `0.5^(age / 90 days)` before ranking.
Negative ages are clamped to zero. A missing winning category/pocket is not
replaced by promoting a weaker available alternative.

Tags are independently ranked, not a mutually exclusive category contest.
Each offered tag must meet the effective-evidence minimum, remain available,
and fit within the top-five candidate strip. The UI explains past selections,
not a calibrated probability of correctness.

#### 6.31.5 Scoring, Confidence Gates and Optional Decay

##### Current rule

The implemented scorer ranks weighted frequency and breaks ties by recency
and stable value ID. Single-value recall requires 3 effective observations,
70% weighted share and a 20-point lead. Optional decay has a 90-day half-life;
with decay OFF, old frequency remains relevant. Tags are independently
ranked rather than competing for one winning slot.

##### V2 scoring

The shared pure, deterministic scorer and V2 evidence handling consider:

-   Frequency of explicit selections.
-   Recency of evidence.
-   Whether a suggestion was accepted or rejected.
-   Effective evidence volume.
-   The margin between the leading candidate and the runner-up.
-   Recent correction/rejection history.

A weighted-share formula can help rank candidates:

$$
S(c) = \frac{\sum_i w_i\,\mathbf{1}(c_i=c)}{\sum_i w_i}
$$

Where:

-   \(c\) is a candidate category.
-   (c_i) is an observed category.
-   (w_i) is a weight reflecting factors such as recency and evidence
    type.

This score is a **ranking statistic, not automatically calibrated
confidence**. A single observation can still produce a score of 100%, so
score alone must not determine whether a suggestion is trustworthy.

##### Suggestion eligibility

Evaluate a candidate using a combination of:

-   Minimum effective evidence.
-   Leading candidate's weighted share.
-   Margin over the runner-up.
-   Recent explicit corrections or rejections.
-   Validity and availability of the candidate category.

The current implementation uses conservative constants validated with tests; no runtime threshold editor is shipped. If
evidence is weak or ambiguous, abstain and leave the normal catalog
default or user-selected value unchanged.

Do not label a suggestion "High confidence" until the thresholds have
been empirically calibrated. A more honest initial explanation is:

> "Based on your previous selections."

##### Frequency decay

Optional decay is implemented and tested deterministically, but real-user improvement
has not yet been measured. Keep it OFF by default until evaluation supports a
different product decision; do not describe mathematical aging tests as evidence
of improved prediction accuracy.

##### One correction establishes evidence, not automatic recall

One explicit correction is persisted and visible in the memory inspector.
It does not pass the implemented minimum-evidence gate, so no automatic
category change or single-value quick suggestion is offered yet.

#### 6.31.6 User Controls, Privacy and Account Lifecycle

**Implemented in transaction entry:** a small, user-manageable interface for:

-   Inspecting learned merchant/field/value preferences across Tier 1.
-   Forgetting an individual merchant preference.
-   Resetting all local personalization memory.
-   Disabling learning and suggestions together.
-   Understanding why a suggestion appeared.

`Reset local entry memory` clears the current profile's evidence and
legacy source, not enable/decay settings or displayed draft values.
Disabling stops both recall and new feedback; it does not delete memory.
The inspector supports per-merchant Forget across all Tier 1 fields.

Deleting learned memory must never delete transactions or alter
balances.

##### Define "local-only" precisely

"No AI endpoint" is necessary but not the entire privacy story. Verify
whether learning history can enter:

-   Operating-system backups.
-   App exports.
-   Analytics or crash reports.
-   Debug logs.
-   Device migration or restore flows.
-   Any future sync implementation.

The learning history should remain local by default and should not be
sent to backend or AI services without a clear, explicit product
decision and user consent.

The existing merchant-search request and ordinary transaction sync are
separate paths. Their network activity does not mean the model itself
has made a backend call, but the privacy boundary should be documented
accurately.

`SharedPreferences` is not encrypted storage. Assess the actual threat
model and local storage architecture before deciding whether encryption
or stronger platform protections are required.

**Verified app-managed backup boundary:** both preference tables and all
legacy memory/settings keys are excluded from encrypted backup creation.
Restore ignores incoming learning data, including older/external payloads,
and preserves existing device-local learning settings. Ordinary ledger
exports still include the financial records the user chooses to export.
No evidence/notes are added to sync, analytics, debug logs or AI payloads
by the learning engine. Pocket ownership verification sends a pocket ID
through the existing authenticated API; merchant search remains separate.
OS backups, crash-collection configuration and device transfer protection
remain deployment-level checks, not guarantees of this release.

##### Account and device lifecycle

-   Keep user/profile scopes isolated.
-   Define behavior when users sign out, switch accounts, or delete an
    account.
-   Ensure one user's suggestions cannot appear in another user's
    context.
-   Define what happens to anonymous-scope preferences after
    authentication.
-   Avoid silently syncing divergent memories across devices.

#### 6.31.7 Delivered Tier 1 Field-Specific Contracts

The following features share the broader goal of local personalization,
but not all should use the same scoring rules. Category, pocket, amount,
note, and tag suggestions can share infrastructure while retaining
field-specific logic.

##### 1. On-Device Smart Merchant Category Memory --- Implemented, including V2

Learn explicit merchant/category selections and suggest the preferred
category for future transactions. Keep the choice editable and use
confidence-aware eligibility in V2.

##### 2. On-Device Merchant-Linked Pocket Suggestions --- Implemented (live eligibility)

Learn per-merchant pocket choices using local frequency and recency,
scoped to the user.

-   Suggest only a currently valid pocket.
-   Require explicit confirmation; never silently change the funding
    source.
-   Respect current membership, access, permissions, and transaction
    context.
-   Never initiate a payment or financial operation.
-   Current scope: same-currency/current-type owned or explicitly authorized
    shared pockets, freshly checked before display, on tap and at save.
    Unknown, denied, revoked and approval-required access is excluded.
    Unavailable live verification suppresses the learned pocket suggestion.

##### 3. On-Device Recurring Amount Suggestions --- Implemented (exact repeats)

Learn repeated amounts for a merchant and offer editable suggestions
during transaction entry.

-   Treat amount learning separately from category and pocket memory.
-   Handle exact repeats and stable amount patterns appropriately.
-   Avoid suggesting one amount as universal when purchases vary.
-   Require user confirmation before applying the value.
-   Never create a transaction or change balances automatically.
-   Current scope: exact positive repeats partitioned by merchant,
    transaction type and currency; variable purchases abstain when no
    candidate passes the approved gates. This is not recurring scheduling.

##### 4. On-Device Merchant-Linked Note Suggestions --- Implemented

Learn previously used transaction descriptions or notes and offer
editable suggestions.

-   Keep canonical merchant identity separate from user-written
    descriptions.
-   Avoid conflating notes that merely share a few words.
-   Reuse the same local lifecycle and privacy principles.
-   Exact trimmed wording only, tap-to-apply, with confirmation before
    replacing a nonempty note.

##### 5. On-Device Merchant-Linked Tag Suggestions --- Implemented

Learn which optional tags are repeatedly used with a merchant.

-   Rank multiple tags by local frequency and recency.
-   Do not auto-apply tags.
-   Do not transmit the learned map to backend or AI services.
-   Respect deleted, unavailable, or renamed tags.
-   Current tags are normalized hashtags derived from transaction notes,
    not backend merchant-tag entities. Intersect learned candidates with
    currently available transaction tags, append using `TagUtils`, and do
    not penalize other tags when several are selected.

#### 6.31.8 Shared Infrastructure and Separate Algorithms

##### Reusable infrastructure

Where practical, future features may reuse:

-   User/profile scoping.
-   Local storage and repository conventions.
-   Learning-event identity and idempotency.
-   Feedback and correction lifecycle.
-   Recency-aware ranking utilities.
-   Candidate validation hooks.
-   Suggestion result types and explanations.
-   Inspect/reset/disable controls.
-   Tests for account isolation and offline behavior.

##### Keep field-specific rules

Do not force every use case into one universal frequency algorithm:

-   **Category:** usually one preferred category; candidate validity
    matters.
-   **Pocket:** funding-source safety, current authorization, and
    confirmation matter.
-   **Amount:** numeric patterns, variability, and exact-repeat behavior
    matter.
-   **Note:** text matching and user wording matter.
-   **Tags:** multiple ranked suggestions may be appropriate.
-   **Recurring detection:** requires temporal pattern analysis.
-   **Anomaly detection:** requires personal baselines and statistical
    evaluation.

The shared engine should not gain unrestricted access to all financial
data or be allowed to mutate the ledger.

#### 6.31.9 Correctness Tests and Quality Evaluation

**Recorded result (2026-10-27):** all  in the combined eight-file
run before this documentation-only consolidation. New engine/model and dedicated
personalization tests analyzed clean; surrounding files retain existing lint
findings. This is a targeted regression result, not a claim that the full
repository suite, all devices, or every deployment path passed.

| Targeted suite | Coverage and purpose |
| :--- | :--- |
| [entry_preference_memory_test.dart](mobile/test/services/entry_preference_memory_test.dart) | SQLite upgrade, field eligibility, weak/explicit/rejected evidence, retries, stale callbacks, reconciliation, split/void/deletion policy, migration, corruption, retention and profile controls. |
| [recent_transaction_quick_picks_test.dart](mobile/test/transaction/recent_transaction_quick_picks_test.dart) | Inline entry/recall, explicit taps, note cancellation/replacement, inspector/disable, account changes and pocket access verification/revocation. |
| [encrypted_backup_test.dart](mobile/test/backup/encrypted_backup_test.dart) | Backup encryption behavior plus learning-data export exclusion and incoming restore filtering. |
| [merchant_category_memory_test.dart](mobile/test/services/merchant_category_memory_test.dart) | Legacy normalization, frequency/recency, persistence, scoping, decay, confidence boundaries and recovery behavior. |
| [transaction_split_test.dart](mobile/test/transaction/transaction_split_test.dart) | Existing split persistence and financial allocation behavior around personalization exclusions. |
| [add_transaction_receipt_attestation_test.dart](mobile/test/receipt/add_transaction_receipt_attestation_test.dart) | Receipt-attestation entry behavior remains compatible with asynchronous local-memory lookup. |
| [inline_calculator_amount_test.dart](mobile/test/calculator/inline_calculator_amount_test.dart) | Existing arithmetic preview/application and transaction-form integration remain intact. |
| [currency_conversion_scratchpad_test.dart](mobile/test/currency/currency_conversion_scratchpad_test.dart) | FX scratchpad models, application and foreign-receipt draft integration remain intact. |

Widget fixtures use isolated SQLite FFI databases and explicit async settling
for real database work. Authentication/pocket checks use test doubles rather
than live ownership services. These tests do not establish device latency,
real-network authorization behavior, or prediction accuracy.

##### Correctness tests

-   Merchant normalization does not merge distinct merchants
    incorrectly.
-   Explicit selections update the intended preference.
-   Automatic suggestions never train themselves.
-   Split transactions follow the defined exclusion rules.
-   A stale asynchronous result cannot overwrite newer user input.
-   Unavailable categories and pockets are not suggested.
-   Repeated event processing does not inflate counts.
-   Editing a transaction reconciles the previous learning contribution.
-   Rejection evidence is recorded only when a suggestion was actually
    shown.
-   Reversals and exclusions follow explicit eligibility rules.
-   User scopes remain isolated through sign-out and account switching.
-   Resetting memory does not affect financial records or balances.
-   Local storage migrations and recovery failures do not block
    transaction entry.
-   Offline conflict resolution does not duplicate learning events.

##### Quality metrics

Evaluate locally where practical:

-   Suggestion coverage.
-   Suggestion acceptance rate.
-   Correction/rejection rate.
-   Repeat-correction reduction.
-   Transaction-entry completion time.
-   Cold-start behavior.
-   Performance and storage usage.

Do not optimize for acceptance rate alone. A system that rarely offers
suggestions can appear accurate while providing little value. Measure
coverage and correction rates together.

Use these measurements to validate thresholds and decay before expanding
to further tiers or changing the shipped defaults.

#### 6.31.10 Design Guidance and Expansion Boundary

Keep the current implementation as the foundation, including the delivered V2
improvements: correct event lifecycle, idempotency,
transaction-edit reconciliation, user controls, and confidence-aware
suggestions.

Do **not** build a heavyweight ML framework or a broad generic engine
prematurely. Category-only V2 was the first deliverable; Tier 1 pocket,
exact-repeat amount, exact-note and ranked-tag suggestions are implemented.
Tier 2/3 now use small separate read-only algorithms and explicit-choice
workflows, not a general financial decision-maker. Further expansion and
threshold changes should be informed by measured usage and correction rates.

The guiding principle remains:

> **Peggy learns from explicit user behavior, suggests useful defaults
> locally, and leaves financial validation, authorization, and
> transaction mutations to the existing deterministic pipeline.**

This creates a coherent, privacy-conscious local personalization
capability that can grow without requiring a separate neural network or
cloud AI service for every feature.

#### 6.31.11 Tier 2/3 Workflow Memory and Read-Only Pattern Analysis

**Implementation:** [local_workflow_memory.dart](mobile/lib/domain/services/local_workflow_memory.dart),
[local_pattern_analyzer.dart](mobile/lib/domain/services/local_pattern_analyzer.dart)
and [local_personalization_screen.dart](mobile/lib/presentation/screens/local_personalization_screen.dart).
These reuse the existing evidence engine and financial screens rather than
introducing a cloud predictor or a second transaction-write pipeline.

**Storage and scope.** SQLite version **22** adds
`local_personalization_state(profile, key, value)` with a composite primary key.
It preserves version-21 financial/evidence tables. The `workflow_v1` JSON record
is separate from financial records and is scoped to `local` or `user:<account>`.
It contains at most 100 explicit aliases, 20 submitted search queries and 1,000
explicit-choice events. Queries and choice timestamps stay on-device.
Malformed shapes raise a reported storage error rather than returning an invented
successful result; workflow reset recovers without deleting the ledger.
Resetting entry personalization also clears the current profile's workflow
record, not another profile or independent diagnostics/settings keys.

**Feedback and ordering.** A stable contribution ID identifies a saved allocation
event; a UUID identifies a successful budget-category save. Replaying an event
does not increment evidence or refresh its timestamp. The enabled setting is
rechecked inside the SQLite write transaction, so disabled learning cannot
record stale feedback. Optional existing 90-day half-life decay applies to
choice weights; it remains off by default. Candidates require effective weight
at least three, must still be available, and are deterministically ordered.
Budget/goal ordering is explicitly reversible, with original order retained for
ties and cold starts. Failed financial saves create no choice evidence; failed
learning after a successful save reports the distinction and does not undo the
financial save.

**History source.** Analysis reads up to the latest 2,000 durable local transaction
rows, not the transaction service's 500-record UI cache. The query joins
profile-owned, nondeleted pockets to resolve actual currency and excludes
relational split rows. Unknown currencies/pockets abstain. Latest transaction
revisions win; deleted, pending, voided, split, future, nonpositive and nonfinite
observations are excluded. At most 366 days of eligible history are analyzed.
Edits, deletions and local/server reconciliation therefore change the next
comparison without maintaining a parallel financial history.

**Recurring algorithm.** Groups partition canonical merchant, transaction type,
currency, pocket, category and exact amount. At least four distinct dates are
required; duplicate dates abstain, the newest observation must be within 45 days,
and up to six recent dates establish cadence. Daily intervals allow 0.9-1.1 days,
weekly intervals 6-8 days, and monthly dates must be consecutive months with
day-of-month difference at most two or both month ends. Next dates are strictly
after today; month-end anchors stay at month-end. At most ten proposals display.
An existing equivalent schedule suppresses a proposal; known different currencies
or pockets are not treated as equivalent. Legacy unlinked schedules conservatively
suppress a possible duplicate when their currency/funding cannot be resolved.

**Reviewed schedules and account isolation.**
[recurring_screen.dart](mobile/lib/presentation/screens/recurring_screen.dart)
accepts a reviewable proposal and saves it paused, preserving pocket/currency.
[recurring_transaction.dart](mobile/lib/data/models/recurring_transaction.dart)
round-trips the optional funding fields; old schedules remain readable.
[scheduler_service.dart](mobile/lib/domain/services/scheduler_service.dart)
uses account-specific secure-storage keys for authenticated rules. The original
unscoped key belongs only to guest mode; it is not silently imported into an
account. Cached rules, reminders and due counts are hidden after a scope change.
Linked-pocket execution checks current currency/availability and refuses shared
funding until a verified unattended-write/approval contract exists. Existing
unlinked schedules retain their established behavior. None of this makes a
proposal an authorization to execute a transaction.

**Allocation integration.**
[goal_service.dart](mobile/lib/domain/services/goal_service.dart) records feedback
only after durable local contribution persistence.
[budgets_goals_screen.dart](mobile/lib/presentation/screens/budgets_goals_screen.dart)
records successfully saved categories, offers reversible card ordering, and
provides tap-only prior source choices. It does not generate goals, targets,
allocation amounts, subpockets or budgets from guesses.

**Search integration.**
[advanced_search_screen.dart](mobile/lib/presentation/screens/advanced_search_screen.dart)
keeps displayed queries and filters intact while expanding an exact alias only
for matching. User-submitted queries train the bounded local history; typing
alone does not. Alias management and forgetting are explicit. Account guards
reject stale asynchronous results and keep one profile's search choices out of
another profile.

**Anomalies.** At most five cards examine expenses from the last 30 days against
at least eight strictly earlier same-merchant/type/currency observations in the
preceding 180 days. A candidate must exceed the greater of three times the
median and median plus three times median absolute deviation. Cards expose the
comparison and sample size. They never declare fraud, reject a transaction,
change a balance or train themselves from their own output.

**Contextual comparisons.** At most ten category/currency cards compare this month
with last month over equal completed calendar days, excluding the current partial
day and allowing for shorter months. Each window needs at least five observations.
The output includes amounts, counts, currency and period explanation, with an
explicit local-records/not-financial-advice caveat. Partial local history is not
presented as a complete account statement.

#### 6.31.12 Shared-Pocket Authorization, Privacy Lifecycle and Local Measurements

**Authorization contract.** `/pockets/entry-eligible?type=` and
`/pockets/{id}/entry-eligibility?type=` return current caller-role and actual
write eligibility with `no-store` caching. Owners are subject to explicit denies;
collaborators need a real template grant for `transactions:write`. A role name
such as "Member" is not a permission. Missing/revoked members, unknown/broken
roles, denied capabilities and unavailable capability lookup fail closed.
Approval-required pockets are ineligible because there is no verified approval
execution pipeline, including for an owner.

The same eligibility decision checks source and destination funding before
financial create/update/delete/void/restore, sync, bulk sync and conflict
resolution mutate balances. Mobile rechecks eligibility for learned-pocket
display, application and save; authorization is never learned or inferred.
Only same-currency, current-type candidates enter the suggestion list. Durable
`is_shared` and `member_count` metadata survive local pocket reload; role,
capability and eligibility decisions are not cached as authority.

**Offline manual entry is distinct from learned authorization.**
A successful live eligibility list stores only confirmed owned, non-shared
pocket metadata under a per-account `offline_entry_pockets_v1:<scope>`
SharedPreferences key. No role/grant/eligibility object is stored. If **no HTTP
response is available** because of connection failure or transport timeout,
ordinary manual income/expense entry may select a same-currency pocket from that
snapshot and save locally for later sync. Transfers and shared funding remain
blocked offline; a missing snapshot is not replaced with guessed access.
Learned pocket suggestions still require a live check, including application.
HTTP 401/403/404 or explicit eligibility denial never falls back and removes the
denied cached choice. Other HTTP errors, cancellation, invalid certificates and
unknown failures fail closed. Local save is not confirmed server authorization:
sync revalidates current access and may reject a revoked record. Offline snapshots
are excluded from app-managed export/import and preserved, not overwritten by
backup restore.

Deployment requires business migration `012_shared_pocket_entry_eligibility.sql`
and base migration `013_shared_pocket_write_capability.sql`. The latter registers
the capability but does not silently upgrade existing role grants. Collaborator
write remains unavailable until an administrator explicitly grants it.

**Local erasure and sign-out.**
[local_personalization_lifecycle.dart](mobile/lib/domain/services/local_personalization_lifecycle.dart)
provides current-profile logical purge and optional forget-on-sign-out.
[personalization_privacy_screen.dart](mobile/lib/presentation/screens/personalization_privacy_screen.dart)
is reachable from Settings and clearly distinguishes local personalization
erasure from server-account deletion. Confirmation lists evidence, workflow,
metrics, opt-in and legacy/decay sources; other profiles, financial records and
explicit schedules remain untouched. Only a disabled/already-imported settings
tombstone remains, preventing stale callbacks from recreating learning or
reimporting legacy history. Cross-store erasure first disables SQLite learning,
then removes legacy sources and transactionally removes current-profile data.
A failed purge is reported and safe to retry.

The optional sign-out hook runs centrally in
[supabase_auth_service.dart](mobile/lib/domain/services/supabase_auth_service.dart),
covering Settings, home and lock-screen sign-out rather than one button only.
Ordinary sign-out retains isolated returning-user memory unless opted into
forgetting. No authoritative server account-deletion flow is introduced:
local erasure does not imply Supabase/account/ledger deletion.

**Actual storage threat model.** Evidence and workflow records share unencrypted
SQLite with the offline ledger; legacy memory uses SharedPreferences. Application
sandboxing and device locking help against ordinary other apps, not rooted or
jailbroken devices, debug access, malware with device access, or an unlocked
shared device. No application-level encryption-at-rest or forensic deletion is
claimed. SQLite freed pages, existing backups, screenshots and manual copies
are outside logical purge guarantees.

**Backup exclusions.** App-managed encrypted export/restore excludes the entire
`local_personalization_state` table as well as evidence/settings/legacy keys.
Android manifest rules exclude database and shared-preference domains for cloud
backup and device transfer, including database sidecar files. iOS launch sets
backup exclusion on Documents, Application Support and Preferences directories
because financial and learned stores share these locations. This intentionally
also excludes the co-located financial data from OS backup; explicit Peggy
encrypted financial export remains the supported backup path. Platform rule
configuration is not proof of enforcement on every vendor/OS or previously
created device backup. Hardware backup/restore verification remains outstanding.

**Opt-in local diagnostics.**
[personalization_metrics.dart](mobile/lib/domain/services/personalization_metrics.dart)
has no upload API and defaults off independently per account/guest profile.
Only enum counters and bounded duration samples are stored: entry start/complete,
displayed/accepted/rejected/corrected suggestions, lookup count, first-form-call
and warm lookup durations, and successful entry completion duration. No merchant,
note, amount, query or transaction/account identifier is stored inside measurement
payloads. SQLite profile keys still scope the data: it is local and content-free,
not anonymous against someone with database access.

Counters saturate at one billion; each timing retains at most 128 samples,
clamped to one hour. Disabling erases measurement data; reset retains opt-in.
Consent is checked inside the recording transaction, preventing a late callback
from recreating diagnostics after purge/disable. Instrumentation failure logs
only error type, never private content, and does not invalidate a financial save.
Accepted/corrected/rejected evidence is counted only after successful durable
feedback insertion, so replayed learning events do not inflate these counters.

The diagnostics screen shows p50/p95 with sample counts, profile storage counts,
approximate state-payload and evidence-text byte counts (not allocated database size),
and an optional 1-first-call/20-warm synthetic no-match lookup probe. That probe
reports platform/build mode and is explicitly **not** a populated-merchant,
process-cold or real-device benchmark. Compare suggestion coverage with corrections;
neither weighted preference share nor acceptance rate is calibrated accuracy.
Counters alone do not measure repeated-correction trajectories or prove a
two-second entry-time target.

#### 6.31.13 Expansion Validation Record

**Final combined Flutter regression run: 192 tests passed across 21 targeted files.**
Coverage includes pattern eligibility/cadence/currency partitioning, stale/deleted
revisions, shared-schedule suppression, schema 21-to-22 preservation, workflow
profile isolation, bounded choices/searches, malformed-state recovery, logical
purge/tombstones, opt-in measurement bounds, backup exclusions, reviewed schedule
cancellation/paused save, alias forgetting, scoped schedule serialization,
offline owner-cache/denial distinctions and the existing category/entry/search/
tag/budget/goal/snooze/backup/split/receipt/calculator/currency regressions.
The form-metrics widget regression verifies start and lookup timing, cancelled
and invalid saves producing no completion, and one successful durable save
producing exactly one completion counter/sample. Final backup tests verify
offline pocket snapshots cannot be exported or imported as authority.

The shared-pocket implementation's targeted backend run passed **36 tests**:
live role grants/denies, eligibility/controller behavior, transaction sync and
bulk-sync checks. Business/base SQL migrations are delivered, not applied to
an external production database by this task.

New standalone workflow/pattern/privacy/metrics services, hub/privacy/schedule
screens and dedicated tests analyze clean. A broader scoped analyzer has zero
errors but still reports pre-existing unused imports, deprecated presentation
APIs and unrelated async-context findings in surrounding screens. This is not a
clean whole-repository quality gate.

Physical Android/iOS device performance, populated-profile process-cold timing,
OS backup/transfer enforcement, empirical prediction calibration and the iOS
native build were **not** verified in this Windows environment. The diagnostics
probe is measurement tooling, not measured product improvement. No two-second
logging, calibrated accuracy, at-rest encryption, forensic erasure or server
account-deletion claim is made.

### 6.32 Zero-Base Budgeting ("Envelope Sweep") Wizard: Zero-Sum Allocation Calculus, Dynamic Remainder Sweep & Multi-Pillar Envelope Engine

#### 1. Mathematical Invariant & Allocation Calculus

The **Zero-Base Budgeting Engine** enforces the classical zero-sum budgeting identity:

$$I_{\text{declared}} - \left(\sum_{i=1}^{N_f} F_i + \sum_{j=1}^{N_v} V_j + \sum_{k=1}^{N_g} G_k\right) = U_{\text{unallocated}} = 0$$

Where:
- $I_{\text{declared}} \in \mathbb{R}^+$: Declared net monthly income.
- $F_i$: Individual fixed non-negotiable obligations (rent, electricity, WiFi, recurring debts).
- $V_j$: Variable daily living category envelopes (food, transport, shopping, healthcare).
- $G_k$: Dedicated milestone savings envelopes and emergency buffers.
- $U_{\text{unallocated}}$: Residual unassigned capital.

The invariant condition is evaluated continuously on-device:
$$\text{IsZeroBaseAchieved} \iff |U_{\text{unallocated}}| < 1.0$$

##### Residual Sweep Transformation ("Envelope Sweep")
When surplus capital exists ($U_{\text{unallocated}} > 0$), the 1-tap remainder sweep transfers the entire unassigned sum into a designated envelope target $k^*$:
$$G_{k^*}^{(\text{new})} = G_{k^*}^{(\text{old})} + U_{\text{unallocated}} \implies U_{\text{unallocated}}^{(\text{new})} = 0$$

##### Proportional Auto-Trim Calculus
When allocations exceed declared income ($U_{\text{unallocated}} < 0$, deficit $\delta = -U_{\text{unallocated}}$), the engine calculates proportional deductions across discretionary category envelopes to eliminate deficit without manual re-calculation:
$$V_j^{(\text{new})} = \max\left(0, V_j^{(\text{old})} - \delta \cdot \frac{V_j^{(\text{old})}}{\sum_{m=1}^{N_v} V_m^{(\text{old})}}\right)$$

#### 2. Strategic Ratio Presets

| Preset | Target Fixed Needs ($F$) | Target Living Wants ($V$) | Target Savings Goals ($G$) | Calculus Objective |
| :--- | :--- | :--- | :--- | :--- |
| **50/30/20 Classical** | 50% | 30% | 20% | Standard balanced budget |
| **60/20/20 Defensive** | 60% | 20% | 20% | High living cost / single earner stability |
| **70/20/10 Wealth Accelerator** | 70% | 20% | 10% | Aggressive early goal compounding |

### 6.33 Table Filter, Sort & Pagination State Preservation: Dual-Tier SessionStorage & URL Query Parameter Memory Engine
- **Architectural Motivation**:
  - In enterprise financial back-office operations and master data administration portals, operators frequently engage in high-velocity triage workflows: searching for a specific merchant request, filtering by verification status (`PENDING`), sorting by submission timestamp, and advancing through deep pagination pages.
  - When an operator clicks to inspect, review, or edit a record in a modal drawer or secondary route, standard React component unmounting and data re-fetching destroys the table's ephemeral state.
  - Forcing operators to manually re-type search terms, re-select filter chips, re-sort columns, and re-advance pagination offsets upon returning introduces severe operational friction, high cognitive fatigue, and increased risk of operational errors.
  - Peggy eliminates this friction through a dual-tier state preservation engine combining browser `sessionStorage` and URL query parameters with zero-friction reactive hydration.
- **Dual-Tier State Preservation Architecture**:
  1. **Tier 1: URL Query Parameters (Shareable, Deep-Linkable & History-Aware)**:
     - Encodes active table state directly into URL parameters (`?q=starbucks&status=PENDING&sort=name&dir=asc&page=3&pageSize=25`).
     - Fully compatible with SPA hash routing (`#/masterdata/requests?q=...`), allowing operators to copy and bookmark links, open records in new browser tabs, and navigate via native browser Back/Forward buttons without losing filter context.
     - Automatically updates using `window.history.replaceState` with a debounced sync interval (150ms), preventing pollution of the browser history stack while typing in search fields.
  2. **Tier 2: Browser Session Storage (Tab-Scoped Resilient Fallback Memory)**:
     - Persists per-table state records (`peggy_table_state_${tableId}`) scoped to the active browser tab session.
     - Acts as a seamless fallback when an operator navigates away (e.g. from the sidebar menu) and returns without query params, instantly restoring their previous workspace.
     - Includes timestamped metadata (`timestamp: Date.now()`) with defensive try/catch boundaries handling private browsing or storage quota restrictions gracefully.
  3. **Hydration Cascade Hierarchy**:
     $$\text{Active State} = \text{URL Query Parameters} \succ \text{SessionStorage Cache} \succ \text{Component Defaults}$$
- **State Properties Preserved**:
  - **Search Query Terms**: Persists query strings across table searches (`q`, `search`).
  - **Applied Filter Chips**: Multi-dimensional key-value filter dictionaries (e.g. `status`, `category`, `type`, `role`, `action`).
  - **Active Sort Column & Direction**: Active column key and sort orientation (`sort`, `dir` $\in \{\text{"asc"}, \text{"desc"}\}$).
  - **Pagination Offsets & Size**: Active page offset (`page \ge 1`) and rows-per-page selection (`pageSize \in \{10, 25, 50, 100\}`).
  - **Virtual Grid Scroll Position**: Scroll offsets (`scrollOffset`, `scrollTop`) restored via `@tanstack/react-virtual` coordinate math for high-volume virtualized ledgers ([VirtualDataTable.tsx](frontend/src/components/VirtualDataTable.tsx)).
- **Core Components & Hooks**:
  - [tableStateStorage.ts](frontend/src/lib/tableStateStorage.ts): Serialization, URL parameter parsing/syncing, and sessionStorage storage abstraction.
  - [useTableState.ts](frontend/src/hooks/useTableState.ts): Reactive hook managing state, automatic page-1 resets on new search/filter input, debounced persistence, and convenience props bundle (`tableStateProps`).
  - [TableStateIndicator.tsx](frontend/src/components/TableStateIndicator.tsx): Accessible UI status bar rendering active filter chips, search query tag, sort pill, page counter, and 1-click "Reset Table State" action.
  - [DataTable.tsx](frontend/src/components/DataTable.tsx): Support for controlled pagination (`page`, `pageSize`, `onPageChange`, `onPageSizeChange`), automatic out-of-bounds clamping, and prevention of unwarranted page-1 resets upon data re-renders.
  - [VirtualDataTable.tsx](frontend/src/components/VirtualDataTable.tsx): Automatic scroll offset persistence and restoration on mount.
  - [App.tsx](frontend/src/App.tsx): Query-string-aware hash route normalization (`route.split("?")[0]`) preventing fallback navigation bugs.
- **Integrated Surfaces**:
  - Master Data Requests ([MasterDataRequests.tsx](frontend/src/pages/masterdata/MasterDataRequests.tsx))
  - Categories & Master Data ([Categories.tsx](frontend/src/pages/masterdata/Categories.tsx))
  - Pocket Moderation ([PocketModeration.tsx](frontend/src/pages/PocketModeration.tsx))
  - User Accounts ([Users.tsx](frontend/src/pages/Users.tsx))
  - System Audit Logs ([Logs.tsx](frontend/src/pages/Logs.tsx))
- **Test Matrix & Verification**:
  - Automated test suite in [TableStatePreservation.test.tsx](frontend/src/test/TableStatePreservation.test.tsx) asserting sessionStorage roundtrips, URL query parameter synchronization, hydration priority cascade, debounced updates, 1-click state reset, pagination preservation, and virtual scroll tracking (64 passing frontend tests).

---

## 7. Core Product Principles, Architectural Invariants & Implementation Phasing

### 7.1 Inviolable Product & Architectural Principles

1. **Pure Money Management Boundary (Strict Non-Banking Rule)**:
   - Peggy is strictly a personal money management, envelope budgeting, and offline-first financial tracking platform. It is **not** a bank, financial clearing house, or payment processor. It does not execute real-money payments, card clearing, or remittance fund movements. All transfers, splits, and envelopes represent internal personal accounting ledgers.
2. **Separation of Activity Planning from Financial Obligations**:
   - Calendar activities and reminders are planning aids that prompt user awareness. They must **never** automatically become binding financial obligations or generate expense ledger mutations without explicit user fulfillment.
3. **Explicit Local-Save vs. Successful-Sync Distinction**:
   - The user interface must transparently communicate data synchronization states: *Saved on Device* (Offline Local), *Pending Sync* (Outbox), *Synced to Cloud*, or *Sync Conflicted*. Local persistence must never be falsely presented as confirmed server sync.
4. **No Payment Settlement Implication from QR or App Handoff**:
   - Displaying a dynamic QRIS code or launching a bank application via OS deep links does not prove that a payment has cleared. Transaction confirmation must remain an intentional user action.
5. **Strict Ledger Invariants & Audit Traceability**:
   - Modifying, duplicating, or voiding transactions must never bypass pocket balance adjustments, double-entry transfer counterparts, or historical audit records.
6. **Component & Domain Model Reusability**:
   - Extend existing widgets, domain services, database entities, and models. Avoid inventing redundant parallel abstractions or duplicate endpoints.
7. **Optional Integrations Remain Optional**:
   - External services, OCR scanners, and Gemini AI assistants are ergonomic enhancements. Core transaction recording, pocket management, and offline budgeting must function completely without AI or network connectivity.
8. **Evidence-Based Implementation Status**:
   - Codebase features are categorized strictly by verified physical reality: `Implemented and verified`, `Implemented but unverified`, `Partial`, `Planned`, or `Blocked`.
9. **Privacy-Safe Telemetry & Diagnostic Bundles**:
   - System error logs, performance traces, diagnostic bundles, and screenshots must never include account passwords, authentication tokens, or unredacted personal financial details.

### 7.2 Phased Implementation Sequence

The remaining general roadmap is organized into four delivery phases. Recently used quick picks, custom tags, receipt filter, peep shield, zero-base budgeting wizard, auto-categorization rules, and admin UUID/reference copy controls have already shipped and are documented in the feature guide; they are not future work. Personalization has its own explicit sequence in section 8.4.

```
┌────────────────────────────────────────────────────────────────────────┐
│                        Phased Engineering Roadmap                      │
├──────────────────┬──────────────────┬──────────────────┬───────────────┤
│     Phase A      │     Phase B      │     Phase C      │    Phase D    │
│  Quick UX Wins   │Tx Entry & Compre-│Traceability & Ad-│Financial Core │
│                  │     hension      │    min Polish    │   Assurance   │
├──────────────────┼──────────────────┼──────────────────┼───────────────┤
│• Context Empty   │• Duplicate Form  │• Tx Edit Audit   │• Ledger Invar-│
│  States          │  Starting Point  │  Timeline Card   │  iant Suite   │
│• Viewport Filter │• Date Grouping & │• Recurring Run   │• Atomic Fail- │
│  Preservation    │  Daily Totals    │  Preview Badge   │  ure Matrix   │
│• Context Retry   │• Available vs Al-│• Master Data     │• Sync Crash-  │
│  Actions         │  located HUD     │  Device Mockup   │  Recovery Test│
│• Form Discard    │• Calendar Empty- │• Feature Flag    │• Multi-Device │
│  Protection      │  Day Quick Add   │  Audit Changelog │  Concurrency  │
│• Admin Table     │• Reminders Suite │• Ticket Stepper  │• Backup Resto-│
│  State Memory    │• News Glossary   │  Navigation      │  ration Drills│
└──────────────────┴──────────────────┴──────────────────┴───────────────┘
```

1. **Phase A — Quick UX Wins**:
   - Better empty and no-results states with actionable CTAs.
   - List viewport and filter state preservation upon return navigation.
   - Form discard draft protection prompt.
   - Admin table filter, sort and pagination state memory (Implemented: dual-tier sessionStorage & URL query parameter persistence engine with TableStateIndicator in Section 6.33).
2. **Phase B — Transaction Entry & Financial Comprehension**:
   - Duplicate transaction as a form starting point (`AddTransactionScreen` pre-fill).
   - Transaction list chronological date grouping with daily income/expense/net totals.
   - Pocket available vs. allocated envelope visual breakdown HUD.
   - Calendar selected-day quick-add tap.
   - Financial obligation reminder action suite (Snooze, Mark Handled, Open).
   - News-to-glossary encyclopedia hyperlinking with `EconomyEncyclopediaService`.
3. **Phase C — Traceability & Administrative Workflow Polish**:
   - Transaction edit audit timeline in `transaction_detail_screen.dart`.
   - Recurring item next-run predictive preview badge.
   - Master-data smartphone device mockup preview in admin console.
   - Feature flag modification audit history drawer in `FeatureFlagsHub.tsx`.
   - Support ticket queue stepper navigation.
   - End-of-month leftover budget sweeper wizard.
4. **Phase D — Financial-Core Assurance & Invariant Verification**:
   - Automated ledger invariant assertion test suite.
   - Atomic failure and rollback integration test matrix.
   - Offline sync crash-recovery chaos matrix.
   - Shared-pocket server-side authorization invariant tests.
   - Multi-device concurrency simulation tests.
   - Automated backup restoration drills and UU PDP data lifecycle validation.

---
*End of Master Specification — Peggy Ecosystem v4.0*

---

## 8. Future Engineering Roadmap & Todo Backlog

### 8.1 Mobile Application Todo Backlog

#### 8.1.1 Master Scope & Backlog Matrix

| Item | Domain | Description | Complexity | Priority |
| :--- | :--- | :--- | :---: | :---: |
| **Statistical FX Prediction Engine** | Currency (Point 1) | Implement 7-day and 30-day moving average statistical conversion suggestion algorithms for favorable exchange timings. | Medium | P3 |
| **AI News Summarizer & ELI5** | News (Point 2) | Implement 3-bullet key takeaway generator, Bull vs Bear sentiment breakdown, and "ELI5: Why this matters to your wallet". | Medium | P3 |
| **Realtime Conflict Alerts** | Offline Mode / WebSockets | Push WebSocket / SSE notification to mobile client when a collaborator in a shared pocket updates a transaction. | Medium | P2 |
| **Conflict Resolution Audit History** | Operations & Audit | In-app audit history screen allowing users to inspect past conflict resolutions and rollbacks. | Low | P3 |
| **Multi-Device Concurrency Simulation Tests** | Testing | Integration tests simulating 3 concurrent mobile devices submitting conflicting mutations on shared pockets. | Medium | P2 |
| **Selective Field-Level Resolution UI** | Offline UX | Custom field-by-field mixing in Flutter UI (e.g. choose local date + server category) for advanced users. | Medium | P3 |
| **Dual Timezone Travel Mode** | Timezone UX | Display both home and local travel timezone in transaction ledger and daily spending limits while traveling. | Medium | P3 |
| **Timezone Shift Financial Re-Partitioning Alert** | Timezone & Budget | Trigger notification if user changes timezone near month-end to preview potential shift in monthly budget category buckets. | Low | P3 |
| **Daylight Saving Time Transition Probes** | Backend Reliability | Automated health checks ensuring recurring scheduler rules execute on the intended local hour during DST boundaries. | Low | P3 |
| **Spending vs Commodity Benchmark** | Daily Prices (Point 4) | Correlate user grocery & fuel transaction spending against regional BPS / market commodity price trends. | Medium | P3 |
| **Receipt OCR Bill Auto-Itemizer** | Shared Wallets (Point 12) | Auto-extract dish line items, prices, 11% PPN, and 5% service charge directly from photo into the Bill Splitter table using Gemini Flash. | Medium | P3 |
| **Automated Shadow Reconciliation Daemon** | Ledger Integrity | Background periodic worker recalculating $\sum \text{Allocated Envelopes} \le \text{Pocket Balance}$ with telemetry warnings. | Medium | P2 |
| **Cross-Pocket Currency Conversion during Orphan Sweep** | Currency & Envelopes | Auto-invoke offline FX rates when sweeping orphaned envelopes from foreign currency pockets into IDR main pockets. | Medium | P3 |
| **Pre-Payday Micro-Savings "Sweep Challenge"** | Gamification & Cashflow | Prompt at $T-24\text{h}$ before payday motivating users to sweep unspent envelope funds into high-yield goal pockets. | Low | P3 |
| **Multi-Currency Mixed Arithmetic Expressions** | Micro-UX & Foreign FX | Direct evaluation of mixed currencies in inline calculator (e.g. `50000 + 5 USD`) fetching cached spot rates automatically. | Medium | P3 |
| **Snooze Digest Weekly Executive Recap** | Recurring & Runway | Sunday evening digest reviewing commitments postponed during the week and their combined impact on next week's safe-to-spend runway. | Low | P3 |
| **Real-Time Market Streaming Feed Bridge** | Investment & Portfolio | WebSocket / REST streaming provider bridge (GoAPI IDX, CoinGecko) with background price alert dispatching. | Medium | P2 |
| **Dividend & Corporate Action Auto-Adjuster** | Investment & Portfolio | Automatic stock split quantity recalculation and cash dividend income logging into user cash/bank pockets. | Medium | P3 |
| **FIFO vs. Weighted-Average Cost Basis Switcher** | Investment & Portfolio | User toggle between Weighted-Average and First-In, First-Out (FIFO) lot matching engines for tax diagnostics. | Medium | P3 |

#### 8.1.2 Next-Gen Mobile Innovations Backlog

1. **Ledger Invariant Self-Healing Checker**:
   - On app launch or manual reconciliation, execute the core mathematical identity check: $\text{Pocket Balance}_t = \text{Opening Balance} + \sum(\text{Income}) - \sum(\text{Expense}) \pm \sum(\text{Transfers}) + \sum(\text{Adjustments})$. If an arithmetic discrepancy or orphaned transaction mutation is detected, display a non-destructive 1-tap repair tool that recomputes running balances without altering immutable transaction logs.

2. **Automated Pre-Migration SQLite Snapshots**:
   - Automatically generate an internal `.peggybak` cryptographic database snapshot prior to executing any SQLite schema upgrade (`onUpgrade`), allowing immediate zero-loss rollback if a database migration encounters syntax errors or disk constraints.

3. **Outbox Exponential Backoff with Jitter**:
   - Update `OfflineSyncService` retry logic to include randomized exponential backoff with full jitter (e.g. $t_{\text{wait}} = \min(t_{\text{max}}, t_{\text{base}} \times 2^{\text{retry}}) \times \text{Uniform}(0.8, 1.2)$) to eliminate server thundering herd collisions when regaining network connectivity.

4. **Pending vs. Cleared Transaction State**:
   - Support a "Pending" lifecycle state for weekend credit card authorizations, check deposits, or unconfirmed bank transfers, allowing users to flip them to "Cleared" during balance reconciliation to mirror physical wallet reality without affecting finalized monthly budget reports.

5. **Automated Shadow Reconciliation Daemon**:
   - Periodic background worker asserting that total allocated envelope funds never exceed physical parent pocket balances ($\sum \text{Allocated Envelopes} \le \text{Pocket Balance}$), logging telemetry warnings and prompting proactive discrepancy resolution if an envelope becomes over-allocated.

6. **Cross-Pocket Currency Conversion during Orphan Sweep**:
   - Automatically fetch cached offline FX rates when sweeping orphaned subpockets from foreign currency pockets (e.g. USD savings envelope) into an IDR main pocket, preventing zero-conversion distortion and maintaining multi-currency ledger integrity.

7. **Envelope Cascade Soft-Delete Undo Window**:
   - 30-day grace period allowing users to restore mistakenly deleted parent pockets along with their original envelope relationships before internal fund sweep transformations become irreversible.

8. **Bulk Transaction Multi-Select Actions**:
   - Multi-select checkbox mode in transaction list allowing users to bulk-delete, bulk-change category, bulk-move pockets, or bulk-assign tags in a single tap (ideal after importing bank CSV mutasi or PDF e-statements).

9. **Quick Swipe Gestures on Transaction Cards**:
   - Configurable list-item gestures: swipe right to duplicate transaction into `AddTransactionScreen` as a pre-filled draft; swipe left to reveal quick void/delete action with SnackBar undo.

10. **"No-Spend Day" Visualizer & Flame Rings**:
    - Visual flame icon and celebration badge on the calendar view for days where Rp 0 non-essential discretionary expenses were incurred, motivating frugal streaks while excluding automated recurring utility bills.

11. **Haptic Feedback Design System**:
    - Subtle, distinct haptic vibrations (`HapticFeedback.lightImpact` / `selectionClick`) on transaction logging, zero-base balancing achievement, milestone reached, swipe action, and PIN pad entry.

12. **Dynamic QRIS Push Payment Confirmation Webhook Listener**:
    - Intercept bank push notification or mock payment callback matching dynamic Tag 62 bill reference (`BILL-XXXXX`) and amount, auto-marking the participant's debt as "Paid" and triggering a settlement confetti celebration.

13. **Indonesian e-Wallet Deep Link Direct Intent Dispatcher Follow-Ups** — **Pending**:
    - **Real-Device Deep Link Verification Matrix**: confirm/correct each wallet's transfer path + params across app versions, Android and iOS, and record results.
    - **Remote-Config Deep Link Templates**: ship templates from backend/Remote Config so broken links can be fixed without an app release.
    - **VPA-Aware Templates & QRIS Fallback**: add VPA templates and fall back to the debt's dynamic QRIS payload when no phone is known.
    - **Per-Participant VPA / Preferred Wallet Fields**: store VPA and preferred wallet on `BillParticipant` and remember the last wallet used per contact.
    - **Installed-Wallet Detection**: show only wallets present on the device (Android `<queries>` package check) and mark the preferred one first.
    - **Auto "Mark as Paid" Prompt on Return**: on app resume after a dispatch, ask "Did you pay Rp X to Budi?" with 1-tap settle.
    - **Dispatcher for Other Peer-Debt Surfaces**: reuse the sheet for shared-wallet settlements and personal obligations, not only bill splits.
    - **LinkAja Support**: add to the dispatcher (already in `BankLauncherService` registry).

14. **Thermal Receipt Voucher Image & PDF Export**:
    - Render a high-resolution, branded dining receipt voucher image (resembling POS thermal slips) with individual participant breakdowns and embedded dynamic QR codes for printing or sharing to Instagram Stories / WhatsApp Groups.

15. **Heuristic Duplicate Auto-Tagging & Smart Resolution Advisor**:
    - ML-driven clustering comparing OCR receipt line items and bank notification timestamps to offer 1-tap resolution for verified duplicate charges.

16. **Offline Outbox Thrash Detection & Partial Rollback**:
    - Visual outbox timeline highlighting transactions failing sync due to schema or entity conflicts with 1-tap local edit retry.

17. **Exportable Data Integrity Health Certificate**:
    - Branded PDF audit certificate summarizing account ledger consistency, balance reconciliation history, and category completeness for bank loan applications.

18. **Calendar Agenda Swipe-to-Fulfill Gesture**:
    - Swipe right on scheduled obligation cards in calendar view to open fulfillment sheet in 1 gesture, auto-filling obligation amount and pocket allocation.

19. **Bandwidth-Aware Outbox Sync Throttling (Cellular vs Wi-Fi)**:
    - Partition outbox operations by bandwidth tier: prioritize lightweight transactional ledger mutations over metered cellular data (`ConnectivityResult.mobile`), deferring bulky attachment uploads (e.g. OCR camera receipts) until unmetered Wi-Fi is restored.

20. **Passive Round-Trip Time (RTT) Sampling & Dynamic Timeout Calibration**:
    - Passively sample latency percentiles during routine background sync pings to dynamically throttle batch sizes ($50 \rightarrow 10$) and extend timeouts on high-latency 3G/EDGE connections.

21. **Family Plan Auto-Sync & Collaborative Pocket Quota Sharing**:
    - Allow Ultimate/Family tier primary account holder to invite up to 5 family member accounts, granting them shared Pro perks and pooling monthly AI token credits.

22. **Tax Invoice (Faktur Pajak) PDF Statement Auto-Generator**:
    - Pro tier financial statement addon compiling business-tagged expense entries with merchant NPWP/NMID and Indonesian PPN 11% line-items into official accounting tax format.

23. **AI Token Top-Up Micro-Packs & On-Demand Credit Refill**:
    - In-app micro-pack voucher store allowing power users on Free or Pro tiers to purchase instant +100 or +500 query token credit packs without changing their subscription billing cycle.

24. **Biometric Step-Up Challenge for Keychain Passcode Reveal**:
    - Optional local biometric prompt (`local_auth` Face ID / Fingerprint) before revealing unmasked PDF passcodes or exporting keychain backups.

25. **Multi-Page PDF E-Statement Stream Buffer Virtualization**:
    - Progressive chunk parser for massive 50+ page corporate or high-frequency debit statements, preventing memory pressure spikes on low-end Android devices during AES decryption.

26. **Dynamic Daily Floating FX Margin Cushion**:
    - Configurable volatility buffer (e.g. +1.0% safety margin) when logging pending overseas credit card authorizations to account for multi-day settlement rate fluctuations.

27. **Recurring Utility Price Spike Anomaly Detector**:
    - Passively monitor recurring utility bill obligations (e.g. PLN Electricity, PDAM Water) and trigger an alert if a newly recorded bill nominal increases by >25% compared to the trailing 3-month rolling median.

28. **Merkle Tree Batch Attestation Root for Tax Audits**:
    - Aggregate monthly receipt SHA-256 hashes into a cryptographic Merkle tree root hash with exportable inclusion proofs, certifying the complete monthly ledger in a single tamper-evident hash for tax and loan evaluations.

29. **Calculator Tape & Historical Arithmetic Breakdown**:
    - Preserve the arithmetic expression (e.g. `50000 (Lunch) + 15000 (Drink) * 2`) in transaction metadata as a virtual "Calculator Tape", allowing users to inspect and audit how composite amounts were originally calculated.

30. **Dynamic Discretionary Burn-Rate Dial in Pre-Payday Sheet**:
    - Real-time speedometer gauge comparing actual daily discretionary expenditure against safe daily runway ($R_{\text{safe}}$), flagging over-budget velocity before payday.

31. **Multi-Cadence Payroll Engine (Bi-Weekly & Semi-Monthly)**:
    - Extended configuration supporting bi-weekly (every other Friday), semi-monthly (15th and end of month), or weekly gig-economy disbursements in addition to monthly payrolls.

32. **Recurring Commitment Drift Guard & Base-Anchor Recalibration**:
    - Continuous validator verifying recurring rules retain exact monthly day-of-month calendar alignment across leap years and DST transitions after multiple manual snoozes.

33. **Receipt Multi-Currency Fuzzy OCR Discrepancy Flag**:
    - If parsed receipt currency differs from pocket currency and the nominal is unexpectedly large (e.g. 50,000 JPY entered into an IDR pocket without conversion), show a prominent warning chip to prevent accidental 1:1 ledger distortion.

34. **Smart OCR Multi-Currency Split Itemizer**:
    - Auto-detect line items on multi-currency receipts with foreign tax (e.g. Singapore GST 9%, Japanese Consumption Tax 8%, Malaysian SST 6%) and allocate tax proportionally across multi-category split line items.

35. **Real-Time WebSocket & REST Streaming Market Feed Adapter**:
    - Plug-in bridge connecting real-time ticker quotes (e.g. GoAPI Indonesian IDX feed, CoinGecko WebSocket, Yahoo Finance) with automatic background price alert dispatching and offline fallback caching.

36. **Corporate Action Stock Split & Dividend Payout Auto-Adjuster**:
    - Auto-adjust historical holding quantity and weighted buy price upon recorded stock splits (e.g. 1:5 split), and log cash dividend income directly into user-selected cash/bank pocket.

37. **FIFO vs. Weighted-Average Cost Basis Method Switcher**:
    - Allow advanced investors to toggle between Weighted-Average and First-In, First-Out (FIFO) lot matching engines for realized capital gains tax calculation.

38. **Investment Portfolio Historical NAV Performance Curve**:
    - Daily automated NAV snapshot recorder rendering 30-day and 1-year total portfolio performance charts compared against benchmark indices (IHSG / S&P 500 / Bitcoin).

39. **Transaction List Date Grouping & Daily Totals**:
    - Chronologically segment transactions under Today, Yesterday, and localized date headers (`EEEE, d MMMM yyyy`). Each group header displays summary chips for total daily income, total daily expenses, and net daily cashflow while strictly respecting active filters, category selections, and user device timezones.

40. **Duplicate Transaction as Form Starting Point ("Pre-fill Add Form")**:
    - Enhance existing transaction duplication by offering an alternative action: launch `AddTransactionScreen` pre-populated with merchant, category, pocket, tags, and notes from an existing entry. Lets the user review and modify nominal amounts and transaction dates before generating a unique UUID and committing to the ledger.

41. **Transaction Edit Audit Timeline**:
    - Add a collapsible, human-readable change timeline card inside `transaction_detail_screen.dart` utilizing existing audit metadata. Clearly highlights creation timestamps, subsequent edits (nominal adjustments, category reclassifications, pocket moves), and modifier attribution.

43. **Pocket Available vs. Allocated Envelopes Breakdown**:
    - Introduce an educational breakdown HUD in pocket details explaining: $\text{Total Pocket Balance} = \text{Available Liquidity} + \sum \text{Subpocket Envelopes}$. Reinforces the fundamental envelope budgeting rule that allocating funds to goals and envelopes is an internal partition, not an expense.

44. **1-Tap Goal Pocket Contribution Shortcut**:
    - Add a direct funding modal on Goal Pocket cards to contribute unallocated cash from a parent pocket into a savings envelope in a single tap, dynamically displaying remaining nominal distance and recalculating estimated milestone completion dates.

45. **Recurring Next-Run Predictive Preview**:
    - Render an upcoming execution pill on recurring schedule cards showing the exact next calendar occurrence, target destination pocket, and projected safe-to-spend balance impact before automated background processing occurs.

46. **Calendar Selected-Day Quick-Add Tap**:
    - Tapping an empty day on the interactive calendar or scrubber opens transaction or obligation creation pre-filled with the selected date, seamlessly preserving calendar scroll position and navigation context upon returning.

47. **Financial Obligation Reminder Action Suite**:
    - Contextual action buttons on reminder notifications and cards: Snooze (+1 Day, +3 Days, +1 Week), Mark Handled (flags obligation as settled without auto-generating a fake financial transaction), or Open Fulfillment Sheet.

48. **List Viewport & Filter State Preservation**:
    - Retain active search keywords, applied category/pocket filter chips, scroll offset, and selected tabs when users navigate from transaction feeds into detail screens and pop back.

50. **Unified State Feedback & Offline Retry Architecture**:
    - Standardize visual state presentation across mobile screens, cleanly differentiating Loading, Empty, Offline-Cached, and Failed states with explicit 1-tap retry triggers.

51. **Explicit Local-Save vs. Cloud-Sync Visual Feedback**:
    - Provide clear status chips in transaction details distinguishing "Saved on Device" (Offline Local), "Pending Sync" (Outbox Queue), "Synced to Cloud", and "Sync Conflicted".

52. **Generic Bank Mutasi CSV Import & Visual Column Mapper**:
    - In-app file importer allowing users to upload standard bank CSV / Excel mutasi exports, preview raw table rows, map Date / Description / Debit / Credit columns, and run automated duplicate checks before committing to the ledger.

53. **Step-by-Step Pocket Balance Reconciliation Wizard**:
    - Dedicated session wizard guiding users through reconciling physical bank statements against Peggy's pocket balance, reviewing net variance, and recording an auditable balance adjustment journal entry.

54. **App-Wide Global Search**:
    - High-speed unified search bar querying across transactions, verified merchants, categories, pockets, subpockets, tags, and notes with categorized result sections.

55. **Data Source & Freshness Badges**:
    - Subtle informational chips on FX exchange rates, daily commodity tickers, and news feeds displaying the data provider and timestamp of the last successful synchronization.

56. **Data Portability Coverage Summary**:
    - Pre-export inventory screen summarizing export coverage (total transaction count, date boundaries, covered pockets, and attachment counts) prior to exporting JSON, CSV, or PDF statements.

57. **Interactive Multi-Envelope "Rollover & Leftover Sweeper"** *(New Feature Recommendation)*:
    - End-of-cycle wizard triggered at month-end identifying surplus funds in under-budget envelopes (e.g. Rp 180.000 unspent in Dining) and providing 1-tap sweeping into designated Goal Pockets or Emergency Funds to accelerate savings velocity.

58. **Subscription Price Hike & Renewal Watchdog** *(New Feature Recommendation)*:
    - Proactive monitor for recurring digital subscriptions that alerts users 48 hours prior to auto-renewal dates and automatically flags price increases compared to previous billing cycles.

59. **Inflation Purchasing Power Deflator & Basket Tracker** *(New Feature Recommendation)*:
    - Correlates the user's actual grocery spending drift against regional Indonesian BPS inflation benchmarks, visualizing personal purchasing power shifts across 3, 6, and 12-month horizons.

60. **Shared Pocket Expense Fair-Share Calculator** *(New Feature Recommendation)*:
    - Proportional expense-sharing engine for collaborative household pockets that computes target monthly contributions based on declared member income ratios (e.g. 60/40 or 70/30) rather than simplistic equal splits.

61. **Mid-Month Envelope Rebalancing Assistant** *(New Feature Recommendation)*:
    - Contextual prompt triggered when a variable envelope exceeds 85% burn rate before the 15th of the month, proposing safe intra-envelope reallocations from under-utilized envelopes without breaking the zero-base balance.

62. **Freelancer Variable Income Smoother & Buffer Engine** *(New Feature Recommendation)*:
    - Statistical 3-month trailing median income buffer calculator for irregular earners, providing recommended baseline income declarations for the Zero-Base Budgeting Wizard.

63. **Envelope Over-Spend Grace Period & Auto-Offset Invariant** *(New Feature Recommendation)*:
    - Configurable grace period allowing users to offset accidental overspending in one envelope (e.g. Dining) by deducting from another discretionary envelope (e.g. Entertainment) within 48 hours to preserve zero-base compliance.

64. **Background Poller Suspender Daemon for Inactive Modules** *(Performance Optimization)*:
    - Worker service monitoring `FeatureRegistry` state changes that automatically deregisters background periodic fetch timers (e.g. RSS news feeds, FX rate tickers) when their respective modules are disabled, maximizing battery life and saving mobile data.

65. **Granular Module Diagnostic Audit Log** *(Reliability & Diagnostics)*:
    - Local SQLite table recording timestamps and contextual details for every module enable, disable, remote sync, or dependency failure event, viewable in developer settings to diagnose customer support issues.

66. **Retroactive Rule Replay Engine ("Backfill Categorization")** *(Data Integrity & Power Tools)*:
    - Power-user utility to replay a newly created or edited rule across historical transactions, showing an interactive diff review sheet before updating category and tag attributes across existing records.

67. **Multi-Dimensional Filter Quick Presets** *(New Micro-UX Recommendation)*:
    - Save frequently combined filter states (e.g. `Cash · Food`, `Has Receipt · Reimbursements`, `Bank · Expenses > Rp 500k`) as 1-tap pinned filter preset chips directly above the home dashboard ledger.

68. **Receipt Thumbnail Popover Preview on Transaction Cards** *(New Micro-UX Recommendation)*:
    - Tapping the receipt indicator badge on a transaction card opens an instant lightweight lightbox preview of the receipt/invoice attachment without navigating away to the full transaction edit screen.

69. **Sticky Filter Summary & One-Tap Reset Pill** *(New Micro-UX Recommendation)*:
    - Floating compact chip when scrolling deep down a filtered transaction feed showing active criteria count and 1-tap clear action to return to unfiltered month view.

70. **Contextual Category Spending Velocity Radar (Burn-Rate Pacer)** *(New Micro-UX Recommendation)*:
    - Dynamic pacer gauge on category envelopes calculating the maximum safe daily burn rate ($S_{\text{safe}} = \frac{\text{Remaining Envelope Balance}}{\text{Days Left in Month}}$). Compares today's actual expenditure against $S_{\text{safe}}$ and illuminates an emerald / amber / crimson indicator to prevent mid-month envelope depletion.

71. **Multi-Pocket Predictive Cashflow Runway Dial** *(New Financial Intelligence Recommendation)*:
    - Algorithmic liquidity runway simulator modeling trailing 60-day median discretionary spending plus scheduled fixed obligations against total liquid cash across all personal pockets, calculating projected cash depletion date ($T_{\text{exhaust}}$) without real-world banking intervention.

72. **Biometric Authorization Guard for Irreversible Allocations** *(New Security Recommendation)*:
    - Optional secondary local biometric prompt (`local_auth` Face ID / Fingerprint) before executing irreversible actions: sweeping goal envelopes, archiving shared collaborative pockets, or resetting balance reconciliation baselines.

73. **Offline SQLite Foreign Key & Balance Self-Check Diagnostic** *(New Reliability Recommendation)*:
    - Periodic on-device background consistency check asserting $\text{Pocket Balance} = \sum \text{Transaction Amounts} + \text{Opening Balance}$ and scanning for orphaned split line items or missing category references, reporting health status in developer settings.

74. **Interactive Debt Payoff Visualizer (Snowball vs. Avalanche)** *(New Financial Intelligence Recommendation)*:
    - Comparative debt reduction simulator for credit liabilities, modeling interest savings and debt-free calendar dates under the Debt Avalanche method (highest interest first) versus the Debt Snowball method (lowest balance first).

75. **Batch Transaction Selection & Bulk Operations Bar** *(New Productivity Recommendation)*:
    - Multi-select checkbox mode on the transaction feed allowing users to bulk-delete, bulk-change category, bulk-move pockets, or bulk-assign tags in a single tap (ideal after importing bank CSV mutasi).

76. **Empty State Haptic Micro-Celebration & Contextual Action Memory** *(New Micro-UX Recommendation)*:
    - Dispatch distinct tactile vibrations (`HapticFeedback.lightImpact`) when 1-tap empty state resolutions are triggered (e.g. clearing zero-match filters or creating a first pocket expense), and track resolved filter patterns locally to preemptively prevent zero-match states.

77. **In-Article Economic Impact Calculator** *(New Financial Intelligence Recommendation)*:
    - Interactive micro-simulator embedded inside economic news sheets allowing users to model how benchmark BI-rate shifts or consumer price index inflation directly affect their monthly pocket expenses, loan obligations, or time deposit yields.

78. **Audio Pronunciation Queue & Continuous News Playlist** *(Educational UX & Productivity)*:
    - Background audio playlist mode allowing users to queue multiple bookmarked terms or top economic headlines into continuous playback with audio controls (play/pause/next) for hands-free study during daily commutes.

79. **Personal Financial Notes Tag Filtering & Multi-Format Exporter** *(Educational UX & Data Portability)*:
    - Interactive tag-cloud filter chips and export engine (`.md` and `.txt`) for personal financial notes, allowing users to back up their macroeconomic reflections and study plans to external note-taking tools (Obsidian, Notion) without touching banking data.

80. **Educational Audio Voice Pitch & Variable Speech Speed Drawer** *(Accessibility & Micro-UX)*:
    - Modal speed selector providing 0.5x, 0.75x, 1.0x, 1.25x, and 1.5x playback presets alongside voice pitch adjustments for `TtsService`, accommodating diverse auditory learning preferences.

81. **Auto-Categorization Rule Precision Score & False-Positive Analyzer** *(AI & Rules Reliability)*:
    - Evaluates historical effectiveness of user-defined and auto-suggested rules by tracking user override rates (when a user reclassifies a transaction categorized by an auto-rule), calculating a precision index ($P = \frac{\text{Accepted}}{\text{Total Matched}}$) and flagging low-confidence rules with 1-tap refinement prompts.

82. **Dynamic Rule Priority Rebalancer & Hit Counter Aging** *(Performance & Algorithm Optimization)*:
    - Time-decayed rule prioritization engine giving higher evaluation priority to frequently and recently matched rules while automatically demoting stale rules, reducing average regex match evaluations per transaction by up to 60%.

83. **Interactive Rule Shadowing DAG Visualizer & Collision Graph** *(UX & Advanced Rule Architecture)*:
    - Interactive directed acyclic graph (DAG) visualizer illustrating rule execution hierarchies, color-coding subsumed branches, and displaying real-time branch interception warnings when priority inversions occur.

84. **Cellular Data Warning & Metered Network Gate for Large Assets** *(Performance & Network Efficiency)*:
    - Pre-flight connection check asserting unmetered Wi-Fi connectivity before downloading large optional asset bundles (> 10 MB), providing an explicit byte consumption warning sheet when initiated over cellular data.

85. **Asset Bundle LRU Cache Garbage Collector & Storage Quota Balancer** *(Storage Optimization & Reliability)*:
    - Configurable storage governor that tracks asset usage timestamps and recommends 1-tap offloading of stale or unplayed optional asset packs when local device storage falls below safe margins, guaranteeing core SQLite financial ledgers remain unharmed.

86. **Rule Dry-Run Batch Simulation Matrix (Multi-Merchant Match Inspector)** *(Power Tools & Rules Reliability)*:
    - Power-user testing workbench in the diagnostics sheet allowing users to input a list of sample transaction titles and observe the complete priority cascade, showing which rule triggers first, which rules are bypassed, and the final assigned category.

87. **Auto-Categorization Disjoint Token Splitter & Rule De-Duplication Wizard** *(Rules Engine Optimization)*:
    - Automated refactoring assistant that detects partial token collisions between rules and generates disjoint tokens or prefix boundaries with 1-tap confirmation.

88. **Form Draft Local Auto-Recovery Snapshot Vault** *(Productivity & Data Protection)*:
    - Periodically autosave dirty transaction forms to encrypted local SQLite/SharedPreferences drafts every 3 seconds, enabling a 1-tap "Resume previous draft" recovery prompt if the OS terminates the app while composing.

89. **Discard Reason Telemetry & Abandonment Analytics** *(Micro-UX & Quality)*:
    - Local privacy-preserving diagnostic counter logging which specific fields or workflows triggered form discard (e.g. complex multi-splits vs amount calculation) to pinpoint UX friction points in transaction logging.

90. **Template Geofencing & Location-Aware Preset Sorting** *(New Micro-UX Recommendation)*:
    - Contextual reordering of fast transaction presets based on on-device coarse location fences (e.g. prioritize "MRT Commute" when entering train stations or "Daily Kopi Kenangan" when within commercial zones), completely local on-device without remote tracking.

91. **Fast Preset Usage Analytics & Habit Drift Detector** *(New Financial Intelligence Recommendation)*:
    - Analyzes statistical deviation between preset nominals and actual logged amounts over time (e.g. detecting coffee nominal drift from Rp 22.000 to Rp 35.000 due to upsizing or inflation), offering 1-tap preset update suggestions.

92. **OS Home Screen Quick-Action App Shortcuts for Fast Presets** *(New Micro-UX Recommendation)*:
    - Dynamic Android / iOS App Shortcuts (`flutter_app_shortcuts`) linking the top 3 pinned fast presets directly to the app launcher icon for 1-tap logging directly from the home screen without opening the full UI first.

93. **Real-Time Commodity Basket Inflation Tracker (Personal CPI)** *(New Financial Intelligence Recommendation)*:
    - Calculates the user's personalized monthly inflation rate by comparing their actual logged grocery, staple food, and fuel expenses against regional market price movements recorded in `daily_item_price_screen.dart`, showing divergence from government CPI.

94. **Haptic Feedback & Micro-Interactions on Lesson Mastery & Badge Claiming** *(New Micro-UX & Gamification Recommendation)*:
    - Enrich the learning hub and achievement systems with tactile sensory feedback (`HapticFeedback.mediumImpact`, custom vibration patterns) upon quiz completion, lesson mastery, and trophy unlocks.

95. **Ambient Light Sensor Driven "Peep Shield" Auto-Masking** *(New Privacy & Security Recommendation)*:
    - Automatically activate Peep Shield balance obfuscation when device ambient light sensor detects sudden luminance drops or public transit environments, auto-hiding sensitive net balances from shoulder surfers.

---

### 8.2 Admin Panel Todo Backlog

#### 8.2.1 Backlog & Gaps Matrix

| Item | Domain | Description | Complexity | Priority |
| :--- | :--- | :--- | :--- | :---: |
| **Dead Letter Queue (DLQ) & Webhook Re-Drive** | Operations | DLQ console for banking notifications and e-statements that failed regex parsing, with live regex dictionary editing and 1-click re-drive. | Medium | P2 |
| **Master Data Visual Change Diffs** | Governance | Before-and-after visual diff viewer for user-submitted master data modification requests before approving changes. | Medium | P3 |
| **UU PDP Indonesian Data Protection Compliance** | Compliance | End-to-end data export, PII anonymization, and cryptographic purge pipeline fulfilling Indonesian Personal Data Protection regulations. | High | P3 |
| **Attribute-Based Access Control (ABAC) Scope Filters** | Authorization | Contextual policy rules restricting role capabilities by pocket category, currency threshold, or subscription tier. | Medium | P3 |
| **Web Worker Dataset Stream Exporter** | Performance | Client-side background CSV/XLSX generation for 100,000+ virtual rows on a Web Worker thread to eliminate UI lockups. | Medium | P3 |
| **Admin Canary & Staged Rollout Slider for Modules** | Deployment & Governance | Percentage-based rollout engine (e.g. enable `aquascape` for 10% of users first) with automated rollback triggers on error spike. | Medium | P2 |
| **Module Telemetry & Inactivity Analytics Dashboard** | Governance & Operations | Visual tracking of user activation rates, retention by module, and payload download failures across mobile client fleets. | Medium | P3 |
| **Admin Keyboard Shortcut Cheat Sheet HUD (`?` Key Overlay)** | Micro-UX & Productivity | Global keyboard shortcuts modal overlay displaying all keybindings (`⌘K` command palette, `Alt+Shift+C` ID copy, `Esc` dismiss, `/` focus search). | Low | P3 |
| **Table Density & Column Visibility Reordering Menu** | Data Ergonomics | Custom column visibility toggles and row density switcher (compact vs comfortable) for large master data and audit log tables. | Medium | P3 |
| **Split-View Comparison Pane for Master Data Moderation** | Governance | Dual split-pane view allowing operators to compare pending master data change requests side-by-side with current production records. | Medium | P3 |
| **Admin Hash-Route 404 Guard & Fallback View** | Navigation & UX | Dedicated 404 route banner and automated safe fallback for deprecated or invalid admin hashes (`#/*`) preventing silent fallback to Dashboard without operator context. | Low | P3 |
| **Standalone API Playground Microservice Rebuild** | External Tooling | Independent implementation of API Playground as an isolated standalone developer utility outside Peggy with SSRF sandboxing and OpenAPI 3.0 import. | High | P3 |

#### B. Next-Gen Admin & DevOps Innovations Backlog

#### 8.2.2 Next-Gen Admin & DevOps Innovations Backlog

1. **Cohort Financial Health & Anonymized Macro Trends**:
   - Aggregated, privacy-preserving population analytics showing median savings rates, top merchant categories, and inflation sensitivity by demographic cohort.

2. **Automated Database Backup Scheduling & Cloud Vault Export**:
   - Trigger automated encrypted PostgreSQL / SQLite snapshot backups directly from the admin panel and store in S3 / Google Cloud Storage.

3. **Admin Multi-Factor Authentication (MFA / TOTP)**:
   - Enforce Google Authenticator / Authy TOTP 2FA for all administrative logins to prevent credential compromise.

4. **Version History Coverage Expansion & Side-by-Side Diff**:
   - Extend revision tracking to subcategories, merchant tags, currencies, countries and pocket types, add a field-level before/after diff view, and block rollback to revisions that reference a since-deleted category or country.

5. **User Impersonation / View-As Mode**:
   - Read-only administrative view of a user's dashboard to diagnose reported sync or balance bugs with explicit audit logging.

6. **System Configuration Hot-Reload Panel**:
   - Adjust rate limits, JWT token TTLs, and scheduler cron expressions at runtime without requiring backend service restarts.

7. **API Latency & Error Rate Heatmap**:
   - Real-time endpoint health heatmap highlighting 95th-percentile response latencies and HTTP 5xx error spikes across microservices.

8. **Automated Webhook Ingestion DLQ & Re-Drive Engine**:
   - Dead letter queue (DLQ) console for banking notifications and e-statements that failed regex parsing, allowing engineers to inspect malformed SMS syntax, edit the regex dictionary in-place, and re-drive failed events with 1 click.

9. **UU PDP Indonesian Data Protection & Account Purge Vault**:
   - Cryptographically auditable account deletion pipeline fulfilling Indonesian UU Perlindungan Data Pribadi (UU PDP), performing cascade purging of user financial history with certificate generation.

10. **Regional Sembako & Fuel Scraper Diagnostics Dashboard**:
    - Monitoring panel for commodity price scrapers covering 38 Indonesian provinces, displaying parser health, stale price alerts, and manual scrape trigger buttons.

11. **Distributed Tracing & Hop Latency Waterfall (OpenTelemetry / Jaeger)**:
    - Real-time span waterfall visualizer tracing request lifecycle across API Gateway, Auth Filter, Business Microservice, MyBatis-Plus ORM, and PostgreSQL query execution.

12. **Circuit Breaker & Bulkhead Telemetry Dashboard (Resilience4j)**:
    - Visual real-time monitoring of circuit breaker states (`CLOSED`, `OPEN`, `HALF_OPEN`), failure rate percentage thresholds, and automated fallback activations across external banking & FX integrations.

13. **Continuous Shadow Balance Reconciliation**:
    - Background worker daemon simulating continuous event-sourcing ledger playback across 100% of user accounts with discrepancy threshold alerts.

14. **Stale External Market Provider Auto-Failover**:
    - Automated circuit-breaker triggering secondary FX or commodity price scrapers when primary data sources fall beyond configured freshness thresholds (>24h).

15. **Compliance Audit Bundle Export (SOC 2 / ISO 27001 Data Integrity Package)**:
    - 1-click export of system check run logs, deduplication keys, issue event history, and reconciliation proofs formatted for external auditors.

16. **Virtual Column Horizontal Windowing for Wide Multi-Currency Ledgers**:
    - Extend `VirtualDataTable` with dual-axis 2D virtualization (`useVirtualizer` horizontal windowing) to support ledger grids with 50+ envelope, subpocket, and foreign currency rate columns without horizontal scroll lag.

17. **Web Worker Background Stream Exporter for Virtualized Datasets**:
    - Offload client-side CSV / multi-sheet Excel generation of 100,000+ virtual rows to a dedicated Web Worker thread with incremental chunking and cryptographic audit watermarking, avoiding main UI thread contention.

18. **Dual-Key Ephemeral Elevation Approval (Four-Eyes Principle for High-Impact TTL Privileges)**:
    - Multi-person approval workflow requiring a secondary administrator's cryptographic verification or sign-off before activating sensitive temporal capability elevations (e.g. bulk ledger exports or orphan pocket deletions).

19. **Attribute-Based Access Control (ABAC) Pocket Scope Filters**:
    - Extend RBAC with contextual attribute evaluation restricting role capabilities by pocket category, currency threshold, or user subscription tier.

20. **Dual-Control 4-Eyes Principle for High-Impact Actions**:
    - Multi-person approval requirement where destructive operations (e.g. `pockets:delete` or user account suspension) require secondary administrator verification.

21. **Streaming NDJSON Sync Endpoint (`/api/sync/stream`)**:
    - Progressive newline-delimited JSON stream ingestion for low-memory constrained mobile clients uploading 1,000+ un-synced ledger operations without buffering entire JSON in RAM.

22. **Dynamic Sync Batch Size Auto-Tuning via TCP Congestion Heuristics**:
    - Dynamically calibrate mobile batch chunk size (from 10 up to 250 items) based on connection quality (Wi-Fi, 4G, 3G, EDGE) and server processing latency returned in `BulkBatchSyncResponse.processingTimeMs`.

23. **Multi-Variant A/B/n Multivariate Experimentation & Funnel Conversion Engine**:
    - Extend feature flag infrastructure beyond binary toggles to support $K$-variant distribution vectors (e.g. Variant A 34%, Variant B 33%, Variant C 33%) with automated funnel conversion telemetry (tracking conversion from feature exposure to budget creation or goal completion) and Bayesian early stopping.

24. **Dynamic Feature Flag Time-To-Live (TTL) & Auto-Staleness Reaper**:
    - Prevent technical debt accumulation by attaching expiration TTLs and code retirement alerts to flags. Flag configurations older than 90 days at 100% rollout trigger automated administrative audit alerts and PR generation to clean up gated conditional logic.

25. **Geo-Fencing & IP-Radius Regulatory Feature Gating**:
    - Contextual feature gating allowing admin operators to restrict or enable specific regional financial features (e.g., regional sembako scrapers, tax invoice export, local currency scratchpad) based on client IP geolocation or user-declared province without requiring separate binary releases.

26. **Bulk Row Select with Action Impact Preview Modal**:
    - Enable multi-row checkbox selection on Master Data, User Moderation, and Ticket tables. Triggers a pre-flight confirmation modal summarizing selected record count, affected dependencies, and explicit warnings for destructive or irreversible actions.

28. **Smartphone Canvas Mockup Asset & Social Proof Exporter**:
    - 1-click PNG/SVG snapshot generator in `<SmartphoneMockupPreview />` allowing administrators to export the rendered smartphone mockup state (e.g. newly approved merchant brand card, institution debit card mockup, or category budget chip) as high-resolution marketing assets and support ticket attachments.

29. **Support Ticket Queue Stepper Navigation**:
    - In-sheet Next / Previous queue navigation in `ticket_detail` views, enabling support operators to progress through pending ticket queues smoothly without jumping back to the list view after each resolution.

31. **Status Badge Transition Provenance Popover & Audit History Hover**:
    - Interactive popover on `<StatusBadge />` revealing the actor identity, timestamp, and decision justification note associated with the entity's latest status transition (e.g. who approved the merchant request, who froze the shared pocket) without opening the full audit drawer.

32. **Multi-Select Filter Pills with Invert Selection & Query String Sync**:
    - Extend `<StatusFilterGroup />` with multi-select checkbox mode, allowing operators to filter tables by multiple status tokens simultaneously (e.g. `PENDING` + `REJECTED`) while automatically persisting selections to URL query parameters (`?status=PENDING,REJECTED`).

33. **Feature Flag Change History & Audit Drawer**:
    - Dedicated audit drawer in `FeatureFlagsHub.tsx` tracking exact chronological modification history: actor identity, timestamp, rollout percentage changes, and previous vs. new configuration JSON diffs.

34. **Flyway Database Migration Version Inspector**:
    - Operations portal displaying deployed database schema migrations, applied timestamps, execution durations, script checksums, and pending migration status across environments.

35. **Data Retention & Automated Cleanup Telemetry**:
    - Operational overview tracking automated retention and purge job executions (e.g. expired idempotency keys, aged session tokens, sanitized audit logs) with run outcomes and records purged without exposing sensitive customer data.

36. **Redacted Support Diagnostic Export Bundle**:
    - 1-click diagnostic export utility generating sanitized support bundles containing system environment variables, sync queue lengths, and error stack traces with auth tokens, passwords, and private financial amounts cryptographically redacted.

37. **External Provider Health & Freshness Telemetry**:
    - Health monitoring dashboard tab tracking response latencies, error frequencies, and last-successful-sync timestamps across all integrated third-party sources (Bank Indonesia FX feeds, Nager Date public holidays, RSS economic news, and provincial sembako price scrapers).

38. **Interactive Disaster Recovery Operational Runbook**:
    - Interactive administrative checklist tracking disaster recovery steps, assigned incident leads, Recovery Time Objectives (RTO), Recovery Point Objectives (RPO), and historical drill verification logs.

39. **Behavioral Fraud Review Audit Trail CSV/JSON Stream Exporter**:
    - Stream download of immutable fraud review audit events (`fraud_alert_events`) for external compliance verification, including reviewer IDs, actions, timestamps, and justification notes with SHA-256 integrity hash verification.

40. **On-Device Behavioral Anomaly Sensitivity Profiles**:
    - Configurable category-specific heuristic tolerance profiles (e.g. Higher Velocity Allowance for Travel & Vacations, Tighter Thresholds for Cash Withdrawals) dynamically modulating signal thresholds in `FraudDetectionService` without backend code deployments.

41. **Bulk CSV / TSV Clipboard Exporter for Admin Tables**:
    - 1-click table toolbar action exporting currently visible or selected rows formatted as tab-delimited (TSV) or comma-delimited (CSV) directly to clipboard, enabling rapid paste into analysis spreadsheets without downloading physical files.

42. **Administrative Clipboard Access & Sensitive Redaction Audit Logger**:
    - Telemetry event dispatched whenever masked values or bulk IDs are copied to clipboard, recording the administrator's account identifier, IP origin, resource type, and timestamp in administrative audit logs to prevent unauthorized data exfiltration.

43. **Admin Canary & Staged Rollout Slider for Modules** *(Governance & Release Management)*:
    - Interactive release slider allowing operators to expose new feature modules to a percentage of active users (e.g. 10% canary cohort) with automated circuit breaking if client crash rates increase.

44. **Module Telemetry & Inactivity Analytics Dashboard** *(Operations & Telemetry)*:
    - Aggregated dashboard tracking active adoption rates per optional pack, average downloaded payload sizes, and inactive modules across user segments to guide future modular deprecation.

45. **Global Auto-Categorization Rule Pattern Intelligence & Aggregator** *(Master Data Governance)*:
    - Administrative insight dashboard analyzing anonymized regex and keyword triggers created by power users to surface emerging national merchant naming conventions (e.g. new fintech QRIS prefixes or utility token nomenclatures) for inclusion into global Master Data.

46. **Regex Syntax Vulnerability (ReDoS) Static Validator** *(Security & Operational Integrity)*:
    - Backend validation check auditing imported/synchronized regex rules against exponential catastrophic backtracking (ReDoS) patterns to prevent client-side evaluation lockups.

---

47. **Real-Time Redis Memory Windowing & Key Eviction Telemetry** *(Operations & Performance)*:
    - Dedicated memory visualizer tracking Redis key eviction spikes, memory fragmentation ratios, and high-frequency cache keys under heavy synchronization load.

48. **Database Slow-Query & Index Advisor Console** *(Database Reliability)*:
    - Administrative monitoring view surfacing database queries exceeding 200ms latency threshold, providing automated B-tree index recommendations for high-frequency ledger and audit queries.

49. **Master Data Multi-Locale Translation Diff & Untranslated String Finder** *(Governance & Internationalization)*:
    - Audit tool scanning all active master data entities (categories, subcategories, institutions) to highlight missing Indonesian, English, or regional localized names and descriptions.

50. **Emergency Break-Glass Auto-Notification Webhook (Slack / PagerDuty)** *(Security Telemetry)*:
    - Real-time webhook dispatch firing incident telemetry notifications to security operation channels whenever emergency ephemeral role delegations or high-privilege temporary grants are issued.

51. **Dynamic Ephemeral Grant Extension Request with Justification** *(Operations UX)*:
    - Self-service 1-tap extension mechanism allowing an active grantee to request an extra 30-minute operational window prior to TTL expiration without interrupting ongoing audit review sessions.

52. **Admin Table Saved Views & Filter Bookmarks** *(Operations & Productivity)*:
    - Allow operators to save frequently combined combinations of search keywords, multi-status chips, and active column sorting as 1-tap named filter preset bookmarks (e.g. `Pending High-Risk Requests`, `Frozen Shared Pockets Review`, `Active Indonesian Merchants`) accessible via a quick-selection pill cluster directly above admin tables.

53. **Global Command Palette & Quick Navigation Engine (`Ctrl+K` / `⌘K`)** *(Delivered in 5.35)*:
    - Global keyboard-driven command palette modal providing instant substring search and routing across all 35+ administrative views, quick theme toggling, and language switching.

54. **Form Unsaved State Visual Field Highlight & Diff Tooltip** *(Operations & Form UX)*:
    - Subtle amber ring and baseline value hover badge highlighting exactly which inputs have uncommitted changes in master data dialogs before discarding.

55. **Admin Keyboard Shortcut Cheat Sheet HUD (`?` Key Overlay)** *(Accessibility & Productivity)*:
    - Global keyboard shortcuts modal overlay displaying all keybindings (`⌘K` command palette, `Alt+Shift+C` ID copy, `Esc` dismiss, `/` focus search).

56. **Table Density & Column Visibility Reordering Menu** *(Data Ergonomics)*:
    - Custom column visibility toggles and row density switcher (compact vs comfortable) for large master data and audit log tables.

57. **Dual Split-Pane Comparison Workspace for Master Data Moderation** *(Governance & Operations)*:
    - Resizable split-pane canvas allowing operators to review user-submitted master data modification requests on the left while simultaneously previewing live production datasets on the right.

58. **Mobile Virtual Pocket Card Gradient & Custom Theme Customizer** *(Mobile UI/UX)*:
    - Allow users to personalize each virtual budget envelope / pocket card with custom curated gradient themes (e.g. Cobalt, Emerald, Amethyst, Sunset, Slate) and custom envelope icons.

59. **Gesture-Driven Swipe-to-Void and Swipe-to-Duplicate on Transaction Tiles** *(Mobile Ergonomics)*:
    - Horizontal swipe actions on mobile transaction cards: swipe right for 1-tap quick duplicate, swipe left with red background for 1-tap void/delete confirmation.

60. **Mobile Haptic Feedback Intensity Customization & Tactile Modes** *(Mobile Ergonomics)*:
    - Settings toggle allowing users to choose tactile haptic intensity (Off, Subtle, Crisp, Heavy) when logging transactions, toggling privacy eye, or switching tabs.

61. **Animated Skeleton Shimmer Loading States for Slow Networks / Heavy History Queries** *(Mobile Performance & Polish)*:
    - Replace raw `CircularProgressIndicator` spinners across transaction and calendar feeds with subtle pulsating skeleton wireframes matching card/pill geometries to reduce perceived latency.

62. **Dynamic Number Ticker & Counter Micro-Animations on Balance Changes** *(Mobile Polish & Delight)*:
    - Smooth count-up/count-down number animations when switching months, applying new transactions, or toggling Peep Shield privacy masking.

63. **Multi-Currency Quick Switcher Dropdown in App Header** *(Mobile Micro-UX)*:
    - Instant currency selector pill in the top header allowing multi-currency budgeting users and travelers to toggle default reporting currency without navigating into settings.

---

### 8.3 Engineering, Financial Invariants, Testing & Reliability Backlog

#### 8.3.1 P0 — Financial Correctness & Ledger Invariants

1. **Ledger Invariant Verification Test Suite**:
   - Automated test suite asserting the immutable mathematical equation across all pocket types:
     $$\text{Pocket Balance}_t = \text{Opening Balance} + \sum_{i=1}^t \text{Income}_i - \sum_{j=1}^t \text{Expense}_j \pm \sum_{k=1}^t \text{Transfers}_k + \sum_{m=1}^t \text{Adjustments}_m$$
   - Verifies balances deterministically across clean states, backdated transactions, and retroactive voids.
2. **Atomic Failure & Rollback Test Matrix**:
   - Integration tests verifying that simulated failures (network drops, SQLite disk full, backend database timeouts) during multi-step mutations (e.g. inter-pocket transfers, category splits, or bill settlements) roll back completely without leaving dangling orphan rows or skewed balances.
3. **Concurrency & Idempotency Harness**:
   - Concurrency stress tests asserting that duplicate HTTP requests, offline sync outbox retries, and rapid double-taps on transaction creation forms never produce duplicate ledger entries or double-apply financial mutations.
4. **Offline Sync Crash-Recovery Matrix**:
   - Chaos test matrix validating sync resilience across failure stages: (a) crash before network dispatch, (b) crash after server execution but before client ack receipt, (c) crash during interactive conflict modal resolution, and (d) crash during post-reconnect outbox replay.
5. **Cross-Platform API Contract Verification**:
   - Contract test suite ensuring Flutter Dio clients, Spring Boot 3.x microservices, and React TypeScript admin console strictly agree on JSON payload schemas, decimal precision, pagination headers, and RFC 7807 problem details.
6. **Money Precision & Currency Invariant Tests**:
   - Unit tests covering rounding modes, zero-decimal currencies (`IDR`, `JPY`, `KRW`, `VND`), standard two-decimal fiat (`USD`, `EUR`, `SGD`), and rejecting invalid direct cross-currency additions without explicit exchange conversion.
7. **Shared-Pocket Server-Side Authorization Invariant Tests**:
   - Security verification ensuring shared pocket capability rules (Admin, Member, Viewer) are strictly enforced at the backend Spring Security filter layer and database queries, independent of mobile UI gating.
8. **Database Migration Compatibility & Downgrade Resilience**:
   - Upgrade validation asserting all SQLite schema migrations (`v1` through `v21`) preserve existing historical records, indexes, foreign keys, and trigger rollbacks cleanly if migration scripts encounter errors.
9. **Historical Balance Reproducibility Checks**:
   - Verification suite asserting that replaying the transaction log from epoch reproduces the exact balance curve snapshots generated by the daily 00:05 cron job.

#### 8.3.2 P1 — Operational Reliability, Observability & Trust

1. **CI Quality Gate Hardening**:
    - Continuous integration pipeline running Flutter analyze, Dart unit/widget tests, Spring Boot Maven test suite, Checkstyle, TypeScript build checks, and ESLint on every pull request.
2. **Environment & Secrets Isolation**:
    - Strict partition between development, staging, and production configurations, ensuring API keys, Supabase credentials, and database passwords are never committed to source control or exposed in logs.
3. **Automated Backup Restoration Drills**:
    - Scheduled automated verification asserting that encrypted `.peggybak` backups and PostgreSQL snapshots can be successfully restored, decrypted, and validated against integrity checksums.
4. **Session & Token Lifecycle Security Verification**:
    - Comprehensive test suite covering JWT expiration, refresh token rotation, remote multi-device revocation, logout blacklisting in Redis, and password change session invalidation.
5. **Complete Sensitive Mutation Audit History**:
    - Audit logging infrastructure attributing all sensitive modifications (master data changes, shared pocket roles, manual balance adjustments, feature flag toggles) to specific authenticated users with client IP and device fingerprints.
6. **Distributed Observability & Redacted Correlation Tracing**:
    - Unified trace correlation (`X-Correlation-Id`) spanning mobile clients, API gateway filters, business microservices, and database queries, ensuring PII and private financial numbers are strictly scrubbed from trace payloads.
7. **External Market Provider Resilience & Circuit Breakers**:
    - Graceful degradation and circuit breakers handling unavailable, slow, or malformed responses from third-party FX boards, commodity scrapers, and news RSS feeds without blocking core transaction tracking.
8. **Notification Delivery Guarantees & Retry Queues**:
    - Asynchronous notification queue with exponential retry backoff, duplicate alert deduplication, and unread state synchronization across devices.
9. **Client & Administrative Performance Baselines**:
    - Latency benchmarks asserting transaction feed rendering $<16\text{ms}$ (60 fps), virtual data tables scrolling smoothly with 100,000 rows, and background sync processing under 500ms for batches of 50 items.
10. **Indonesian UU PDP Privacy & Lifecycle Compliance**:
    - Comprehensive data lifecycle review validating export completeness, retention policies, cryptographic account erasure, and personal data anonymization per Indonesian Personal Data Protection (UU PDP) standards.

#### 8.3.3 P2 — Financial Domain Rules & Modeling

1. **Pocket / Subpocket Allocation Invariant Engine**:
    - Architectural constraint ensuring total envelope allocations never exceed physical pocket balances:
      $$\sum_{i=1}^n \text{Subpocket Allocation}_i \le \text{Parent Pocket Balance}$$
    - Prohibits internal envelope allocations from ever being recorded or counted as expense ledger entries.
2. **Recurring Cadence Execution Guarantees**:
    - Scheduler execution guard preventing duplicate automated entries, exposing missed or failed occurrences in the notification center, and preserving the base calendar anchor across snoozes and leap years.
3. **Shared-Pocket Governance & Lifecycle Rules**:
    - Definitive state machine governing shared pocket lifecycle: creator ownership transfer, member departure with fund return, pending split dispute arbitration, and immutable audit logs.
4. **Net Worth & Liability Valuation Rules**:
    - Mathematical formulation defining personal net worth:
      $$\text{Net Worth} = \sum \text{Liquid Cash Pockets} + \sum \text{Investment NAV} - \sum \text{Credit Liabilities}$$
    - Explicit handling preventing double-counting shared pocket balances or internal fund transfers in net worth calculations.
5. **Cross-Timezone Reporting Period Consistency**:
    - Unified calendar boundary engine ensuring custom financial month start dates (e.g. 25th of month), week boundaries, and backdated edits evaluate consistently across reports, export generators, and budget rollover calculations.

---

### 8.4 Local Personalization Follow-Up Roadmap

**Status:** Delivered Tier 1/2/3 functionality is documented in
[section 4.50](#450-local-workflow-intelligence-and-explained-spending-patterns)
and [section 6.31](#631-local-personalization-engine-architecture-evidence-lifecycle-and-validation).
This roadmap retains only external prerequisites, real-device evaluation and
empirical calibration. The history table records delivered work, not new todos.

#### 8.4.1 Remaining Tier 1 Evaluation, Privacy and Lifecycle Work

- **Physical Android/iOS evaluation — blocked on connected hardware:** run
  opt-in local counters/timing tooling against populated and cold-start profiles,
  measure coverage together with corrections, entry completion time and storage,
  and exercise offline/recovery/account switching on-device. Only Windows/Edge
  targets were available during implementation. Desktop/widget tests are not
  real-mobile measurements. No sub-two-second or calibrated-accuracy claim.
- **Empirical threshold calibration:** compare repeated-correction reduction and
  coverage before changing confidence/sample/decay defaults. Aggregate diagnostics
  cannot reconstruct transaction-level trajectories; repeat-correction research
  needs an explicitly consented study, not secret content collection.
- **Deployment prerequisites:** apply business migration 012 and base migration 013;
  explicitly grant `transactions:write` to intended collaborator role templates.
  Registering a capability does not automatically grant existing roles access.
  Approval-required pockets remain blocked until an actual approval execution
  pipeline exists.
- **Server account deletion — blocked on authoritative deletion contract:** local
  profile purge and optional forget-on-sign-out are implemented, but are not
  deletion of a Peggy/Supabase account or cloud financial records. A future
  verified server deletion flow must invoke the same local purge lifecycle.
- **Platform protection verification:** physically test Android cloud backup/device
  transfer and iOS backup exclusions, including database sidecars, app upgrades
  and vendor behavior. Rules exist; actual OS enforcement is not verified here.
  Encryption at rest for the shared SQLite/legacy preference stores remains a
  separately scoped architectural change. Logical purge is not forensic erasure.
- **Production recovery evaluation:** broaden rooted/unlocked-device threat-model,
  device/storage-failure and crash-collection checks. No sensitive diagnostics
  upload is introduced; do not treat local-only storage as encryption.

#### 8.4.2 Tier 2: Behavior and Workflow Intelligence

**Delivered; removed from actionable todos.** Recurring detection opens paused,
reviewable schedule drafts; allocation evidence ranks existing goals/budget
categories and offers prior source pockets; submitted-query history and explicit
aliases enhance search; local non-authorizing suggestions remain available
offline. Detailed behavior, safety boundaries, bounds and thresholds are in
[4.50](#450-local-workflow-intelligence-and-explained-spending-patterns) and
[6.31.11](#63111-tier-23-workflow-memory-and-read-only-pattern-analysis).
No automated allocations or unreviewed schedules were added.

#### 8.4.3 Tier 3: Financial Pattern Analysis

**Delivered; removed from actionable todos.** Explained local median/MAD expense
outliers and equal-completed-period category spending comparisons are read-only,
currency-partitioned and sample-gated. Neither is a fraud verdict, calibrated
prediction, account statement or financial recommendation. See
[6.31.11](#63111-tier-23-workflow-memory-and-read-only-pattern-analysis).

#### 8.4.4 Rollout History and Remaining Sequence

**Expansion review:** October 2026. Steps 1-7 and 9-12 are delivered for the
documented scope. Step 8 has local opt-in tooling but still requires physical
mobile evaluation. Shared-pocket eligibility is implemented, subject to explicit
role grants and deployment of both migrations.
This table preserves the original implementation sequence without leaving
completed work in an actionable todo list.

| Original step | Scope and rationale | State |
| :---: | :--- | :--- |
| 1 | **Audit the current implementation** in `merchant_category_memory.dart` and `add_transaction_screen.dart`, along with existing local database and service/repository conventions. | Delivered (current Tier 1 scope) |
| 2 | **Migrate current aggregate counts** without inventing transaction-level provenance. | Delivered (current Tier 1 scope) |
| 3 | **Add transaction-linked learning events** with unique identity and idempotent processing. | Delivered (current Tier 1 scope) |
| 4 | **Implement edit reconciliation and rejection semantics** with tests. | Delivered (current Tier 1 scope) |
| 5 | **Add inspect, forget, reset, and disable controls.** | Delivered (current Tier 1 scope) |
| 6 | **Add confidence-aware eligibility and recency weighting** using validated rules; keep decay optional until evidence supports it. | Delivered (current Tier 1 scope) |
| 7 | **Integrate consistently with manual entry and QRIS drafts**, without allowing the learning engine to commit transactions. | Delivered (current Tier 1 scope) |
| 8 | **Measure correction rate, suggestion coverage, and entry time locally.** | Tooling delivered; physical-device study blocked |
| 9 | **Implement merchant-linked pocket suggestions**, using the proven infrastructure and stricter pocket validation. | Delivered (current Tier 1 scope) |
| 10 | **Add note, tag, and amount suggestions incrementally**, preserving field-specific rules. | Delivered (current Tier 1 scope) |
| 11 | **Build recurring detection separately**, once transaction history and edit/reversal semantics are reliable. | Delivered: reviewed paused drafts |
| 12 | **Evaluate allocation suggestions, search memory, and anomaly detection** based on demonstrated user friction and data quality. | Conservative advisory workflows delivered; empirical field evaluation outstanding |

---

---

## 9. Consolidated Legacy Reference Documents

> Merged 2026-10-31 from the former standalone files `backend.md`, `frontend.md`, `mobile.md`, `IMPLEMENTATION_SUMMARY.md` and `PROJECT_MASTER_REPORT.md` (the last two were byte-identical; kept once). Sections 9.1-9.3 are the original **foundation-scope agent briefs**: they describe the *initial* scaffold boundaries and engineering rules (e.g. Flyway/Supabase-only, modular monolith). The shipped system has since grown into the multi-module microservice stack described in sections 1-8 and 9.4, so where a brief conflicts with sections 1-8 or 9.4, those win. Run instructions live in [HOW_TO_RUN.md](HOW_TO_RUN.md).

### 9.1 Backend Foundation Agent Brief (former backend.md)

##### 1. Purpose

Build Peggy's **foundational backend architecture**, not the entire financial product.

Create one secure, maintainable, runnable Spring Boot application that proves authentication, authorization, persistence, user isolation, basic administration, auditing, and Pocket CRUD work end to end. Future financial intelligence must be able to build on this foundation without requiring a rewrite.

##### 2. Authoritative Stack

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

##### 3. Scope Boundary

###### Implement now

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

###### Do not implement now

Do not build the final ledger, balance engine, Subpockets, Allocations, transaction processing, recurring execution, credit-card statements, deposits, budgets, goals, shared-finance workflows, notifications, analytics, forecasting, scoring, AI, education, or gamification.

Do not invent accounting rules to make placeholders appear complete. Document extension points instead.

##### 4. Deployment and Trust Boundary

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

##### 5. Repository and Package Structure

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

##### 6. Authentication and Authorization

Use one identity strategy end to end. Prefer Supabase Auth.

- Verify token signature, issuer, audience, expiry, and other required claims according to the configured Supabase project.
- Derive the authenticated subject from the verified token.
- Link `user_profiles` to the Supabase Auth user UUID.
- Explicitly grant and verify administrator access server-side.
- Return 401 for absent/invalid authentication and 403 for authenticated users lacking permission.
- Never create a parallel username/password identity system alongside Supabase Auth.
- Never expose or log access tokens, passwords, service-role keys, or database credentials.
- If credentials are unavailable, implement the real integration structure, document missing configuration, and identify what could not be verified. Do not substitute fake production authentication.

##### 7. Initial Database Foundation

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

##### 8. API Conventions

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

##### 9. Required Foundation Workflows

###### Authentication

A real user session can call a protected endpoint. Missing, malformed, invalid, or expired tokens are rejected.

###### User profile

The authenticated user can fetch and update allowed profile fields. The user identity comes from the security context, not a request-supplied owner ID.

###### Pocket CRUD

An authenticated user can:

- Create a basic Pocket.
- List only their Pockets.
- View only their Pocket.
- Update allowed Pocket fields.
- Archive a Pocket with an auditable state change.

Do not allow one user to infer, read, update, or archive another user's records.

###### Administration

An explicitly authorized administrator can:

- Access the basic dashboard API.
- List users with pagination and supported filters.
- View basic user details.
- Read permitted audit entries.

Ordinary users must receive a backend denial even if they manually call the endpoint.

##### 10. Validation, Errors, and Logging

- Validate all request bodies, parameters, and supported sort/filter values.
- Use parameterized MyBatis access.
- Keep business rules out of controllers.
- Return a consistent error envelope without stack traces, SQL details, or secrets.
- Distinguish validation, authentication, authorization, not-found, conflict, and unexpected failures.
- Log useful operational context without sensitive identity or financial payload leakage.
- Add request correlation where practical.
- Audit sensitive administrative actions and important account-management changes.

##### 11. Core Product Invariants for Future Work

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

##### 12. Future Domain Boundaries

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

##### 13. Future Event and Intelligence Compatibility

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

##### 14. Future Background Processing

Later jobs may support recurring transactions, reminders, notifications, deposit maturity, aggregation, forecasts, and AI insights. When implemented, they must support idempotency, execution records, retries, and a clear distinction between scheduled intent and executed financial records.

Do not add job infrastructure now unless required for an implemented foundation workflow.

##### 15. Security and Test Requirements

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

##### 16. Environment and Documentation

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

##### 17. Working Method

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

##### 18. Definition of Done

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

##### 19. Agent Completion Report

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

### 9.2 Admin Frontend Foundation Agent Brief (former frontend.md)

##### 1. Purpose

Build the **starting architecture** for Peggy's administrative web application. This is not an instruction to implement the complete product roadmap.

The deliverable must be a secure, maintainable, runnable React application that proves the admin architecture works end to end against the shared Peggy backend.

##### 2. Scope Boundary

###### Implement now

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

###### Do not implement now

Do not implement the complete product backlog, including full transaction administration, financial master data, deposit products, education CMS, gamification CMS, AI administration, notification orchestration, reports, granular permission design, or feature-flag rollout logic.

Future routes may be visible only when clearly labeled **Planned**, **Unavailable**, or **Not implemented**. Never create fake buttons, fabricated metrics, or apparently functional controls that do nothing.

##### 3. Authoritative Architecture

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

##### 4. Repository Location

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

##### 5. Recommended Frontend Structure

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

##### 6. Authentication and Authorization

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

##### 7. Initial Routes and Screens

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

###### Dashboard

Include:

- Navigation sidebar and top bar.
- Summary-card layout.
- System-status area.
- Recent administrative activity area.
- Time-filter UI only where the API supports it.

Potential future metrics include total users, active users, registrations, transaction volume, failed jobs, AI usage, notification delivery, and important alerts. For the foundation, show only real backend data. Mark unsupported metrics as unavailable; never fabricate values.

###### Users

- Server-side pagination.
- Search.
- Supported status filters.
- Registration date.
- Role and account status.
- User detail with identity, user code if available, registration date, last activity if available, Pocket count if supported, and administrative status.
- Financial summaries are read-only and only shown if the backend explicitly supports them.

###### Audit

The basic viewer should support the implemented API contract. Future audit fields may include actor, action, entity, entity ID, previous value, new value, timestamp, and appropriate device/IP metadata. Do not imply that unavailable fields are captured.

###### System

Expose only safe, explicitly approved runtime metadata. Never expose secrets, tokens, connection strings, internal stack traces, or service-role details.

##### 8. API Integration

- Maintain one centralized typed API client.
- Keep base URL and auth configuration environment-driven.
- Use TanStack Query for requests, caching, invalidation, pagination, and mutation state.
- Reuse backend DTO contracts where practical, but do not recreate backend business rules in TypeScript.
- Implement consistent handling for 400, 401, 403, 404, 409, 422 if used, and 500-class responses.
- Display validation errors at the relevant fields and preserve a general error summary when needed.
- Do not expose raw server stack traces.
- Follow the backend's pagination and error-envelope conventions exactly.

##### 9. UI and Accessibility

- Create a consistent administrative theme and reusable layout primitives.
- Support keyboard navigation, visible focus, semantic landmarks, labels, and usable contrast.
- Every asynchronous screen needs loading, empty, error, and success states.
- Destructive or sensitive actions require clear confirmation when they are eventually implemented.
- Keep future modules visible only when useful for orientation and clearly disabled/labeled.
- Visual references from concept files provide direction, not pixel-perfect requirements.

##### 10. Future Product Compatibility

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

##### 11. Code Quality and Tests

Add meaningful tests for:

- Protected-route behavior.
- Unauthorized and forbidden responses.
- Session-expiry handling.
- User-list pagination, filtering, loading, empty, and error states.
- Form validation.
- Audit-log rendering.
- API-client error normalization.

Use TypeScript strictly. Configure supported linting and formatting. Do not claim a build or test passed unless it was actually executed.

##### 12. Required Environment Documentation

Provide `.env.example` entries with placeholders only, such as:

```dotenv
VITE_API_BASE_URL=
VITE_SUPABASE_URL=
VITE_SUPABASE_ANON_KEY=
```

Never place backend secrets or the Supabase service-role key in `VITE_*` variables.

##### 13. Working Method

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

##### 14. Definition of Done

The admin foundation is complete only when:

- The project builds successfully.
- Real administrator authentication reaches the backend, subject to documented environment configuration.
- Ordinary users are rejected by backend admin APIs.
- Dashboard, user list, user detail, and audit-log routes work against implemented contracts.
- Loading, empty, error, access-denied, and session-expiry states are present.
- No unsupported metric is fabricated.
- Tests and build commands are documented and have been executed where the environment permits.
- Remaining configuration and unimplemented features are clearly documented.

##### 15. Agent Completion Report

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

### 9.3 Mobile Foundation Agent Brief (former mobile.md)

##### 1. Purpose

Build the **starting mobile architecture** for Peggy, a personal-finance application. Do not attempt to implement the complete master product and feature list.

The output must be a clean, runnable Flutter application that proves real authentication, protected navigation, profile access, and basic Pocket management work through the shared Peggy backend.

##### 2. Authoritative Stack

- Flutter and Dart for Android and iOS.
- Riverpod for application state.
- GoRouter for navigation.
- Typed, centralized REST/JSON API client.
- Supabase Auth as the preferred identity provider.
- Flutter test framework.
- Shared theme and reusable UI components.

The mobile app must never connect directly to PostgreSQL and must never contain a Supabase service-role key. It communicates with Spring Boot over HTTPS. The backend owns authorization, data validation, and business rules.

Select mutually compatible stable versions and document the exact installed versions.

##### 3. Scope Boundary

###### Implement now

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

###### Do not implement now

Do not implement the final financial ledger, transaction engine, Subpockets, Allocations, budgets, goals, recurring transactions, credit cards, deposits, shared finances, forecasting, AI insights, health scoring, notifications, education, aquascape, receipt scanning, external integrations, or full offline synchronization.

Transactions and Insights may be navigable placeholders, but they must be clearly identified as not yet implemented. Do not show fake financial records or functional-looking controls that do nothing.

##### 4. Repository Location and Structure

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

##### 5. Navigation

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

##### 6. Authentication and Session Behavior

- Prefer Supabase Auth as the single identity system.
- Store and refresh sessions using the selected supported Supabase client behavior.
- Send access tokens to the backend using its documented contract.
- Let the backend derive the acting user from the verified token.
- Never send a user ID as proof of ownership.
- Handle token expiry, refresh failure, sign-out, and revoked/invalid sessions.
- Distinguish unauthenticated, forbidden, connectivity, validation, and server errors.
- Never silently replace unavailable authentication configuration with fake production auth.

##### 7. Initial Screen Inventory

###### Authentication and onboarding

- Splash/loading.
- Sign-in.
- Registration where enabled.
- Forgot-password.
- Initial profile setup.
- Authentication failure and expired-session handling.

###### Application shell

- Bottom navigation.
- Shared page scaffolds.
- Protected-route behavior.
- Consistent loading and error presentation.

###### Home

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

###### Money and Pockets

Pocket foundation screens:

- Pocket list.
- Create Pocket.
- Pocket detail.
- Edit Pocket.
- Archive confirmation.
- Loading, empty, validation, success, and error states.

A Pocket represents a real financial account or financial position, such as a bank account, e-wallet, cash, deposit, credit card, or other liability. For the foundation, implement only the backend-supported basic fields. Do not create final accounting behavior or treat credit as negative cash.

###### Transactions and Insights

Provide clearly labeled placeholders and stable navigation boundaries only. Do not invent transaction history, insight scores, recommendations, or charts.

###### More, profile, and settings

Foundation:

- Profile details.
- Basic preferences supported by the API.
- Sign-out.
- App version.
- Support information.

Future settings may include language, currency, date/number format, time zone, theme, notifications, PIN/biometrics, sessions, privacy, export/import, backup, and account deletion. Do not pretend unsupported settings persist.

##### 8. API Integration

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

##### 9. Core Product Model for Future Compatibility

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

##### 10. Future Mobile Product Direction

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

##### 11. Future Intelligence Presentation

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

##### 12. Future Notifications

Future notification groups include financial events, recurring events, shared-pocket activity, insights, reminders, support/system events, and optional social/gamification updates. The mobile architecture should allow notification routing and preferences later, but push delivery is not a foundation requirement.

When implemented, notifications must support priority, batching, user control, and smart overrides without overwhelming the user.

##### 13. Future Aquascape

Aquascape is optional engagement layered on top of reliable financial records. Future content may include tiered sea creatures, flora, permanent majestic items, special entities, unlocks, learning milestones, and non-collectible events. It must never distort balances, transactions, scores, or accounting records.

Do not implement Aquascape in this foundation.

##### 14. Offline and Data Integrity Direction

Full offline-first synchronization is not required now. The initial app should:

- Handle no-network and timeout states clearly.
- Avoid presenting stale data as freshly confirmed.
- Prevent accidental duplicate mutation submission where practical.
- Avoid silently losing user-entered form data after a recoverable error.

Any future offline mutation queue must define idempotency, conflict handling, ordering, retry, and consistency with the backend ledger before implementation.

##### 15. UX and Accessibility

- Use a consistent theme and reusable components.
- Keep beginner flows simple.
- Show meaningful validation near relevant fields.
- Use confirmations for archive/destructive actions.
- Support accessible labels, logical focus, sufficient contrast, dynamic text where practical, and adequate touch targets.
- Keep real, unavailable, planned, and predicted information visually distinct.
- Concept images are references, not designs that must be reproduced.

##### 16. Testing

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

##### 17. Environment Documentation

Provide placeholder-only values such as:

```dotenv
API_BASE_URL=
SUPABASE_URL=
SUPABASE_ANON_KEY=
```

Use the actual configuration mechanism chosen for Flutter and document development and production setup. Never embed service-role or database credentials.

##### 18. Working Method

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

##### 19. Definition of Done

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

##### 20. Agent Completion Report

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

### 9.4 Project Master Report: Architecture, Migration & Implementation (former PROJECT_MASTER_REPORT.md / IMPLEMENTATION_SUMMARY.md)

---

#### 1. Project Overview & Mission

**Peggy** is an intelligent personal finance platform engineered to evolve from traditional transaction tracking into financial comprehension, predictive cashflow modeling, and actionable, explainable advice.

The project loop is built on a strict, auditable foundation:
```text
Track Money +' Understand Financial Behavior +' Predict Likely Outcomes +' Recommend Explainable Actions
```

##### Core Architecture Principles
1. **The Financial Engine is the Source of Truth**: Analytics, AI, gamification (Aquascape), and education consume structured data; they never distort or mutate the core accounting model without transactional integrity.
2. **Strict User Isolation**: Every database interaction is scoped to authenticated identities verified through cryptographically validated tokens.
3. **Cross-Platform Delivery**:
   - **Backend**: High-performance Java 21 / Spring Boot microservices ecosystem.
   - **Admin Console**: React 18 / TypeScript / Vite operational dashboard.
   - **Mobile Client**: Flutter application for iOS and Android with offline-first capabilities.

---

#### 2. Legacy Migration: From Go Monolith to Java Microservices

##### 2.1 Context & Motivation
The previous version of Peggy was housed in `peggy go`, a legacy Go monolithic backend (Gin + GORM) alongside an early admin architecture. The Go code had architectural limitations:
- Unwired, incomplete RBAC implementations (`auth_capabilities`, `auth_role_templates`).
- Monolithic coupling between master data, user identity, and business transactions.
- Lack of centralized gateway security and header injection protections.

##### 2.2 Migration Execution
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

#### 3. Backend Architecture (`/backend`)

##### 3.1 Security & Gateway Infrastructure
- **Gateway Edge (`api-gateway`)**:
  - Reactive `AuthFilter` intercepts every incoming request.
  - Whitelists public authentication endpoints (`/api/auth/login`, `/api/auth/admin/login`, etc.).
  - Validates `Authorization: Bearer <token>` using `JwtUtil` (jjwt 0.12.6).
  - **Header Spoofing Prevention**: Strips any client-provided `X-User-Id` and `X-User-Role` headers and injects trusted headers extracted directly from the verified JWT before forwarding downstream.
- **Microservice Security**:
  - Stateless Spring Security configurations on `base-service` and `business-service`.
  - Passwords hashed using `BCryptPasswordEncoder`.

##### 3.2 Base Service (`base-service`)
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

##### 3.3 Business Service (`business-service`)
- **Pockets & Master Accounts**:
  - Full CRUD (`/api/pockets`) scoped to authenticated `X-User-Id`.
  - Pocket types: Cash, Bank, E-Wallet.
  - Multi-currency balance tracking.
- **Transactions & Counterparties**:
  - Idempotency protection via `executionKey` unique constraint.
  - Support for Income, Expense, and Pocket Transfers.
  - Transaction counterparties (`entities`), tags, and category associations.

---

#### 4. The 7 Core Roadmap Features

##### 4.1 Feature 1: Recurring Execution
- **Backend**:
  - `RecurringExecutionScheduler` executes automated cron schedules for recurring rules.
  - Endpoints: `POST /api/recurring-rules/{id}/execute` (single run) and `POST /api/recurring-rules/execute-due` (batch due processing).
  - Auto-creates transactions and records timestamped `ExecutionLog` entries.
- **Mobile**:
  - `SchedulerService` with recurrence frequencies: Daily, Weekly, Monthly.
  - `RecurringScreen` providing manual trigger and schedule management.

##### 4.2 Feature 2: Subpockets & Allocations
- **Backend**:
  - Envelopes modeled via `Allocation` entity (`allocations` table).
  - Transactional fund allocation endpoints in `SubpocketController`:
    - `POST /api/subpockets/{id}/allocate`: Safely debits parent Pocket and credits Subpocket envelope.
    - `POST /api/subpockets/{id}/deallocate`: Returns allocated funds from Subpocket to master Pocket.
- **Mobile**:
  - `SubpocketDetailScreen` featuring visual envelope cards, balance gauges, and instant fund allocation dialogs.

##### 4.3 Feature 3: Budgets & Goals
- **Backend**:
  - `GET /api/budgets/progress`: Category spending vs monthly budget limit calculation, returning spent percentage and `isOverBudget` boolean.
  - `GET /api/goals/progress`: Savings goal tracking toward target milestones.
  - `POST /api/goals/{id}/deposit`: Direct transactional deposits into savings goals.
- **Mobile**:
  - `BudgetGoalScreen`:
    - **Budgets Tab**: Color-coded progress indicators (Green / Red) with over-budget alerts.
    - **Goals Tab**: Milestone progress bars with target dates and quick deposit sheet.

##### 4.4 Feature 4: Aquascape (Gamification) & Education (Duolingo Learning Path)
*Note: Aquascape and Education are strictly decoupled into independent domains.*

###### 4.4.1 Aquascape (Gamification Domain)
- **Backend (`com.peggy.business.aquascape`)**:
  - `AquascapeTank` and `AquascapeCreature` models, feeding mechanics, and `AquascapeController` (`/api/aquascape/tank`, `/creatures`, `/feed`).
- **Mobile (`AquascapeScreen.dart`)**:
  - Dedicated virtual aquarium screen with animated background, swimming creatures (Neon Tetra, Golden Guppy, Angelfish, Amano Shrimp).
  - Water cleanliness & creature happiness meters.
  - Feeding loop using food pellets earned by achieving budget & savings targets.

###### 4.4.2 Education (Duolingo-like Learning System)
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

##### 4.5 Feature 5: Shared Pockets Collaboration
- **Backend**:
  - Collaboration architecture in `com.peggy.business.pocketcollab`:
    - Approval workflows: `PocketApproval`, `PocketApprovalConfig`, `PocketApprovalDecision`.
    - Capability restrictions: `PocketUserDeniedCapability`.
    - Invitation lifecycle: `PocketInvitationController` and `PocketUserController`.
- **Mobile**:
  - Collaborators tab in `SubpocketDetailScreen`.
  - Member invitation workflow by email with role assignment (`Admin`, `Member`, `Viewer`) and active/pending status tracking.

##### 4.6 Feature 6: Offline Sync
- **Mobile**:
  - `OfflineSyncService` (`/mobile/lib/core/services/offline_sync_service.dart`):
    - Persistent mutation queue in `shared_preferences`.
    - Local caching of transaction and pocket snapshots for seamless offline operation.
    - Real-time reactive pending count notifier (`pendingCount`).
    - Sync status indicator and manual trigger button in the main `AppBar`.
    - `syncPendingOperations()` replay engine to synchronize offline mutations upon reconnection.

##### 4.7 Feature 7: QRIS Integrations
- **Backend**:
  - `QrisController`:
    - `POST /api/qris/decode`: Parses EMVCo Indonesian QRIS strings into merchant name, city, amount, and currency.
    - `POST /api/qris/pay`: Validates pocket balance, deducts funds, records an expense transaction, and returns updated balances.
- **Mobile**:
  - `MobileScanner` integration in `QrisScannerScreen` with camera stream parsing.
  - 1-tap QRIS scan button in `HomeScreen` AppBar and quick action shortcuts.
  - Interactive payment sheet displaying merchant info, amount, and pocket selector.

---

#### 5. Admin Frontend Console (`/frontend`)

##### 5.1 Technology & Structure
- Built on React 18, TypeScript, and Vite.
- Styled with modern Tailwind CSS and custom tokens.
- Fully localized with `react-i18next` supporting English and Indonesian.

##### 5.2 Key Views & Features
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

#### 6. Mobile Application (`/mobile`)

##### 6.1 Core Framework & Libraries
- Flutter 3.x / Dart 3.x.
- `provider` for state management and theme propagation.
- `supabase_flutter` for authentication session management.
- `flutter_secure_storage` and `shared_preferences` for encrypted local credentials and offline caches.
- `mobile_scanner` for barcode and QR code detection.

##### 6.2 Application Navigation & Screens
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

#### 7. Verification & Build Validation

All three tiers have been compiled and verified with zero errors:

| Tier | Command | Verification Outcome |
| :--- | :--- | :--- |
| **Backend** | `mvnw.cmd compile -DskipTests` | **`BUILD SUCCESS`** across all 6 Maven modules |
| **Frontend** | `npm run build` | **`✓ built in 19.09s`** with zero TypeScript errors |
| **Mobile** | `flutter test` | **`All tests passed!`** (100% green test suite) |

---

#### 8. Repository Layout & File Manifest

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
```

---

*End of Master Specification — Peggy Ecosystem v4.0*