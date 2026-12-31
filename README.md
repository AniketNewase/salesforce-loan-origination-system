# Salesforce Loan Origination System

A Salesforce DX portfolio project for learning Apex, Lightning Web Components, secure data access, validation and loan application workflows using fictional data.

## Milestone 1 — Draft loan application and payment estimator

- Private `Loan_Application__c` object with input validation.
- Fixed-rate monthly payment estimator, including a zero-rate case.
- Lightning form to estimate a payment and create a draft record.
- Apex controller enforcing user-mode DML and a restricted permission set.
- Apex unit tests for valid and invalid inputs, record creation and validation.
- Deployment instructions, test plan and data model documentation.

A draft is not a loan offer or credit decision. The estimator excludes taxes, fees, insurance and variable rates. Do not enter real customer data or credentials.

## Architecture

```mermaid
flowchart LR
    U[Lightning user] --> LWC[Loan Application Demo]
    LWC --> C[LoanApplicationController]
    C --> S[LoanEstimateService]
    C -->|User-mode insert| O[(Loan Application)]
    P[LOS Portfolio User] -. class and field access .-> C
    V[Validation Rule] -. guards writes .-> O
```

## Quick start

Use a disposable Salesforce development org, not a production org. Install Git and Salesforce CLI (`sf`). You can use a scratch org if your Dev Hub is enabled, or a Developer Edition org.

```bash
git clone https://github.com/AniketNewase/salesforce-loan-origination-system.git
cd salesforce-loan-origination-system
sf org login web --alias los-demo
sf project deploy start --source-dir force-app --target-org los-demo
sf org assign permset --name LOS_Portfolio_User --target-org los-demo
sf apex run test --class-names LoanEstimateServiceTest,LoanApplicationControllerTest --target-org los-demo --wait 10 --result-format human
sf org open --target-org los-demo
```

For a scratch org instead of Developer Edition: authenticate a Dev Hub and run `sf org create scratch --definition-file config/project-scratch-def.json --alias los-demo --duration-days 7 --target-dev-hub YOUR_DEV_HUB_ALIAS`. Then deploy and assign permissions as above.

In Lightning App Builder, create or edit a Home or App page and place the **Loan Application Demo** component on the page. Save, activate, and open it as an authorized demo user.

### Example

Enter `DEMO-001`, amount 100,000, annual rate 6%, and 360 months.

Expected estimated monthly payment: **599.55** in the org's currency. Save Draft creates a new Loan Application in Draft stage. It does not submit or approve the loan.

## Repository layout

```text
config/                             Scratch org definition
docs/                               Data model and test plan
force-app/main/default/
  classes/                          Apex services, controller and tests
  lwc/loanApplicationForm/           Lightning UI
  objects/Loan_Application__c/       Object, fields and validation rule
  permissionsets/                    Least-privilege demo permissions
scripts/validate_metadata.py         Offline structural smoke checks
sfdx-project.json                    Salesforce DX project configuration
```

## Validation

Run `python3 scripts/validate_metadata.py` before review. It checks XML/JSON structure and the expected metadata layout; it does not validate Salesforce schema or compile Apex/LWC.
Deployment and Apex tests have not yet been executed in an authenticated Salesforce org. See [the test plan](docs/test-plan.md) and [data model](docs/data-model.md).

## Roadmap

1. **Foundation:** Draft creation, payment estimator, validation and initial tests (source implemented; org verification pending).
2. **Workflow:** Screen Flow for guided submission and human review, stage transition controls and approval history.
3. **Frontend:** Record dashboard, searchable list and status tracking.
4. **Integration:** Read-only mock document catalog adapter and callout test classes ([contract and setup](docs/mock-document-catalog.md)); org verification pending. No actual document verification is performed.
5. **Delivery:** CI checks, automated deployment validation and additional negative security tests.

Portfolio learning project with AI-assisted development. Review, deploy and explain each feature before using it in an interview.

## License

MIT. See [LICENSE](LICENSE).
