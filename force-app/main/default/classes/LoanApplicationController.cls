/**
 * Lightning boundary: validate all input server-side and enforce current-user
 * object and field permissions when creating a record.
 */
public with sharing class LoanApplicationController {
    @AuraEnabled(cacheable=true)
    public static Decimal estimateMonthlyPayment(Decimal principal, Decimal annualRate, Integer termMonths) {
        try {
            return LoanEstimateService.monthlyPayment(principal, annualRate, termMonths);
        } catch (LoanEstimateService.InvalidLoanInputException error) {
            throw new AuraHandledException(error.getMessage());
        }
    }

    @AuraEnabled
    public static Id saveDraft(String applicantReference, Decimal principal, Decimal annualRate, Integer termMonths) {
        if (String.isBlank(applicantReference) || applicantReference.trim().length() > 80) {
            throw new AuraHandledException('Enter a fictional applicant reference of 1 to 80 characters.');
        }
        // Recompute on the server so callers cannot bypass input checks.
        estimateMonthlyPayment(principal, annualRate, termMonths);

        Loan_Application__c application = new Loan_Application__c(
            Applicant_Reference__c = applicantReference.trim(),
            Loan_Amount__c = principal,
            Annual_Rate__c = annualRate,
            Term_Months__c = termMonths,
            Stage__c = 'Draft'
        );
        try {
            insert as user application;
            return application.Id;
        } catch (DmlException error) {
            // Avoid exposing database internals or personal information to the UI.
            throw new AuraHandledException('Unable to save draft. Verify your LOS Portfolio User permissions and loan inputs.');
        }
    }
}
