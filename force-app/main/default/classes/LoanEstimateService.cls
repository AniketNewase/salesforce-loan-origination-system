/**
 * Calculates illustrative fixed-rate monthly payments without accessing the database.
 * No taxes, fees, variable-rate changes or credit decisions are included.
 */
public with sharing class LoanEstimateService {
    public class InvalidLoanInputException extends Exception {}

    public static Decimal monthlyPayment(Decimal principal, Decimal annualRate, Integer termMonths) {
        if (principal == null || principal < 0.01 || principal > 1000000000 ||
            principal != principal.setScale(2) ||
            annualRate == null || annualRate < 0 || annualRate > 100 ||
            annualRate != annualRate.setScale(2) ||
            termMonths == null || termMonths < 1 || termMonths > 360) {
            throw new InvalidLoanInputException(
                'Enter an amount from 0.01 to 1 billion, a rate from 0 to 100, and a term from 1 to 360 months. Use at most two decimal places for amount and rate.'
            );
        }

        if (annualRate == 0) {
            return (principal / termMonths).setScale(2, RoundingMode.HALF_UP);
        }

        Decimal monthlyRate = annualRate / 1200;
        // Use the discount-factor form of the amortization equation.
        // Keeping the factor below one avoids very large intermediate values.
        Decimal discountFactor = 1;
        for (Integer month = 0; month < termMonths; month++) {
            discountFactor = (discountFactor / (1 + monthlyRate)).setScale(18, RoundingMode.HALF_UP);
        }
        return (principal * monthlyRate / (1 - discountFactor)).setScale(2, RoundingMode.HALF_UP);
    }
}
