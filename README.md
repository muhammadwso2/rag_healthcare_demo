# Healthcare RAG Demo with Role-Based Access Control

A secure AI-powered chatbot built with Ballerina that provides intelligent responses from healthcare documents with JWT-based role-based access control (RBAC), integrated with **WSO2 Identity Server 7.2** and **WSO2 API Manager 4.6**.

## Features

- **RAG (Retrieval-Augmented Generation)**: Answers questions using relevant context from your document knowledge base
- **Role-Based Access Control**: JWT scope-based document filtering ensures users only access authorized information
- **WSO2 IS 7.2 Integration**: OAuth2/OIDC Authorization Server with application-level roles and fine-grained API scopes
- **WSO2 APIM 4.6 Integration**: API Gateway validates tokens, enforces policies, and forwards the backend JWT
- **PKCE Login Flow**: Browser-based SPA uses Authorization Code + PKCE — no client secret exposed
- **Dual Endpoints**: Unsecured public endpoint and secured JWT-protected endpoint
- **Vector Search**: Semantic search using embeddings for accurate context retrieval
- **Comprehensive Logging**: Detailed audit logs for security and debugging
- **Multi-Format Support**: Supports `.txt`, `.md`, and `.pdf` documents

## Architecture

```
┌──────────────────┐
│  Browser SPA     │
│ (healthcare-     │
│  demo.html)      │
└────────┬─────────┘
         │ 1. PKCE Login
         ▼
┌──────────────────────────────┐
│  WSO2 Identity Server 7.2    │
│  :9445                       │
│  ┌────────────────────────┐  │
│  │ OAuth2 / OIDC          │  │
│  │ Scope-Based JWT        │  │
│  │ Application Roles      │  │
│  └────────────────────────┘  │
└────────┬─────────────────────┘
         │ 2. JWT Access Token (scoped)
         ▼
┌──────────────────────────────┐
│  WSO2 API Manager 4.6        │
│  Gateway :8280               │
│  ┌────────────────────────┐  │
│  │ Token Validation       │  │
│  │ Subscription Check     │  │
│  │ Backend JWT Generation │  │
│  └────────────────────────┘  │
└────────┬─────────────────────┘
         │ 3. X-JWT-Assertion header
         ▼
┌──────────────────────────────┐
│  Ballerina Service :8090     │
│  ┌────────────────────────┐  │
│  │ JWT Validation         │  │
│  │ Scope Extraction       │  │
│  └──────────┬─────────────┘  │
│             ▼                │
│  ┌────────────────────────┐  │
│  │ Vector Knowledge       │  │
│  │ Base (RAG)             │  │
│  └──────────┬─────────────┘  │
│             ▼                │
│  ┌────────────────────────┐  │
│  │ Document Filtering     │  │
│  │ (RBAC)                 │  │
│  └──────────┬─────────────┘  │
│             ▼                │
│  ┌────────────────────────┐  │
│  │ AI Model Provider      │  │
│  │ (WSO2)                 │  │
│  └────────────────────────┘  │
└──────────────────────────────┘
```

## Prerequisites

