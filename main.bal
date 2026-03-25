import ballerina/ai;
import ballerina/http;
import ballerina/log;

listener http:Listener httpDefaultListener = check new (8090);

listener ai:Listener HealthCareAgentListener = check new (listenOn = httpDefaultListener);

service /HealthCareAgent on HealthCareAgentListener {

    resource function post chat(@http:Payload ai:ChatReqMessage request) returns ai:ChatRespMessage|error {
        // Log incoming request
        log:printInfo("Received chat request (unsecured endpoint)", message = request.message);
        
        // Retrieve relevant context from knowledge base
        ai:QueryMatch[] context = [];
        do {
            context = check knowledgeBase.retrieve(request.message);
            log:printInfo("Retrieved context from knowledge base", contextCount = context.length());
        } on fail error e {
            log:printError("Failed to retrieve context from knowledge base", 'error = e, message = e.message());
            return e;
        }

        // Augment user query with context
        ai:ChatUserMessage augmentedUserMsg = ai:augmentUserQuery(context, request.message);

        // Generate response using the model
        string response = "";
        do {
            response = check defaultModel->generate(check augmentedUserMsg.content.ensureType());
            log:printInfo("AI response generated successfully", responseLength = response.length());
        } on fail error e {
            log:printError("Failed to generate AI response", 'error = e, message = e.message());
            return e;
        }

        ai:ChatRespMessage chatResponse = {message: response};
        log:printInfo("Chat request completed successfully", response = response);
        return chatResponse;
    }
}

// Separate HTTP service for JWT-protected chat endpoint
service /HealthCareAgentSecure on httpDefaultListener {

    resource function post chat(@http:Payload ai:ChatReqMessage request, @http:Header string? X\-JWT\-Assertion) returns ai:ChatRespMessage|http:Unauthorized|error {
        // Log incoming request with header
        log:printInfo("Received secure chat request", 
            message = request.message, 
            hasJwtHeader = X\-JWT\-Assertion is string,
            jwtToken = X\-JWT\-Assertion is string ? X\-JWT\-Assertion : "NOT_PROVIDED");
        
        // Check if JWT header is present
        if X\-JWT\-Assertion is () {
            log:printError("Unauthorized access attempt - Missing X-JWT-Assertion header");
            return http:UNAUTHORIZED;
        }
        
        // Extract scopes from JWT
        string[] scopes = [];
        do {
            scopes = check extractScopesFromJwt(X\-JWT\-Assertion);
            log:printInfo("JWT scopes extracted", scopes = scopes.toString());
        } on fail error e {
            log:printError("Failed to extract scopes from JWT", 'error = e, message = e.message());
            return e;
        }
        
        // Map scopes to allowed documents
        string[] allowedDocuments = mapScopesToDocuments(scopes);
        log:printInfo("Mapped scopes to documents", allowedDocuments = allowedDocuments.toString());
        
        // Retrieve relevant context from knowledge base
        ai:QueryMatch[] context = [];
        do {
            context = check knowledgeBase.retrieve(request.message);
            log:printInfo("Retrieved context from knowledge base", contextCount = context.length());
        } on fail error e {
            log:printError("Failed to retrieve context from knowledge base", 'error = e, message = e.message());
            return e;
        }
        
        // Filter context based on allowed documents
        ai:QueryMatch[] filteredContext = filterContextByDocuments(context, allowedDocuments);
        log:printInfo("Filtered context based on allowed documents", 
            originalCount = context.length(), 
            filteredCount = filteredContext.length());
        
        // Check if any chunks are available after filtering
        if filteredContext.length() == 0 {
            log:printWarn("No accessible documents found for user query", 
                message = request.message, 
                allowedDocuments = allowedDocuments.toString());
            ai:ChatRespMessage noAccessResponse = {message: "You do not have access to information related to this query"};
            log:printInfo("Returning no access response", response = noAccessResponse.message);
            return noAccessResponse;
        }
        
        // Augment user query with filtered context
        ai:ChatUserMessage augmentedUserMsg = ai:augmentUserQuery(filteredContext, request.message);

        // Generate response using the model
        string response = "";
        do {
            response = check defaultModel->generate(check augmentedUserMsg.content.ensureType());
            log:printInfo("AI response generated successfully", responseLength = response.length());
        } on fail error e {
            log:printError("Failed to generate AI response", 'error = e, message = e.message());
            return e;
        }

        ai:ChatRespMessage chatResponse = {message: response};
        log:printInfo("Chat request completed successfully", response = response);
        return chatResponse;
    }
}

