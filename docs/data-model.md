# Data model and security

## Loan Application

| Field | Type | Purpose |
| --- | --- | --- |
| Name | Auto Number | Application number (LA-000001) |
| Applicant_Reference__c | Text(80) | Fictional reference, not a real applicant identifier |
| Loan_Amount__c | Currency(16,2) | Requested amount in org currency |
| Annual_Rate__c | Number(5,2) | Nominal annual interest percentage |
| Term_Months__c | Number(3,0) | Term from 1 to 360 months |
| Stage__c | Restricted Picklist | Draft, Submitted, Under Review, Withdrawn |

The object uses private organization-wide defaults. Assign the `LOS_Portfolio_User` permission set to users who are allowed to read and create applications. It does not grant edit, delete, View All or Modify All access. Apex uses `with sharing` and user-mode DML. Sharing and permissions already granted elsewhere are additive, not revoked by this permission set.

The LWC sends inputs to the Apex controller. The pure estimate service handles fixed-rate amortization and zero-interest cases. A validation rule independently guards database writes. The estimate is not persisted, preventing a stale calculated amount from diverging from the application inputs.

## Scope

This is a fictional learning example, not an underwriting model, credit decision engine, loan offer or production integration. Only draft record creation is implemented. Stage changes and submission will require a separate authorized workflow in a later milestone.
