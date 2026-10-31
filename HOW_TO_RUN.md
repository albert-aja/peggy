# How to Run the Entire Peggy System

> [!IMPORTANT]
> **Regulatory & Product Disclaimer:**
> Peggy is strictly a **personal money management and financial literacy tool**, **NOT a banking application**, licensed depository institution, or financial custodian.
> - Peggy does not hold, remit, custody, or insure physical fiat funds or deposits.
> - All "pockets", "balances", "allocations", and "transfers" within Peggy are informational accounting representations and budgeting envelopes maintained by the user to track and plan their personal cashflow.
> - Third-party API integrations, QRIS decoders, and data imports serve solely for expense logging, transaction bookkeeping, and economic education simulations.


This guide provides end-to-end instructions for configuring, launching, and testing all components of the Peggy platform:
1. **Prerequisites & Infrastructure** (PostgreSQL, Redis, Java, Node.js, Flutter)
   - Optional: Kafka + SMTP sink for Event Service
2. **Backend Services** (Spring Boot multi-module: Base Service, Business Service, API Gateway)
3. **Admin Panel** (React 18 + Vite Web App on port 3000)
4. **Mobile User App** (Flutter Client for Android, iOS, Windows, and Web)

---

## 1. System Architecture & Port Map

```text
[ Mobile App (Flutter) ]       [ Admin Panel (React Web) ]
   (Port Dynamic / Emul)          (Port 3000 -> Vite)
            |                             |
            +-------------[ HTTP ]--------+
                          |
                          v
               [ API Gateway: 8080 ]
                 (Spring Cloud Gateway)
                   /                 \
                  v                   v
     [ Base Service: 8081 ]   [ Business Service: 8082 ]
       - Identity & RBAC        - Pockets & Envelopes
       - Master Data            - Transactions & QRIS
       - User Management        - Budgets & Goals
       - Audit Logs             - Aquascape & Education
```

| Component | Technology | Default Port | Entry URL |
| :--- | :--- | :--- | :--- |
| **API Gateway** | Spring Cloud Gateway | `8080` | `http://localhost:8080` |
| **Base Service** | Spring Boot 3.3 | `8081` | `http://localhost:8081` |
| **Business Service** | Spring Boot 3.3 | `8082` | `http://localhost:8082` |
| **Admin Panel** | React 18 / Vite | `3000` | `http://localhost:3000` |
| **Mobile Client** | Flutter 3.x | Device / Emul | Local Host / Device |
| **Event Service** *(optional)* | Spring Boot 3.3 | `8083` | `http://localhost:8083` |
| **PostgreSQL** | PostgreSQL 15+ | `5432` | `localhost:5432` |
| **Redis** | Redis 6+ | `6379` | `localhost:6379` |
| **Kafka** *(Event Service only)* | Kafka | `9092` | `localhost:9092` |
| **SMTP sink** *(Event Service only)* | e.g. MailHog | `1025` | `localhost:1025` |

---

## 2. Prerequisites

Ensure the following tools are installed on your machine:
- **Java**: JDK 21 LTS (`java -version`)
- **Maven**: (Included via `mvnw.cmd` in `/backend`)
- **Node.js**: v18.x or v20.x LTS (`node -v`, `npm -v`)
- **Flutter SDK**: 3.24+ (`flutter --version`, `flutter doctor`)
- **PostgreSQL**: 15+ (or Supabase instance)
- **Redis**: running on `localhost:6379` (required by API Gateway, Base Service, Business Service)
- **Kafka + SMTP sink** *(optional)*: only for Event Service (`localhost:9092` / `localhost:1025`)
- **Git**

---

## 3. Database Initialization

1. Start your local PostgreSQL server or connect to your Supabase instance.
2. Create the two application databases (or use a unified database):
   ```sql
   CREATE DATABASE peggy_base;
   CREATE DATABASE peggy_business;
   ```
3. Execute the schema migration script:
   - File location: `c:\D\Project\Peggy\backend\sql\database-schema.sql`
   - Run via psql:
     ```bash
     psql -U postgres -d peggy_base -f backend/sql/database-schema.sql
     psql -U postgres -d peggy_business -f backend/sql/database-schema.sql
     ```
4. Verify database credentials in configuration (repo defaults are `peggy`/`peggy` - create that role or edit the yml):
   - In `backend/base-service/src/main/resources/application.yml`:
     ```yaml
     spring:
       datasource:
         url: jdbc:postgresql://localhost:5432/peggy_base
         username: <YOUR_PG_USER>
         password: <YOUR_PG_PASSWORD>
     ```
   - In `backend/business-service/src/main/resources/application.yml`:
     ```yaml
     spring:
       datasource:
         url: jdbc:postgresql://localhost:5432/peggy_business
         username: <YOUR_PG_USER>
         password: <YOUR_PG_PASSWORD>
     ```

---

## 4. Launching the Backend Services

Open a terminal in `c:\D\Project\Peggy\backend`.

### 4.1 Build All Modules
```powershell
# From c:\D\Project\Peggy\backend
.\mvnw.cmd clean compile -DskipTests
```

### 4.2 Start the Services (In 3 Separate Terminal Windows)

