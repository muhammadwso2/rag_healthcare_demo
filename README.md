# Healthcare RAG Demo with Role-Based Access Control

A secure AI-powered chatbot built with Ballerina that provides intelligent responses from healthcare documents with JWT-based role-based access control (RBAC).

## Features

- **RAG (Retrieval-Augmented Generation)**: Answers questions using relevant context from your document knowledge base
- **Role-Based Access Control**: JWT scope-based document filtering ensures users only access authorized information
- **Dual Endpoints**: Unsecured public endpoint and secured JWT-protected endpoint
- **Vector Search**: Semantic search using embeddings for accurate context retrieval
- **Comprehensive Logging**: Detailed audit logs for security and debugging
- **Multi-Format Support**: Supports `.txt`, `.md`, and `.pdf` documents

## Architecture

```
┌─────────────┐
│   Client    │
└──────┬──────┘
       │ HTTP Request + JWT
       ▼
┌─────────────────────────────┐
│  Ballerina Service (8090)   │
│  ┌─────────────────────┐    │
│  │ JWT Validation      │    │
│  │ Scope Extraction    │    │
│  └──────────┬──────────┘    │
│             ▼               │
│  ┌─────────────────────┐    │
│  │ Vector Knowledge    │    │
│  │ Base (RAG)          │    │
│  └──────────┬──────────┘    │
│             ▼               │
│  ┌─────────────────────┐    │
│  │ Document Filtering  │    │
│  │ (RBAC)              │    │
│  └──────────┬──────────┘    │
│             ▼               │
│  ┌─────────────────────┐    │
│  │ AI Model Provider   │    │
│  │ (WSO2)              │    │
│  └─────────────────────┘    │
└─────────────────────────────┘
```

## Prerequisites

- [Ballerina](https://ballerina.io/downloads/) 2201.10.0 or later
- WSO2 AI service credentials (serviceUrl and accessToken)
- Documents to ingest in `docs/` directory

## Setup

### 1. Clone the Repository

```bash
git clone <repository-url>
cd rag_healthcare_demo
```

### 2. Configure WSO2 AI Credentials

Create a `Config.toml` file in the project root:

```toml
ballerina_np_serviceUrl = "https://your-wso2-ai-service-url"
ballerina_np_accessToken = "your-access-token"
```

### 3. Prepare Documents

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

### 4. Ingest Documents

Run the automation script to load documents into the knowledge base:

```bash
bal run automation.bal
```

### 5. Start the Service

```bash
bal run
```

The service will start on `http://localhost:8090`

## API Endpoints

### 1. Unsecured Chat Endpoint

**Endpoint:** `POST /HealthCareAgent/chat`

**Description:** Public endpoint with no authentication. Returns answers from all documents.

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

### 2. Secured Chat Endpoint

**Endpoint:** `POST /HealthCareAgentSecure/chat`

**Description:** JWT-protected endpoint with role-based access control. Only returns answers from documents the user has permission to access.

**Request:**
```bash
curl -X POST http://localhost:8090/HealthCareAgentSecure/chat \
  -H "Content-Type: application/json" \
  -H "X-JWT-Assertion: <your-jwt-token>" \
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

### JWT Token Format

The service expects a JWT token in the `X-JWT-Assertion` header with the following payload structure:

```json
{
  "sub": "user-id",
  "scope": "clinical:read finance:read",
  "iat": 1234567890,
  "exp": 1234571490
}
```

### Example: Generate Test JWT

For testing, you can use [jwt.io](https://jwt.io) to create a test token with your desired scopes.

**Sample payload:**
```json
{
  "sub": "test-user",
  "scope": "clinical:read finance:read research:read",
  "iat": 1700000000,
  "exp": 1800000000
}
```

## Project Structure

```
rag_healthcare_demo/
├── agents.bal           # AI agent configuration
├── automation.bal       # Document ingestion script
├── config.bal          # Configuration definitions
├── connections.bal     # AI service connections
├── functions.bal       # Helper functions (JWT, filtering, loading)
├── main.bal           # HTTP service endpoints
├── types.bal          # Type definitions
├── interceptors.bal   # Reserved for future use
├── Config.toml        # Configuration values (not in git)
├── docs/              # Document directory (not in git)
└── README.md          # This file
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

1. **JWT Authentication** - Validates token presence and format
2. **Scope-Based Authorization** - OAuth2 scopes control document access
3. **Document-Level Filtering** - Filters results before AI generation
4. **Zero-Trust Model** - Deny by default, explicit allow required
5. **Audit Logging** - Comprehensive logging of all operations

## Development

### Adding New Document Categories

1. Add documents to `docs/` with appropriate naming
2. Update `mapScopesToDocuments()` in `functions.bal`:

```ballerina
map<string> scopeToDocMap = {
    "clinical:read": "Clinical",
    "finance:read": "Finance",
    "your_new_scope:read": "YourCategory"
};
```

3. Re-run document ingestion

### Customizing Access Control

Modify the `filterContextByDocuments()` function in `functions.bal` to implement custom filtering logic.

## Troubleshooting

### "No supported documents found"
- Ensure documents are in `docs/` directory
- Check file extensions (`.txt`, `.md`, `.pdf` only)

### "You do not have access to information related to this query"
- Verify JWT token contains required scopes
- Check document naming matches scope mapping
- Review logs for scope extraction details

### JWT Decoding Errors
- Ensure JWT is properly formatted (3 parts separated by dots)
- Verify base64url encoding is correct
- Check JWT hasn't expired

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
