/*
We are building a production-ready API Playground backend in Go using Gin and PostgreSQL.

Goal:
Create a system that allows dynamic registration and execution of third-party APIs without hardcoding them.

==================================================
ARCHITECTURE
==================================================
- Backend: Go (Gin) -> ./backend
- Frontend: React Typescript -> ./frontend
- Database: PostgreSQL
- Pattern: Clean Architecture (handler → service → repository)
- Flow:
    Client → Backend → External API → Backend → Client

==================================================
DATABASE SCHEMA
==================================================

CREATE TABLE integration_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    service_id UUID REFERENCES integration_services(id) ON DELETE SET NULL,

    request_method TEXT,
    request_url TEXT,
    request_headers JSONB,
    request_query JSONB,
    request_body JSONB,

    response_status INT,
    response_headers JSONB,
    response_body JSONB,

    error_message TEXT,

    duration_ms INT,

    created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE integration_headers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,
    
    key TEXT NOT NULL,
    value TEXT NOT NULL,
    
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE integration_params (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_id UUID NOT NULL REFERENCES integration_services(id) ON DELETE CASCADE,
    
    key TEXT NOT NULL,              -- e.g. "from"
    label TEXT,                     -- UI label
    type TEXT NOT NULL,             -- string, number, boolean
    required BOOLEAN DEFAULT FALSE,
    
    position TEXT NOT NULL,         -- query, body, header, path
    
    default_value TEXT,
    
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE integration_services (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    integration_id UUID NOT NULL REFERENCES integrations(id) ON DELETE CASCADE,
    
    name TEXT NOT NULL,              -- e.g. "Get Exchange Rate"
    path TEXT NOT NULL,              -- e.g. "/latest"
    method TEXT NOT NULL,            -- GET, POST, etc.
    
    query_template JSONB,            -- how query params are built
    body_template JSONB,             -- for POST/PUT
    header_template JSONB,           -- headers if dynamic
    
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE integrations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    base_url TEXT NOT NULL,
    auth_type TEXT, -- e.g. api_key, oauth2
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

==================================================
FEATURES
==================================================

1. Register API
2. Register API Endpoint
3. Execute API Endpoint dynamically
4. Dynamic parameter injection
5. Authentication handling
6. Logging (request + response)
7. Timeout and retry handling

==================================================
EXECUTION FLOW
==================================================

Function: ExecuteEndpoint(endpoint_id, params)

Steps:

1. Load endpoint config from DB
2. Load API base_url
3. Build full URL:
   base_url + path

4. Replace placeholders in templates:
   "{{city}}" → params["city"]

5. Build:
   - Query params
   - Request body (JSON)
   - Headers

6. Apply authentication:
   - If bearer → add Authorization header
   - If api_key:
        - header → add to headers
        - query → add to query params

7. Create HTTP request
8. Apply timeout (5 seconds)
9. Execute request
10. Read response

11. Save log:
   - request_payload
   - response_payload
   - status_code
   - error_message

12. Return response to client

==================================================
RULES
==================================================

- Do NOT trust user input blindly
- Validate required params from template
- Use context timeout
- Use reusable HTTP client
- Handle JSON safely
- Clean error handling

==================================================
GENERATE CODE
==================================================

Generate:

1. Models (structs for all tables)
2. Repository layer:
   - GetAPIByID
   - GetEndpointByID
   - GetAuthByAPIID
   - InsertLog

3. Service layer:
   - ExecuteEndpoint(endpointID string, params map[string]interface{}) (map[string]interface{}, error)
   - ApplyTemplate(template map[string]interface{}, params map[string]interface{})
   - ApplyAuth(req *http.Request, auth)

4. Handler layer (Gin):
   POST /execute/:endpoint_id

5. Utility:
   - Template parser (replace {{key}})
   - JSON builder
   - HTTP client wrapper

==================================================
EXTRA (IMPORTANT)
==================================================

- Use pgx or database/sql
- Use uuid package
- Use encoding/json
- Use net/http
- Follow clean code structure
- Make code modular and reusable

==================================================
START IMPLEMENTATION
==================================================

Start by generating:
- Models
- Repository interfaces + implementations
- Service: ExecuteEndpoint (core logic)
- Handler: ExecuteEndpoint
- frontend

*/