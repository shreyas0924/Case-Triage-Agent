@isTest
private class CaseTriageInvocableTest {

    @TestSetup
    static void setupData() {
        List<Case> cases = new List<Case>{
            new Case(Subject = 'System is down for all users', Description = 'Critical outage, cannot access the app', Status = 'New'),
            new Case(Subject = 'Incorrect invoice amount charged', Description = 'Billing issue on last payment', Status = 'New'),
            new Case(Subject = 'Cannot reset my password', Description = 'Access blocked after reset attempt', Status = 'New'),
            new Case(Subject = 'How do I update my profile?', Description = 'General question about settings', Status = 'New')
        };
        insert cases;
    }

    @isTest
    static void testHighUrgencyTechnicalCase() {
        Case c = [SELECT Id FROM Case WHERE Subject = 'System is down for all users' LIMIT 1];

        CaseTriageInvocable.ClassifyInput input = new CaseTriageInvocable.ClassifyInput();
        input.caseId = c.Id;

        Test.startTest();
        List<CaseTriageInvocable.ClassifyOutput> results =
            CaseTriageInvocable.classifyAndRoute(new List<CaseTriageInvocable.ClassifyInput>{ input });
        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals('High', results[0].urgency);
        System.assertEquals('Technical', results[0].caseType);
        System.assert(results[0].draftReply.contains('high priority'));
    }

    @isTest
    static void testBillingCase() {
        Case c = [SELECT Id FROM Case WHERE Subject = 'Incorrect invoice amount charged' LIMIT 1];

        CaseTriageInvocable.ClassifyInput input = new CaseTriageInvocable.ClassifyInput();
        input.caseId = c.Id;

        Test.startTest();
        List<CaseTriageInvocable.ClassifyOutput> results =
            CaseTriageInvocable.classifyAndRoute(new List<CaseTriageInvocable.ClassifyInput>{ input });
        Test.stopTest();

        System.assertEquals('Billing', results[0].caseType);
        System.assertNotEquals(null, results[0].recommendedQueue);
    }

    @isTest
    static void testAccessRequestCase() {
        Case c = [SELECT Id FROM Case WHERE Subject = 'Cannot reset my password' LIMIT 1];

        CaseTriageInvocable.ClassifyInput input = new CaseTriageInvocable.ClassifyInput();
        input.caseId = c.Id;

        Test.startTest();
        List<CaseTriageInvocable.ClassifyOutput> results =
            CaseTriageInvocable.classifyAndRoute(new List<CaseTriageInvocable.ClassifyInput>{ input });
        Test.stopTest();

        System.assertEquals('Access Request', results[0].caseType);
    }

    @isTest
    static void testGeneralInquiryLowUrgency() {
        Case c = [SELECT Id FROM Case WHERE Subject = 'How do I update my profile?' LIMIT 1];

        CaseTriageInvocable.ClassifyInput input = new CaseTriageInvocable.ClassifyInput();
        input.caseId = c.Id;

        Test.startTest();
        List<CaseTriageInvocable.ClassifyOutput> results =
            CaseTriageInvocable.classifyAndRoute(new List<CaseTriageInvocable.ClassifyInput>{ input });
        Test.stopTest();

        System.assertEquals('Low', results[0].urgency);
        System.assertEquals('General Inquiry', results[0].caseType);
    }

    @isTest
    static void testBulkCases() {
        List<Case> allCases = [SELECT Id FROM Case];
        List<CaseTriageInvocable.ClassifyInput> inputs = new List<CaseTriageInvocable.ClassifyInput>();

        for (Case c : allCases) {
            CaseTriageInvocable.ClassifyInput input = new CaseTriageInvocable.ClassifyInput();
            input.caseId = c.Id;
            inputs.add(input);
        }

        Test.startTest();
        List<CaseTriageInvocable.ClassifyOutput> results = CaseTriageInvocable.classifyAndRoute(inputs);
        Test.stopTest();

        System.assertEquals(allCases.size(), results.size());
    }

    @isTest
    static void testInvalidCaseId() {
        // Use a valid-format but non-existent Case Id
        Id fakeId = Id.valueOf('5000000000000AAA');

        CaseTriageInvocable.ClassifyInput input = new CaseTriageInvocable.ClassifyInput();
        input.caseId = fakeId;

        Test.startTest();
        List<CaseTriageInvocable.ClassifyOutput> results =
            CaseTriageInvocable.classifyAndRoute(new List<CaseTriageInvocable.ClassifyInput>{ input });
        Test.stopTest();

        System.assertEquals('Unknown', results[0].urgency);
    }
}