- [Ballerina](https://ballerina.io/downloads/) 2201.10.0 or later
- WSO2 Identity Server 7.2 running on `https://localhost:9445`
- WSO2 API Manager 4.6 running on `https://localhost:9443` (gateway on `:8280`)
- WSO2 AI service credentials (`serviceUrl` and `accessToken`)
- Documents to ingest in `docs/` directory

## Setup

### 1. Clone the Repository

```bash
git clone <repository-url>
cd rag_healthcare_demo
```

---

## WSO2 Identity Server 7.2 Setup

All IS configuration is done in the IS Console at `https://localhost:9445/console`.

### 2. Create the API Resource

Navigate to **Resources → API Resources → + Add API Resource** and fill in:

| Field | Value |
|-------|-------|
| Display Name | `HealthCare-RAG-API` |
| Identifier | `http://localhost:8090/HealthCareAgentSecure` |
| Authorization | Role Based Access Control (RBAC) |

Under the **Scopes** tab of this resource, add the following scopes:

| Scope | Document Category |
|-------|------------------|
| `clinical:read` | Clinical documents |
| `finance:read` | Finance documents |
| `manufacturing:read` | Manufacturing documents |
| `regulatory:read` | Regulatory documents |
| `research:read` | Research documents |

### 3. Create Application Roles

Navigate to **User Management → Roles → + New Role**. Set **Role Audience** to `Application` and create the following roles, assigning the listed scopes as permissions for each:

| Role | Scopes Granted |
|------|---------------|
| `compliance-officer` | `clinical:read`, `finance:read`, `manufacturing:read`, `regulatory:read`, `research:read` |
| `clinical-coordinator` | `clinical:read`, `regulatory:read`, `research:read` |
| `finance-analyst` | `finance:read` |
| `research-scientist` | `research:read`, `clinical:read`, `manufacturing:read` |
| `manufacturing-engineer` | `manufacturing:read`, `regulatory:read` |

### 4. Create Test Users

Navigate to **User Management → Users → + Add User** and create the following users, assigning each their role:

| Username | Role | Access |
|----------|------|--------|
| `charlie` | `compliance-officer` | All 5 scopes |
| `alice` | `clinical-coordinator` | `clinical:read`, `regulatory:read`, `research:read` |
| `bob` | `finance-analyst` | `finance:read` only |
| `eve` | `research-scientist` | `research:read`, `clinical:read`, `manufacturing:read` |
| `dave` | `manufacturing-engineer` | `manufacturing:read`, `regulatory:read` |

---

## WSO2 API Manager 4.6 Setup

### 5. Configure the Key Manager

In the **APIM Admin Portal** (`https://localhost:9443/admin`) navigate to **Key Managers** and verify the `WSO2-IS` key manager points to your IS instance:

| Endpoint | Value |
|----------|-------|
| Well-known URL | `https://localhost:9445/oauth2/token/.well-known/openid-configuration` |
| Token Endpoint | `https://localhost:9445/oauth2/token` |
| Introspect Endpoint | `https://localhost:9445/oauth2/introspect` |
| Authorize Endpoint | `https://localhost:9445/oauth2/authorize` |
| JWKS URI | `https://localhost:9445/oauth2/jwks` |
| Token Validation | Self-validate JWT |

### 6. Create and Publish the API

In the **Publisher Portal** (`https://localhost:9443/publisher`):

1. Create a new REST API with the following details:

   | Field | Value |
   |-------|-------|
   | Name | `HealthCare-AI-Chat-API` |
   | Version | `1.0.0` |
   | Context | `/healthcareagentaichatapi` |
   | Backend Endpoint | `http://localhost:8090` |

2. Add a resource: `POST /HealthCareAgentSecure/chat`
3. Under **API Scopes**, add all five scopes from the IS API resource
4. Under **Runtime → Backend JWT**, enable **Send Backend JWT** — this generates the `X-JWT-Assertion` header forwarded to Ballerina
5. Deploy to the **Default Gateway** and **Publish**

### 7. Create a Developer Portal Application and Subscribe

In the **Developer Portal** (`https://localhost:9443/devportal`):

1. Create a new application: `HealthCare-Demo-Client`
2. Subscribe to `HealthCare-AI-Chat-API` v1.0.0
3. Navigate to **Production Keys → WSO2 IS tab**
4. Click **Generate Keys** — this automatically creates a corresponding application in IS using the consumer key as the identifier
5. Configure the key settings:

   | Setting | Value |
   |---------|-------|
   | Callback URL | `http://localhost:3000/healthcare-demo.html` |
   | Grant Types | `Code`, `Password`, `Client Credentials` |
   | PKCE | Enabled |
   | Application Token Lifetime | `3600` |
   | User Token Lifetime | `3600` |
   | Public Client | Enabled |

6. Note the **Consumer Key** (e.g., `v4ORSPZ_Qr_Q3cK8c3eWHWqAH_ka`) — this is the `client_id` used by the SPA

> **Note:** The IS application is created automatically from APIM when keys are generated. There is no need to manually create a Service Provider in IS — the consumer key from the Dev Portal becomes the IS application's identifier.

### 8. Configure the IS Application

After key generation, open the application in IS Console (**Applications → HealthCare RAG Demo APIM**) and configure:

**API Authorization tab:**
- Click **+ Authorize API resource**
- Select `HealthCare-RAG-API`
- Enable all five scopes: `manufacturing:read`, `finance:read`, `research:read`, `clinical:read`, `regulatory:read`
- Click **Update**

**Roles tab:**
- Role Audience: `Application`
- Assign roles: `compliance-officer`, `clinical-coordinator`, `finance-analyst`, `research-scientist`, `manufacturing-engineer`
- Click **Update**

---

## Ballerina Backend Setup

### 9. Configure WSO2 AI Credentials

Create a `Config.toml` file in the project root:

```toml
ballerina_np_serviceUrl = "https://your-wso2-ai-service-url"
ballerina_np_accessToken = "your-access-token"
```

> **Note:** Never commit `Config.toml` to source control. It is listed in `.gitignore`.

### 10. Prepare Documents

Create a `docs/` directory and add your documents:

```bash
mkdir docs
```

Add documents with naming convention matching access control categories:
- `Clinical_*.txt` - Clinical documents
- `Finance_*.md` - Finance documents
- `Manufacturing_*.pdf` - Manufacturing documents
- `Regulatory_*.txt` - Regulatory documents
- `Research_*.md` - Research documents

### 11. Ingest Documents

Run the automation script to load documents into the knowledge base:

```bash
bal run automation.bal
```

### 12. Start the Service

```bash
bal run
```

The service will start on `http://localhost:8090`

---

## Demo SPA Setup (healthcare-demo.html)

The SPA implements an OIDC Authorization Code + PKCE login flow and chat interface wired to the APIM gateway.

### 13. Serve the File

Serve the file from a local HTTP server so the callback URL resolves correctly:

```bash
# Python 3
python -m http.server 3000

# Node
npx serve . -l 3000
```

Then open `http://localhost:3000/healthcare-demo.html` in your browser.

### 14. Configure the SPA

Two fields at the top of the UI can be updated at runtime:

| Config Field | Default Value |
|-------------|---------------|
| WSO2 IS Base URL | `https://localhost:9445` |
| APIM Gateway Chat URL | `http://localhost:8280/healthcareagentaichatapi/1.0.0/HealthCareAgentSecure/chat` |

If you regenerate OAuth2 keys in the APIM Dev Portal, update the `CLIENT_ID` constant inside the HTML file:

```javascript
const CLIENT_ID    = 'v4ORSPZ_Qr_Q3cK8c3eWHWqAH_ka'; // Consumer Key from APIM Dev Portal
const REDIRECT_URI = 'http://localhost:3000/healthcare-demo.html';
const SCOPES       = 'openid profile clinical:read finance:read manufacturing:read regulatory:read research:read';
```

---

## API Endpoints

### 1. Unsecured Chat Endpoint

**Endpoint:** `POST /HealthCareAgent/chat`

**Description:** Public endpoint with no authentication. Returns answers from all documents. For development use only.

**Request:**
```bash
curl -X POST http://localhost:8090/HealthCareAgent/chat \
  -H "Content-Type: application/json" \
  -d '{"message": "What are the clinical guidelines?"}'
```

**Response:**
```json
{
  "message": "Based on the clinical guidelines..."
}
```

### 2. Secured Chat Endpoint (via APIM Gateway)

**Endpoint:** `POST http://localhost:8280/healthcareagentaichatapi/1.0.0/HealthCareAgentSecure/chat`

**Description:** JWT-protected endpoint via APIM. The gateway validates the token against IS, then forwards the request to Ballerina with the `X-JWT-Assertion` header carrying the backend JWT.

**Request:**
```bash
curl -X POST http://localhost:8280/healthcareagentaichatapi/1.0.0/HealthCareAgentSecure/chat \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <your-access-token>" \
  -d '{"message": "What are the clinical guidelines?"}'
```

**Response (with access):**
```json
{
  "message": "Based on the clinical guidelines you have access to..."
}
```

**Response (no access):**
```json
{
  "message": "You do not have access to information related to this query"
}
```

### 3. Secured Chat Endpoint (direct to Ballerina)

**Endpoint:** `POST /HealthCareAgentSecure/chat`

**Description:** Calls Ballerina directly, bypassing APIM. Useful for backend-level testing. Pass the JWT in the `X-JWT-Assertion` header.

**Request:**
```bash
curl -X POST http://localhost:8090/HealthCareAgentSecure/chat \
  -H "Content-Type: application/json" \
  -H "X-JWT-Assertion: <your-jwt-token>" \
  -d '{"message": "What are the clinical guidelines?"}'
```

---

## Access Control

### Scope Mapping

The service maps OAuth2 scopes to document categories:

| OAuth2 Scope | Document Access |
|--------------|----------------|
| `clinical:read` | Clinical documents |
| `finance:read` | Finance documents |
| `manufacturing:read` | Manufacturing documents |
| `regulatory:read` | Regulatory documents |
| `research:read` | Research documents |

### Role to Scope Mapping

Roles are defined at the application level in IS and control which scopes are included in the JWT:

| Role | Scopes in JWT |
|------|--------------|
| `compliance-officer` | All 5 scopes |
| `clinical-coordinator` | `clinical:read`, `regulatory:read`, `research:read` |
| `finance-analyst` | `finance:read` |
| `research-scientist` | `research:read`, `clinical:read`, `manufacturing:read` |
| `manufacturing-engineer` | `manufacturing:read`, `regulatory:read` |

### JWT Token Format

APIM forwards the backend JWT in the `X-JWT-Assertion` header. Ballerina decodes this to extract scopes:

```json
{
  "sub": "user-id",
  "scope": "clinical:read finance:read",
  "iat": 1234567890,
  "exp": 1234571490
}
```

### Obtaining a Token for Testing

```bash
# Password grant (testing only — disable in production)
curl -k -X POST https://localhost:9445/oauth2/token \
  -u "<client_id>:<client_secret>" \
  -d "grant_type=password&username=alice&password=<password>&scope=clinical:read research:read regulatory:read"
```

---

## Project Structure

```
rag_healthcare_demo/
├── agents.bal           # AI agent configuration
├── automation.bal       # Document ingestion script
├── config.bal           # Configuration definitions
├── connections.bal      # AI service connections
├── functions.bal        # Helper functions (JWT, filtering, loading)
├── main.bal             # HTTP service endpoints
├── types.bal            # Type definitions
├── interceptors.bal     # Reserved for future use
├── healthcare-demo.html # Browser SPA (PKCE login + chat UI)
├── Config.toml          # Configuration values (not in git)
├── docs/                # Document directory (not in git)
└── README.md            # This file
```

## Key Functions

### JWT Processing
- `extractScopesFromJwt()` - Decodes JWT and extracts OAuth2 scopes
- `mapScopesToDocuments()` - Maps scopes to allowed document categories

### Document Management
- `loadDocumentsFromDirectory()` - Loads documents from `docs/` directory
- `filterContextByDocuments()` - Filters retrieved chunks based on user permissions

### RAG Operations
- `queryKnowledgeBase()` - Retrieves context and generates AI response

## Security Features

1. **PKCE Login** - Browser SPA uses Authorization Code + PKCE; no client secret is exposed in the frontend
2. **JWT Authentication** - APIM validates the token against IS before forwarding to Ballerina
3. **Scope-Based Authorization** - OAuth2 scopes in the JWT control which document categories are accessible
4. **Document-Level Filtering** - Context chunks are filtered before being passed to the LLM
5. **Zero-Trust Model** - Deny by default; explicit scope required for each document category
6. **Audit Logging** - Comprehensive logging of all operations

## Development

### Adding New Document Categories

1. Add documents to `docs/` with appropriate naming (e.g., `Legal_contract.txt`)
2. Add a new scope to the `HealthCare-RAG-API` resource in IS (`legal:read`)
3. Assign the scope to the relevant roles in IS
4. Update `mapScopesToDocuments()` in `functions.bal`:

```ballerina
map<string> scopeToDocMap = {
    "clinical:read":      "Clinical",
    "finance:read":       "Finance",
    "your_new_scope:read": "YourCategory"
};
```

5. Re-run document ingestion:

```bash
bal run automation.bal
```

### Customizing Access Control

Modify the `filterContextByDocuments()` function in `functions.bal` to implement custom filtering logic.

## Troubleshooting

### "No supported documents found"
- Ensure documents are in `docs/` directory
- Check file extensions (`.txt`, `.md`, `.pdf` only)
- Verify naming prefix matches the scope mapping (`Clinical_`, `Finance_`, etc.)

### "You do not have access to information related to this query"
- Verify the user's role has the required scope assigned in IS
- Confirm the scope is authorized in the IS application's **API Authorization** tab
- Confirm the scope is listed in the APIM API definition
- Review logs for scope extraction details

### JWT Decoding Errors
- Ensure JWT is properly formatted (3 parts separated by dots)
- Verify base64url encoding is correct
- Check JWT hasn't expired (default lifetime is 3600 seconds)

### PKCE / Callback URL Mismatch
- Confirm the callback URL in the APIM Dev Portal application exactly matches the `REDIRECT_URI` in `healthcare-demo.html`
- Ensure the file is served from `http://localhost:3000` (not opened as a `file://` path)

### IS Application Not Found
- The IS application is created automatically when keys are generated in the APIM Dev Portal
- If the `CLIENT_ID` in the SPA does not match any IS application, regenerate keys in the Dev Portal and update the constant in `healthcare-demo.html`

### APIM Returns 403
- Check that the application is subscribed to the API in the Dev Portal
- Verify the requested scopes are authorized under **API Authorization** in the IS application

### CORS Errors in Browser
- Add `http://localhost:3000` to the allowed origins in the APIM gateway CORS configuration

## Logging

The service provides detailed logs for debugging:

```
[INFO] Received secure chat request
[INFO] JWT scopes extracted: ["clinical:read"]
[INFO] Mapped scopes to documents: ["Clinical"]
[INFO] Retrieved context from knowledge base: 5 chunks
[INFO] Filtered context: 3 chunks
[INFO] AI response generated successfully
```

## License

[Your License Here]

## Contributing

[Your Contributing Guidelines Here]

## Support

[Your Support Information Here]
