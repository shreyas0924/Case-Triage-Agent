/**
 * CaseTriageInvocable
 * Invocable Apex actions exposed to Agentforce for Case triage:
 *  - Classify a Case by urgency and type
 *  - Look up the correct Queue based on classification (Custom Metadata driven)
 *  - Draft a first-response reply
 *
 * Designed to be called individually as separate Agentforce Actions,
 * so each method has its own Invocable wrapper classes.
 */
public with sharing class CaseTriageInvocable {

    // ---------- Input / Output wrapper classes ----------

    public class ClassifyInput {
        @InvocableVariable(required=true label='Case Id')
        public Id caseId;
    }

    public class ClassifyOutput {
        @InvocableVariable(label='Urgency')
        public String urgency; // High, Medium, Low

        @InvocableVariable(label='Case Type')
        public String caseType; // Technical, Billing, Access Request, General Inquiry

        @InvocableVariable(label='Recommended Queue Name')
        public String recommendedQueue;

        @InvocableVariable(label='Draft Reply')
        public String draftReply;
    }

    // ---------- Main Invocable Method ----------

    @InvocableMethod(label='Classify and Route Case' description='Classifies a Case by urgency/type, recommends a queue, and drafts a first response.')
    public static List<ClassifyOutput> classifyAndRoute(List<ClassifyInput> inputs) {
        List<ClassifyOutput> results = new List<ClassifyOutput>();

        Set<Id> caseIds = new Set<Id>();
        for (ClassifyInput input : inputs) {
            caseIds.add(input.caseId);
        }

        Map<Id, Case> caseMap = new Map<Id, Case>([
            SELECT Id, Subject, Description, Priority, Account.Name
            FROM Case
            WHERE Id IN :caseIds
        ]);

        // Preload routing rules once
        Map<String, Queue_Routing_Rule__mdt> routingRules = loadRoutingRules();

        for (ClassifyInput input : inputs) {
            Case c = caseMap.get(input.caseId);
            ClassifyOutput output = new ClassifyOutput();

            if (c == null) {
                output.urgency = 'Unknown';
                output.caseType = 'Unknown';
                output.recommendedQueue = 'Unassigned Triage Queue';
                output.draftReply = 'Unable to locate case details to generate a response.';
                results.add(output);
                continue;
            }

            String textBlob = ((c.Subject == null ? '' : c.Subject) + ' ' +
                                (c.Description == null ? '' : c.Description)).toLowerCase();

            output.urgency = classifyUrgency(textBlob);
            output.caseType = classifyType(textBlob);
            output.recommendedQueue = getQueueForClassification(output.caseType, output.urgency, routingRules);
            output.draftReply = buildDraftReply(c, output.caseType, output.urgency);

            results.add(output);
        }

        return results;
    }

    // ---------- Classification Logic ----------

    private static String classifyUrgency(String text) {
        Set<String> highKeywords = new Set<String>{'down', 'urgent', 'blocked', 'outage', 'cannot access', 'critical', 'asap'};
        Set<String> mediumKeywords = new Set<String>{'issue', 'error', 'not working', 'slow', 'problem'};

        for (String kw : highKeywords) {
            if (text.contains(kw)) {
                return 'High';
            }
        }
        for (String kw : mediumKeywords) {
            if (text.contains(kw)) {
                return 'Medium';
            }
        }
        return 'Low';
    }

    private static String classifyType(String text) {
        if (text.contains('invoice') || text.contains('billing') || text.contains('charge') || text.contains('payment')) {
            return 'Billing';
        }
        if (text.contains('password') || text.contains('login') || text.contains('access') || text.contains('permission')) {
            return 'Access Request';
        }
        if (text.contains('error') || text.contains('bug') || text.contains('not working') || text.contains('down') || text.contains('system')) {
            return 'Technical';
        }
        return 'General Inquiry';
    }

    // ---------- Routing Logic (Custom Metadata driven) ----------

    private static Map<String, Queue_Routing_Rule__mdt> loadRoutingRules() {
        Map<String, Queue_Routing_Rule__mdt> rules = new Map<String, Queue_Routing_Rule__mdt>();

        for (Queue_Routing_Rule__mdt rule : [
            SELECT Case_Type__c, Urgency__c, Target_Queue_Name__c
            FROM Queue_Routing_Rule__mdt
        ]) {
            String key = rule.Case_Type__c + '|' + rule.Urgency__c;
            rules.put(key, rule);
        }
        return rules;
    }

    private static String getQueueForClassification(String caseType, String urgency, Map<String, Queue_Routing_Rule__mdt> rules) {
        String key = caseType + '|' + urgency;
        if (rules.containsKey(key)) {
            return rules.get(key).Target_Queue_Name__c;
        }

        // Fallback: try type-only match with any urgency row, else default
        for (Queue_Routing_Rule__mdt rule : rules.values()) {
            if (rule.Case_Type__c == caseType) {
                return rule.Target_Queue_Name__c;
            }
        }
        return 'General Support Queue';
    }

    // ---------- Draft Reply Generation ----------

    private static String buildDraftReply(Case c, String caseType, String urgency) {
        String greeting = 'Hi,';
        String ack = 'Thank you for reaching out regarding "' + c.Subject + '". ';
        String body;

        if (urgency == 'High') {
            body = 'We understand this is impacting you significantly and have flagged this case as high priority for immediate review.';
        } else if (urgency == 'Medium') {
            body = 'We have logged this ' + caseType.toLowerCase() + ' request and a member of our team will review it shortly.';
        } else {
            body = 'We have received your request and will get back to you as soon as possible.';
        }

        String closing = 'We will follow up with next steps shortly.\n\nBest regards,\nSupport Team';

        return greeting + '\n\n' + ack + body + '\n\n' + closing;
    }
}
