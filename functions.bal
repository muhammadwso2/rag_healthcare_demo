import ballerina/ai;
import ballerina/file;
import ballerina/io;
import ballerina/lang.'array as arrays;
import ballerina/log;

// Query the knowledge base with RAG
isolated function queryKnowledgeBase(string userQuery) returns string|error {
    ai:QueryMatch[] context = check knowledgeBase.retrieve(userQuery);
    ai:ChatUserMessage augmentedUserMsg = ai:augmentUserQuery(context, userQuery);
    string response = check defaultModel->generate(check augmentedUserMsg.content.ensureType());
    return response;
}

// Decode JWT and extract scopes
isolated function extractScopesFromJwt(string jwtToken) returns string[]|error {
    // Split JWT into parts (header.payload.signature)
    string:RegExp dotPattern = re `\.`;
    string[] jwtParts = dotPattern.split(jwtToken);

    if jwtParts.length() != 3 {
        return error("Invalid JWT format");
    }

    // Decode the payload (second part)
    string payloadBase64 = jwtParts[1];

    // Add base64 padding if needed (JWT uses unpadded base64url)
    int remainder = payloadBase64.length() % 4;
    string paddedBase64 = payloadBase64;
    if remainder == 2 {
        paddedBase64 = payloadBase64 + "==";
    } else if remainder == 3 {
        paddedBase64 = payloadBase64 + "=";
    }

    // Convert base64url to standard base64 (replace - with + and _ with /)
    paddedBase64 = re `-`.replaceAll(paddedBase64, "+");
    paddedBase64 = re `_`.replaceAll(paddedBase64, "/");

    byte[] decodedBytes = check arrays:fromBase64(paddedBase64);
    string payloadJson = check string:fromBytes(decodedBytes);

    // Parse JSON and extract scope
    json payload = check payloadJson.fromJsonString();
    json scopeField = check payload.scope;
    string scopeString = check scopeField.ensureType();

    // Split scope string by spaces
    string:RegExp spacePattern = re `\s+`;
    string[] scopes = spacePattern.split(scopeString);

    return scopes;
}

// Map scopes to allowed document names
isolated function mapScopesToDocuments(string[] scopes) returns string[] {
    map<string> scopeToDocMap = {
        "clinical:read": "Clinical",
        "finance:read": "Finance",
        "manufacturing:read": "Manufacturing",
        "regulatory:read": "Regulatory",
        "research:read": "Research"
    };

    string[] allowedDocuments = [];
    foreach string scope in scopes {
        string? documentName = scopeToDocMap[scope];
        if documentName is string {
            allowedDocuments.push(documentName);
        }
    }

    return allowedDocuments;
}

// Filter query matches based on allowed documents
isolated function filterContextByDocuments(ai:QueryMatch[] context, string[] allowedDocuments) returns ai:QueryMatch[] {
    ai:QueryMatch[] filteredContext = [];

    foreach ai:QueryMatch queryMatch in context {
        ai:Chunk chunk = queryMatch.chunk;
        ai:Metadata? metadata = chunk.metadata;

        if metadata is ai:Metadata {
            anydata fileNameValue = metadata["fileName"];

            if fileNameValue is string {
                string fileName = fileNameValue;
                boolean isAllowed = false;

                foreach string allowedDoc in allowedDocuments {
                    if fileName.includes(allowedDoc) {
                        isAllowed = true;
                        break;
                    }
                }

                if isAllowed {
                    filteredContext.push(queryMatch);
                }
            }
        }
    }

    return filteredContext;
}

// Load documents from directory, filtering out unsupported files
function loadDocumentsFromDirectory(string directoryPath) returns ai:Document[]|error {
    // Read directory contents
    file:MetaData[] & readonly files = check file:readDir(directoryPath);

    ai:Document[] documents = [];
    string[] supportedExtensions = [".txt", ".md", ".pdf"];

    foreach file:MetaData fileInfo in files {
        // Skip directories
        if fileInfo.dir {
            continue;
        }

        string filePath = fileInfo.absPath;

        // Check if file has a supported extension
        boolean isSupported = false;
        foreach string extension in supportedExtensions {
            if filePath.endsWith(extension) {
                isSupported = true;
                break;
            }
        }

        if !isSupported {
            log:printWarn(string `Skipping unsupported file: ${filePath}`);
            continue;
        }

        // Read file content
        string content = check io:fileReadString(filePath);

        // Create document
        ai:Document document = {
            'type: "text",
            content: content,
            metadata: {
                "source": filePath,
                "fileName": filePath
            }
        };

        documents.push(document);
        log:printInfo(string `Loaded: ${filePath}`);
    }

    if documents.length() == 0 {
        return error("No supported documents found in directory");
    }

    return documents;
}
