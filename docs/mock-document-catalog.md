# Mock document catalog integration

AI-assisted portfolio implementation; synthetic demonstration only. This is a read-only
catalog, not KYC verification, proof of document receipt, or a lending decision.
The draft application workflow is unchanged.

## Contract

- Method: GET /v1/checklist, no request body or query parameters.
- Response: HTTP 200, application/json (optional charset), maximum 4096 characters.
- Schema: version (string, exactly "1"), requiredDocuments (nonempty list of unique
  codes from DEMO_ID, DEMO_ADDRESS, DEMO_INCOME). See [fixture](../fixtures/document-catalog-v1.json).
- Any non-200 response, transport failure, invalid media type, malformed JSON or
  unsupported contract results in a controlled CatalogException; never assume success.
- No customer identifiers, files, financial data, database writes, UI exposure or
  automatic approval. No retries are performed inside the synchronous callout.

## Testing in a disposable Salesforce org

After reviewing and checking out this feature branch, authenticate your own
Developer Edition or scratch org as los-demo and deploy the source:

```bash
sf project deploy start --source-dir force-app --target-org los-demo
sf apex run test --class-names LoanDocumentCatalogTest --target-org los-demo --wait 10 --result-format human
```

HttpCalloutMock supplies synthetic responses; no live service or credentials
should be necessary for the test. The mock asserts the endpoint, GET method,
Accept header and absence of a request body. The adapter configures a five-second timeout. It covers a valid response
and eight failure scenarios. Apex compilation and runtime tests remain pending.

## Optional live demo later

Use an HTTPS mock endpoint that you control and serves the fixture at /v1/checklist.
Configure an enhanced Named Credential with API name LOS_Demo_Catalog and its
appropriate External Credential in Setup; grant its principal only to authorized
demo users. Do not store credentials in this repository. No named credential
metadata or external host is included here; live calls remain unconfigured.
Run only in a disposable development org and only against your synthetic service.
If the service fails, report unavailable rather than treating documents as verified.

## References

- [Named Credentials as Callout Endpoints](https://developer.salesforce.com/docs/platform/apex-dev/references/apex-dev/apex-callouts-named-credentials.html)
- [HttpCalloutMock](https://developer.salesforce.com/docs/platform/apex-ref/references/apex-ref/apex-interface-httpcalloutmock.html)

A later feature may add an authorized UI or workflow to display catalog requirements.
Actual document collection and verification require a separate permission and
audit model; this catalog cannot perform them.
