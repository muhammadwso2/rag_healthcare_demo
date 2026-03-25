# OpenAPI Specification for HealthCare Agent AI Chat API

Copy the YAML content below and save it as `openapi.yaml` for WSO2 API Manager import.

---

```yaml
openapi: 3.0.3
info:
  title: HealthCare Agent AI Chat API
  version: 1.0.0
  description: RAG-based AI Chat Agent with JWT scope-based document filtering for secure healthcare data access
  contact:
    name: API Support
    email: support@example.com
  license:
    name: Apache 2.0
    url: https://www.apache.org/licenses/LICENSE-2.0.html
  x-wso2-application-security:
    security-types:
      - oauth2
    optional: false
  x-wso2-cors:
    corsConfigurationEnabled: true
    accessControlAllowOrigins:
      - "*"
    accessControlAllowCredentials: false
    accessControlAllowHeaders:
      - authorization
      - Content-Type
      - X-JWT-Assertion
    accessControlAllowMethods:
      - POST
      - OPTIONS
  x-wso2-production-endpoints:
    urls:
      - http://localhost:8090
  x-wso2-sandbox-endpoints:
    urls:
      - http://localhost:8090
  x-wso2-basePath: /healthcare-agent/v1
  x-wso2-transports:
    - http
    - https
servers:
  - url: http://localhost:8090
    description: Backend server
paths:
  /HealthCareAgentSecure/chat:
    post:
      tags:
        - Secure Chat
      summary: Secure Chat with AI Agent (JWT Scope-Based Access)
      description: Submit a query to the AI agent with JWT-based scope filtering. Access to documents is controlled by OAuth2 scopes (clinical:read, finance:read, manufacturing:read, regulatory:read, research:read)
      operationId: secureChat
      parameters:
        - name: X-JWT-Assertion
          in: header
          required: true
          description: JWT token containing user scopes for document access control
          schema:
            type: string
          example: eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzY29wZSI6ImNsaW5pY2FsOnJlYWQgZmluYW5jZTpyZWFkIn0.signature
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: "#/components/schemas/ChatRequest"
            examples:
              clinicalQuery:
                summary: Clinical Query
                value:
                  message: What are the latest clinical trial results?
              financeQuery:
                summary: Finance Query
                value:
                  message: What has been included in the Quarterly finance report Q1 2026?
      responses:
        "200":
          description: Successful response
          content:
            application/json:
              schema:
                $ref: "#/components/schemas/ChatResponse"
              examples:
                successResponse:
                  summary: Successful AI Response
                  value:
                    message: Based on the clinical documents, the trial results show...
                noAccessResponse:
                  summary: No Access to Documents
                  value:
                    message: You do not have access to information related to this query
        "401":
          description: Unauthorized - Missing or invalid JWT token
          content:
            application/json:
              schema:
                $ref: "#/components/schemas/ErrorResponse"
        "500":
          description: Internal server error
          content:
            application/json:
              schema:
                $ref: "#/components/schemas/ErrorResponse"
      security:
        - oauth2Scopes:
            - clinical:read
            - finance:read
            - manufacturing:read
            - regulatory:read
            - research:read
components:
  schemas:
    ChatRequest:
      type: object
      required:
        - message
      properties:
        message:
          type: string
          description: User query or message to the AI agent
          example: What has been included in the Quarterly finance report Q1 2026?
          minLength: 1
          maxLength: 5000
        sessionId:
          type: string
          description: Optional session identifier for conversation context
          example: user-session-001
          minLength: 1
          maxLength: 100
    ChatResponse:
      type: object
      required:
        - message
      properties:
        message:
          type: string
          description: AI agent response based on the knowledge base
          example: The Q1 2026 Quarterly Finance Report includes comprehensive revenue analysis
    ErrorResponse:
      type: object
      required:
        - error
        - message
      properties:
        error:
          type: string
          description: Error type
          example: ValidationError
        message:
          type: string
          description: Error message
          example: Missing required field message
        code:
          type: string
          description: Error code
          example: MISSING_FIELD
  securitySchemes:
    oauth2Scopes:
      type: oauth2
      flows:
        implicit:
          authorizationUrl: https://localhost:9443/oauth2/authorize
          scopes:
            clinical:read: Access to clinical documents
            finance:read: Access to finance documents
            manufacturing:read: Access to manufacturing documents
            regulatory:read: Access to regulatory documents
            research:read: Access to research documents
tags:
  - name: Secure Chat
    description: Secure AI-powered chat operations with scope-based document access control
```

---

## Import Instructions

1. **Copy the YAML content above** (everything between the triple backticks)
2. **Save as `openapi.yaml`** on your local machine
3. **Import into WSO2 API Manager**:
   - Login to Publisher Portal: `https://localhost:9443/publisher`
   - Click **CREATE API** → **Import Open API**
   - Select **OpenAPI File/Archive**
   - Upload `openapi.yaml`
   - Click **Next** and **Create**

## Scope-Based Access Control

The API uses JWT scopes to control access to different healthcare documents:

| Scope | Document Access |
|-------|----------------|
| `clinical:read` | Clinical documents |
| `finance:read` | Finance documents |
| `manufacturing:read` | Manufacturing documents |
| `regulatory:read` | Regulatory documents |
| `research:read` | Research documents |

Users can only access information from documents matching their granted scopes. If no matching documents are found, the API returns: "You do not have access to information related to this query"

## Test with cURL

```bash
# Get token with specific scopes
curl -k -X POST https://localhost:8243/token \
  -d "grant_type=client_credentials&scope=clinical:read finance:read" \
  -H "Authorization: Basic <BASE64_CREDENTIALS>"

# Call Secure API with JWT header
curl -X POST https://localhost:8243/healthcare-agent/v1/HealthCareAgentSecure/chat \
  -H "Authorization: Bearer <ACCESS_TOKEN>" \
  -H "X-JWT-Assertion: <JWT_TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"message":"What are the clinical trial results?"}'
```