#### Terminal 1: Base Service (Identity, RBAC & Master Data)
```powershell
cd c:\D\Project\Peggy\backend\base-service
..\mvnw.cmd spring-boot:run
```
*Wait until you see:* `Started BaseServiceApplication in ... seconds (JVM running for ...)`

#### Terminal 2: Business Service (Core Accounting, Pockets, QRIS, Education)
```powershell
cd c:\D\Project\Peggy\backend\business-service
..\mvnw.cmd spring-boot:run
```
*Wait until you see:* `Started BusinessServiceApplication in ... seconds (JVM running for ...)`

#### Terminal 3: API Gateway (Edge Routing & Token Validation)
```powershell
cd c:\D\Project\Peggy\backend\api-gateway
..\mvnw.cmd spring-boot:run
```
*Wait until you see:* `Started ApiGatewayApplication in ... seconds (JVM running for ...)`

#### Terminal 4 *(optional)*: Event Service (Kafka consumer, email)
Requires Kafka on `9092` and an SMTP sink on `1025`. Skip if you don't need event/email features.
```powershell
cd c:\D\Project\Peggy\backend\event-service
..\mvnw.cmd spring-boot:run
```
*Wait until you see:* `Started EventServiceApplication`

---

## 5. Launching the Admin Panel (Web App)

The Admin Panel is **exclusively for administrators** to manage Master Data, RBAC, Registered Users, Audit Logs, and Education Learning Paths.

1. Open a new terminal in `c:\D\Project\Peggy\frontend`:
   ```powershell
   cd c:\D\Project\Peggy\frontend
   ```
2. Install npm dependencies (if not already installed):
   ```powershell
   npm install
   ```
3. Start the Vite development server:
   ```powershell
   npm run dev
   ```
4. Open your browser and navigate to:
   ```text
   http://localhost:3000
   ```
   - The Vite dev server proxies all `/api/*` network calls directly to the API Gateway at `http://localhost:8080`.
   - **Key Admin Menus**:
     - `#/masterdata/categories`: Category configuration.
     - `#/masterdata/pocket-types`: Pocket type reference.
     - `#/education`: Duolingo-style Learning Path curriculum builder.
     - `#/users`: Account management & suspension controls.
     - `#/logs`: Audit trail logs.
     - `#/integrations/playground`: API Playground.

---

## 6. Launching the Mobile Client (User App)

The Mobile Client is the **end-user application** where individuals track personal finances, pockets, budgets, QRIS payments, and their interactive Aquascape tank.

1. Open a new terminal in `c:\D\Project\Peggy\mobile`:
   ```powershell
   cd c:\D\Project\Peggy\mobile
   ```

2. Configure `c:\D\Project\Peggy\mobile\.env`:
   Ensure `API_BASE_URL` points to your running backend gateway based on your target device:
   ```properties
   # For Android Emulator:
   API_BASE_URL=http://10.0.2.2:8080/api

   # For iOS Simulator:
   API_BASE_URL=http://localhost:8080/api

   # For Physical Phone over Wi-Fi (replace with your PC's LAN IP):
   API_BASE_URL=http://192.168.1.100:8080/api

   # For Chrome / Windows Desktop:
   API_BASE_URL=http://localhost:8080/api

   SUPABASE_URL=https://<YOUR_SUPABASE_PROJECT>.supabase.co
   SUPABASE_ANON_KEY=<YOUR_SUPABASE_ANON_KEY>
   ```

3. Download Flutter dependencies:
   ```powershell
   flutter pub get
   ```

4. Run the app:
   ```powershell
   # Run on connected Android / iOS device or emulator
   flutter run

   # Or run directly on Chrome for fast testing
   flutter run -d chrome

   # Or run as Windows desktop application
   flutter run -d windows
   ```

---

## 7. Automated Testing & Health Verification

Run these verification commands to ensure zero regressions across all codebases:

```powershell
# 1. Verify Backend Build
cd c:\D\Project\Peggy\backend
.\mvnw.cmd compile -DskipTests
# Expected: BUILD SUCCESS across all 6 modules

# 2. Verify Admin Panel Build
cd c:\D\Project\Peggy\frontend
npm run build
# Expected: built in ~10s with 0 TypeScript errors

# 3. Verify Mobile Test Suite
cd c:\D\Project\Peggy\mobile
flutter test
# Expected: All tests passed!
```

---

## 8. Common Troubleshooting & FAQs

### Q1: Android emulator cannot reach `http://localhost:8080`
- **Solution**: Android emulators run in an isolated network loop. Use `http://10.0.2.2:8080/api` in `mobile/.env`, which aliases to your host machine's `localhost`.

### Q2: 401 Unauthorized from API Gateway
- **Solution**: The API Gateway strictly verifies JWT Bearer tokens for all private routes. Ensure you are logging in via `/api/auth/login` (User) or `/api/auth/admin/login` (Admin) to obtain a valid session token.

### Q3: Services fail on startup with Redis / connection refused
- **Solution**: Start Redis on `localhost:6379` and PostgreSQL first. Start order: Base Service -> Business Service -> API Gateway (Base and Business call each other on 8081/8082).

### Q4: Offline mutations queueing on mobile
- **Solution**: When offline, transactions and budget allocations are automatically stored in the local queue. Tap the **Sync (Cloud)** button with the badge counter in the top AppBar to replay queued items once reconnected.
