@IsTest
private class LoanDocumentCatalogTest {
    private class Reply implements HttpCalloutMock {
        private Integer status;
        private String body;
        private String mediaType;
        Reply(Integer status, String body, String mediaType) {
            this.status = status;
            this.body = body;
            this.mediaType = mediaType;
        }
        public HttpResponse respond(HttpRequest req) {
            System.assertEquals('GET', req.getMethod());
            System.assertEquals('callout:LOS_Demo_Catalog/v1/checklist', req.getEndpoint());
            System.assertEquals('application/json', req.getHeader('Accept'));
            System.assert(String.isBlank(req.getBody()), 'No applicant payload may be sent.');
            HttpResponse res = new HttpResponse();
            res.setStatusCode(status);
            res.setHeader('Content-Type', mediaType);
            res.setBody(body);
            return res;
        }
    }
    private class Unavailable implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            throw new CalloutException('Simulated transport failure');
        }
    }
    private static final String VALID_BODY =
        '{"version":"1","requiredDocuments":["DEMO_ID","DEMO_ADDRESS","DEMO_INCOME"]}';

    @IsTest
    static void acceptsValidCatalog() {
        Test.setMock(HttpCalloutMock.class, new Reply(200, VALID_BODY, 'application/json; charset=utf-8'));
        LoanDocumentCatalog.Checklist result = LoanDocumentCatalog.fetchChecklist();
        System.assertEquals('1', result.version);
        System.assertEquals(new List<String>{'DEMO_ID','DEMO_ADDRESS','DEMO_INCOME'}, result.requiredDocuments);
    }

    @IsTest
    static void rejectsHttpFailure() {
        Test.setMock(HttpCalloutMock.class, new Reply(503, 'unavailable', 'text/plain'));
        assertRejected();
    }
    @IsTest
    static void rejectsTransportFailure() {
        Test.setMock(HttpCalloutMock.class, new Unavailable());
        assertRejected();
    }
    @IsTest
    static void rejectsWrongMediaType() {
        Test.setMock(HttpCalloutMock.class, new Reply(200, VALID_BODY, 'text/html'));
        assertRejected();
    }
    @IsTest
    static void rejectsMalformedJson() {
        Test.setMock(HttpCalloutMock.class, new Reply(200, '{broken', 'application/json'));
        assertRejected();
    }
    @IsTest
    static void rejectsUnknownCode() {
        Test.setMock(HttpCalloutMock.class, new Reply(200,
            '{"version":"1","requiredDocuments":["UNKNOWN"]}', 'application/json'));
        assertRejected();
    }
    @IsTest
    static void rejectsDuplicateCode() {
        Test.setMock(HttpCalloutMock.class, new Reply(200,
            '{"version":"1","requiredDocuments":["DEMO_ID","DEMO_ID"]}', 'application/json'));
        assertRejected();
    }
    @IsTest
    static void rejectsUnsupportedVersion() {
        Test.setMock(HttpCalloutMock.class, new Reply(200,
            '{"version":"2","requiredDocuments":["DEMO_ID"]}', 'application/json'));
        assertRejected();
    }
    @IsTest
    static void rejectsEmptyList() {
        Test.setMock(HttpCalloutMock.class, new Reply(200,
            '{"version":"1","requiredDocuments":[]}', 'application/json'));
        assertRejected();
    }
    private static void assertRejected() {
        Boolean rejected = false;
        try {
            LoanDocumentCatalog.fetchChecklist();
        } catch (LoanDocumentCatalog.CatalogException expected) {
            rejected = true;
        }
        System.assert(rejected, 'Invalid or unavailable catalog must fail closed.');
    }
}
