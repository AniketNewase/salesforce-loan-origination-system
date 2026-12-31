/**
 * Read-only adapter for a synthetic document checklist catalog.
 * No applicant data, DML, credit assessment or verification of actual documents.
 */
public with sharing class LoanDocumentCatalog {
    public class CatalogException extends Exception {}
    public class Checklist {
        public String version;
        public List<String> requiredDocuments;
    }
    private static final Set<String> ALLOWED_CODES = new Set<String>{
        'DEMO_ID', 'DEMO_ADDRESS', 'DEMO_INCOME'
    };

    public static Checklist fetchChecklist() {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:LOS_Demo_Catalog/v1/checklist');
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');
        req.setTimeout(5000);

        HttpResponse res;
        try {
            res = new Http().send(req);
        } catch (CalloutException e) {
            throw new CatalogException('Demo checklist service unavailable.');
        }
        if (res.getStatusCode() != 200) {
            throw new CatalogException('Demo checklist service returned an unexpected status.');
        }
        String body = res.getBody();
        String contentType = res.getHeader('Content-Type');
        String mediaType = '';
        if (!String.isBlank(contentType)) {
            Integer separator = contentType.indexOf(';');
            mediaType = (separator < 0 ? contentType : contentType.substring(0, separator)).trim().toLowerCase();
        }
        if (String.isBlank(body) || body.length() > 4096 ||
            mediaType != 'application/json') {
            throw new CatalogException('Invalid demo checklist response.');
        }

        Checklist result;
        try {
            result = (Checklist) JSON.deserializeStrict(body, Checklist.class);
        } catch (JSONException e) {
            throw new CatalogException('Invalid demo checklist response.');
        }
        if (result == null || result.version != '1' ||
            result.requiredDocuments == null ||
            result.requiredDocuments.isEmpty() ||
            result.requiredDocuments.size() > ALLOWED_CODES.size()) {
            throw new CatalogException('Unsupported demo checklist contract.');
        }
        Set<String> seen = new Set<String>();
        for (String code : result.requiredDocuments) {
            if (!ALLOWED_CODES.contains(code) || seen.contains(code)) {
                throw new CatalogException('Invalid demo checklist document code.');
            }
            seen.add(code);
        }
        return result;
    }
}
