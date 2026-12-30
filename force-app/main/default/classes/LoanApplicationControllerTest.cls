@IsTest
private class LoanApplicationControllerTest {
    @IsTest
    static void returnsEstimateAndRejectsInvalidInput() {
        System.assertEquals(1000.00, LoanApplicationController.estimateMonthlyPayment(12000, 0, 12));
        Boolean rejected = false;
        try {
            LoanApplicationController.estimateMonthlyPayment(12000, -1, 12);
        } catch (AuraHandledException expected) {
            rejected = true;
        }
        System.assert(rejected, 'Invalid input must produce a handled exception.');
    }

    @IsTest
    static void createsDraftWithPermissionSet() {
        User demoUser = new User(
            Alias = 'losdemo',
            Email = 'los-demo@example.test',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Portfolio Demo',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = UserInfo.getProfileId(),
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'los-demo.' + UserInfo.getOrganizationId() + '.' +
                String.valueOf(Crypto.getRandomInteger()) + '@example.test'
        );
        insert demoUser;
        PermissionSet access = [
            SELECT Id FROM PermissionSet
            WHERE Name = 'LOS_Portfolio_User' AND IsOwnedByProfile = false
            LIMIT 1
        ];
        insert new PermissionSetAssignment(AssigneeId = demoUser.Id, PermissionSetId = access.Id);

        System.runAs(demoUser) {
            Test.startTest();
            Id resultId = LoanApplicationController.saveDraft(' DEMO-001 ', 500000, 7.5, 120);
            Test.stopTest();

            Loan_Application__c record = [
                SELECT Applicant_Reference__c, Loan_Amount__c, Annual_Rate__c, Term_Months__c, Stage__c
                FROM Loan_Application__c WHERE Id = :resultId WITH USER_MODE
            ];
            System.assertEquals('DEMO-001', record.Applicant_Reference__c);
            System.assertEquals(500000, record.Loan_Amount__c);
            System.assertEquals(7.5, record.Annual_Rate__c);
            System.assertEquals(120, record.Term_Months__c);
            System.assertEquals('Draft', record.Stage__c);
        }
    }

    @IsTest
    static void rejectsBlankReference() {
        Boolean rejected = false;
        try {
            LoanApplicationController.saveDraft('  ', 500000, 7.5, 120);
        } catch (AuraHandledException expected) {
            rejected = true;
        }
        System.assert(rejected, 'Blank references cannot create a record.');
    }

    @IsTest
    static void validationRuleRejectsInvalidAmount() {
        Loan_Application__c invalidRecord = new Loan_Application__c(
            Applicant_Reference__c = 'DEMO-INVALID',
            Loan_Amount__c = -1,
            Annual_Rate__c = 7.5,
            Term_Months__c = 120,
            Stage__c = 'Draft'
        );
        Database.SaveResult result = Database.insert(invalidRecord, false);
        System.assertEquals(false, result.isSuccess());
        System.assertEquals(StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION, result.getErrors()[0].getStatusCode());
    }
}
