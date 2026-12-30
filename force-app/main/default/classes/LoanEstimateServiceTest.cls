@IsTest
private class LoanEstimateServiceTest {
    @IsTest
    static void fixedRateEstimate() {
        System.assertEquals(599.55, LoanEstimateService.monthlyPayment(100000, 6, 360));
        System.assertEquals(856.07, LoanEstimateService.monthlyPayment(10000, 5, 12));
    }

    @IsTest
    static void handlesZeroRateAndRounding() {
        System.assertEquals(1000.00, LoanEstimateService.monthlyPayment(10000, 0, 10));
        System.assertEquals(33.33, LoanEstimateService.monthlyPayment(100, 0, 3));
    }

    @IsTest
    static void rejectsInvalidInputs() {
        assertRejected(null, 5, 12);
        assertRejected(0, 5, 12);
        assertRejected(100.001, 5, 12);
        assertRejected(1000, -1, 12);
        assertRejected(1000, 101, 12);
        assertRejected(1000, 5, 0);
        assertRejected(1000, 5, 361);
        assertRejected(1000, null, 12);
        assertRejected(1000, 5.001, 12);
        assertRejected(1000, 5, null);
        assertRejected(1000000001, 5, 12);
    }

    private static void assertRejected(Decimal principal, Decimal annualRate, Integer termMonths) {
        Boolean rejected = false;
        try {
            LoanEstimateService.monthlyPayment(principal, annualRate, termMonths);
        } catch (LoanEstimateService.InvalidLoanInputException expected) {
            rejected = true;
        }
        System.assert(rejected, 'Invalid loan input must be rejected.');
    }
}
