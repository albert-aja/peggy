# 📱 Peggy Master Document (v1)

## 🧭 1. Project Overview

Peggy is a personal finance intelligence system designed to go beyond traditional expense tracking. It combines transaction management, adaptive learning, predictive analytics, and financial insights into a single unified app.

Core philosophy:

> From tracking money → to understanding money → to predicting financial behavior

---

## 🧠 2. Core System Architecture

Peggy is structured into layered systems:

### 🧱 Layer 1: Financial Intelligence Engine (Brain)

* Smart Insights Engine (pattern detection, trends, anomalies)
* Budget Prediction Engine (forecasting future spending)
* Smart Notification Prioritization System (ranking insights & alerts)

---

### 💳 Layer 2: Transaction Intelligence Layer

* Smart Input System (natural language input parsing)
* OCR Receipt Scanner (image → structured transaction)
* Duplicate Transaction Detection
* Recurring Transaction Detection

  * Includes Subscription Classification (Netflix, Spotify, etc.)

---

### 💰 Layer 3: Financial Management Layer

* Wallet / Pocket System
* Budget Management System
* Multi-Currency Support
* Cashflow & Net Worth Tracking
* Financial Goals System (Wishlist → structured goals)

---

### 📊 Layer 4: Experience & Visualization Layer

* Home Dashboard (financial snapshot)
* Insights Dashboard (deep analysis)
* Analytics Explorer (charts, breakdowns, trends)
* Calendar View (daily financial timeline)
* Home Screen Widget (quick external summary)

---

### 🔐 Layer 5: System & Infrastructure Layer

* Firebase Authentication
* Firebase Storage (receipt images)
* Local Database (SQLite) as primary data store
* Platform Channels (Flutter ↔ Kotlin/Swift bridge)
* Background Execution (limited OS-level tasks)
* Deep Linking (open external banking apps)

---

## 🗄️ Project Resources

### 🗄️ Database Schema

