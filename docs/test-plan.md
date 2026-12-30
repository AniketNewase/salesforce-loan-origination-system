# Development and verification

## Current milestone

- Use a disposable Salesforce developer or scratch org.
- Deploy the metadata and assign the permission set.
- Add **Loan Application Demo** to a Lightning Home or App page in Lightning App Builder, then activate that page.
- Run the Apex tests using the README command.
- Confirm that the following behaviors work:

| Scenario | Expected result |
| --- | --- |
| DEMO-001 / 100000 / 6 / 360 | Estimated monthly payment: 599.55 |
| DEMO-002 / 12000 / 0 / 12 | Estimated monthly payment: 1000.00 |
| Blank reference | Required-field validation; nothing saved |
| Negative rate or term above 360 | Input rejected |
| Save valid draft | New private Loan Application record in Draft |
| User without object or class access | No authorized record creation |
| Edit input after an estimate | Previous estimate cleared |

For a disposable demo only. Do not use real customer information.

## Validation status

Local metadata structure and syntax checks can be run using `python3 scripts/validate_metadata.py`. Apex compilation, Apex tests, LWC compilation, and UI behavior require a connected Salesforce org. They must be verified before describing this code as deployed or production-ready.
