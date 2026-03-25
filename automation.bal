import ballerina/ai;
import ballerina/log;

public function main() returns error? {
    do {
        log:printInfo("Starting document ingestion from docs/ directory");
        
        // Load documents with custom filtering
        ai:Document[] documents = check loadDocumentsFromDirectory("docs/");
        
        log:printInfo(string `Successfully loaded ${documents.length()} documents`);
        
        // Ingest into knowledge base
        check knowledgeBase.ingest(documents);
        log:printInfo("Ingestion completed successfully");
    } on fail error e {
        log:printError("Error occurred during ingestion", 'error = e);
        return e;
    }
}
