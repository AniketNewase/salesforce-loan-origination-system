import { LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import estimateMonthlyPayment from '@salesforce/apex/LoanApplicationController.estimateMonthlyPayment';
import saveDraft from '@salesforce/apex/LoanApplicationController.saveDraft';

export default class LoanApplicationForm extends NavigationMixin(LightningElement) {
    applicantReference = '';
    principal = '';
    annualRate = '';
    termMonths = '';
    monthlyPayment;
    recordId;
    errorMessage;
    busy = false;

    get hasEstimate() {
        return this.monthlyPayment !== undefined && this.monthlyPayment !== null;
    }

    get saveDisabled() {
        return this.busy || Boolean(this.recordId);
    }

    handleInput(event) {
        this[event.target.name] = event.target.value;
        this.monthlyPayment = undefined;
        this.recordId = undefined;
        this.errorMessage = undefined;
    }

    validate() {
        return [...this.template.querySelectorAll('lightning-input')].reduce((valid, input) => {
            input.reportValidity();
            return input.checkValidity() && valid;
        }, true);
    }

    get loanInputs() {
        return {
            principal: Number(this.principal),
            annualRate: Number(this.annualRate),
            termMonths: Number(this.termMonths)
        };
    }

    async handleEstimate() {
        if (this.busy || !this.validate()) return;
        this.busy = true;
        this.errorMessage = undefined;
        this.monthlyPayment = undefined;
        try {
            this.monthlyPayment = await estimateMonthlyPayment(this.loanInputs);
        } catch (error) {
            this.errorMessage = error?.body?.message || 'Unable to calculate estimate.';
        } finally {
            this.busy = false;
        }
    }

    async handleSave() {
        if (this.saveDisabled || !this.validate()) return;
        this.busy = true;
        this.errorMessage = undefined;
        this.recordId = undefined;
        try {
            this.recordId = await saveDraft({
                applicantReference: this.applicantReference,
                ...this.loanInputs
            });
        } catch (error) {
            this.errorMessage = error?.body?.message || 'Unable to save draft.';
        } finally {
            this.busy = false;
        }
    }

    openApplication() {
        if (!this.recordId) return;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Loan_Application__c',
                actionName: 'view'
            }
        });
    }
}