[https://dbdiagram.io/d/Money-Manager-6617db7003593b6b61c2aeec](https://dbdiagram.io/d/Money-Manager-6617db7003593b6b61c2aeec)

### 🎨 UI Design (Figma)

[https://www.figma.com/file/jE2iwf4CLXqD7uWlq3czZm/Money-Manager-App-team-library](https://www.figma.com/file/jE2iwf4CLXqD7uWlq3czZm/Money-Manager-App-team-library)

### 🔥 Firebase Firestore

[https://console.firebase.google.com/u/0/project/peggy-b8c6b/firestore](https://console.firebase.google.com/u/0/project/peggy-b8c6b/firestore)

---

## 🧠 3. Intelligence Systems

### 🧠 Smart Insights Engine

* Spending trends
* Category dominance
* Behavioral patterns
* Spending anomalies

---

### 📊 Budget Prediction Engine

* Monthly spending projection
* Budget overspending warnings
* Savings estimation
* Category burn-rate prediction

---

### 🔔 Smart Notification System

* Prioritizes financial events
* Prevents notification spam
* Selects top insights for display
* Manages alert timing and frequency

---

### 🧠 Financial Health Score

* Score (0–100)
* Label (Good / Moderate / Risk)
* Breakdown explanation

---

## 💳 4. Transaction Intelligence

* Natural language transaction parsing
* OCR receipt scanning
* Duplicate detection
* Recurring detection

---

## 💰 5. Financial Management Features

* Wallet segmentation
* Budgeting
* Multi-currency
* Cashflow tracking
* Net worth
* Goals

---

## 🌍 6. Market & External Intelligence

* Economic news
* Inflation & interest rates
* Crypto updates
* Forex insights

---

## 📊 7. Reporting System

* Monthly reports (PDF)
* Export via email
* Historical storage

---

## 📱 8. Navigation Structure (UI)

* Home
* Transactions
* Insights
* Analytics
* More

---

## 🗄️ 9. Data Storage Strategy

* Local-first (SQLite)
* Firebase for auth + storage

---

## 🔗 10. Platform Integration

* Deep linking
* Notifications
* Widgets

---

## ⚙️ 11. Tech Stack

* Flutter
* Firebase
* SQLite

---

## 🌐 12. External APIs

* Crypto APIs
* Exchange rate APIs
* Financial news APIs

---

## 🤖 13. AI / Intelligence Strategy (Hybrid Intelligence System)

### 🎯 Core Philosophy

Peggy is not just an expense tracker.

It is a **financial intelligence system** that evolves from:

> Tracking → Understanding → Predicting → Advising

---

### 🏗️ AI Strategy (Big Picture)

#### ❌ Avoid

* Building one large monolithic AI model
* Training models from scratch

#### ✅ Approach

Build a **Hybrid AI System** combining:

* Rule-based logic (core)
* Machine Learning models (behavior)
* LLM (optional, explanation only)

---

### 🧩 AI Architecture (Layered System)

#### 🥇 Layer 1 — Rule Engine (Deterministic Core)

Handles:

* Budget checks
* Spending thresholds
* Recurring transactions
* Basic insights

**Tech:** Go backend
**Why:** Fast, reliable, explainable

---

#### 🥈 Layer 2 — Machine Learning (Behavioral Intelligence)

Used for:

**Forecasting**

* Predict future balance/spending
* Model: Prophet

**Anomaly Detection**

* Detect unusual spending
* Models: Isolation Forest, One-Class SVM

**User Profiling**

* Cluster user behavior
* Models: K-Means, DBSCAN

**Categorization (optional)**

* Auto-label transactions
* Model: Naive Bayes

**Tech Stack:**

* Python + FastAPI
* scikit-learn / pandas

---

#### 🥉 Layer 3 — Insight Engine (Core Differentiator)

Transforms:

* Raw transaction data
* Rule outputs
* ML outputs

Into:

* Structured **Insight Signals**

Then:

* Rank
* Score
* Prioritize

---

#### 🏆 Layer 4 — LLM (Optional Layer)

Used only for:

* Natural language explanation
* Chatbot interface

Not used for:

* Predictions
* Financial calculations
* Decision making

---

### 🧠 Applied AI Approach

#### ✅ What Peggy DOES

* Uses existing models
* Feeds proprietary user data
* Wraps models with deterministic logic

👉 This is **Applied AI Engineering**

#### ❌ What Peggy DOES NOT DO

* Train deep learning models from scratch

---

### 🏗️ System Architecture

Flutter App
↓
Go Backend (core brain)
↓
Python AI Service (ML only)
↓
Go Backend (insight processing)
↓
Flutter App

---

### 🧩 Responsibilities

#### 🔷 Go Backend

* Rule engine
* Business logic
* Insight aggregation
* API layer

#### 🔷 Python AI Service

* Forecasting
* Anomaly detection
* Pattern recognition

---

### ⚠️ Rule Engine Placement

#### ❌ Avoid

* Running rule engine in Flutter

#### ✅ Recommended

* Centralize in Go backend

---

### 🤖 Chatbot Strategy

#### ❌ Wrong Approach

User → LLM → Answer

#### ✅ Correct Approach

User → Peggy System → LLM → Answer

---

### 🧠 Chatbot Types

#### ❌ Basic Chatbot

* Generic Q&A

#### ✅ Financial Copilot (Target)

* Uses user data
* Explains insights
* Answers "why" questions

---

### 🧩 Chatbot Architecture

1. Context Builder (Go)

* Transactions
* Insights
* Predictions

2. Insight Engine

3. Response Layer

* Option A: Template-based (no LLM)
* Option B: LLM-enhanced responses

---

### 🧭 Development Roadmap

#### Phase 1

* Rule engine (Go)
* Insight system

#### Phase 2

* Add ML (forecasting, anomaly detection)

#### Phase 3

* Chatbot without LLM

#### Phase 4

* Add LLM layer

---

### 🔥 Key Insight

Peggy’s value is NOT:

* AI model
* Chatbot

Peggy’s value IS:

> Turning financial data into meaningful, personalized insights

---

## 🧠 14. Core Design Principles

* Offline-first
* Transparent logic
* User-controlled intelligence

---

## ⚙️ 15. Master Data Management

* Merchant database
* Category system
* Rule overrides

---

## 💰 16. Advanced Financial Features

* Deposit system
* Interest calculation

---

## 🧠 17. Financial Health System

* Savings rate
* Expense ratio
* Stability
* Risk

---

## 🚀 18. Advanced Intelligence Features

* Optimization suggestions
* Goal alignment
* Drift detection

---

## 🧍 19. Behavioral Analysis System

* Spending persona
* Timing patterns
* Platform dependency

---

## 📊 20. Insight & Analysis Features

* Monthly changes
* Top issues
* Financial timeline
* Predictive warnings

---

## 🌐 21. Localization & Multi-Language Support

### 🗣️ Supported Languages

* Bahasa Indonesia
* English

### ⚙️ Implementation

* Flutter i18n
* Dynamic switching
* Locale detection

---
