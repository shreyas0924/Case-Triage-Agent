public with sharing class GetCaseDetailsAction {

    public class CaseIdInput {
        @InvocableVariable(required=true label='Case Id')
        public Id caseId;
    }

    public class CaseDetailsOutput {
        @InvocableVariable(label='Subject')
        public String subject;
        @InvocableVariable(label='Description')
        public String description;
        @InvocableVariable(label='Account Name')
        public String accountName;
        @InvocableVariable(label='Priority')
        public String priority;
        @InvocableVariable(label='Created Date')
        public Datetime createdDate;
    }

    @InvocableMethod(label='Get Case Details' description='Pulls Subject, Description, Account, Priority, and CreatedDate for a Case.')
    public static List<CaseDetailsOutput> getCaseDetails(List<CaseIdInput> inputs) {
        List<CaseDetailsOutput> results = new List<CaseDetailsOutput>();
        Set<Id> ids = new Set<Id>();
        for (CaseIdInput i : inputs) ids.add(i.caseId);

        Map<Id, Case> caseMap = new Map<Id, Case>([
            SELECT Id, Subject, Description, Priority, CreatedDate, AccountId
            FROM Case WHERE Id IN :ids
        ]);

        Map<Id, String> accountNames = new Map<Id, String>();
        Set<Id> accountIds = new Set<Id>();
        for (Case c : caseMap.values()) {
            if (c.AccountId != null) accountIds.add(c.AccountId);
        }
        if (!accountIds.isEmpty() && Schema.sObjectType.Account.isAccessible()) {
            for (Account a : [SELECT Id, Name FROM Account WHERE Id IN :accountIds]) {
                accountNames.put(a.Id, a.Name);
            }
        }

        for (CaseIdInput i : inputs) {
            Case c = caseMap.get(i.caseId);
            CaseDetailsOutput out = new CaseDetailsOutput();
            if (c != null) {
                out.subject = c.Subject;
                out.description = c.Description;
                out.accountName = accountNames.get(c.AccountId);
                out.priority = c.Priority;
                out.createdDate = c.CreatedDate;
            }
            results.add(out);
        }
        return results;
    }
}