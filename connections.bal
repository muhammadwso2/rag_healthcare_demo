import ballerina/ai;

final ai:InMemoryVectorStore aiInmemoryvectorstore = check new ();
final ai:Wso2EmbeddingProvider aiWso2embeddingprovider = check new (serviceUrl = ballerina_np_serviceUrl, accessToken = ballerina_np_accessToken);
final ai:VectorKnowledgeBase knowledgeBase = new (aiInmemoryvectorstore, aiWso2embeddingprovider);

final ai:Wso2ModelProvider defaultModel = check ai:getDefaultModelProvider();

