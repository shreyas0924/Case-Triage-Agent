public with sharing class ClassifyCaseAction {

    public class CaseTextInput {
        @InvocableVariable(required=true label='Case Text (Subject + Description)')
        public String caseText;
    }

    public class ClassificationOutput {
        @InvocableVariable(label='Urgency')
        public String urgency;
        @InvocableVariable(label='Case Type')
        public String caseType;
    }

    @InvocableMethod(label='Classify Case' description='Returns urgency (High/Medium/Low) and type (Technical/Billing/Access Request/General Inquiry) for the given case text.')
    public static List<ClassificationOutput> classifyCase(List<CaseTextInput> inputs) {
        List<ClassificationOutput> results = new List<ClassificationOutput>();
        for (CaseTextInput i : inputs) {
            String text = (i.caseText == null ? '' : i.caseText).toLowerCase();
            ClassificationOutput out = new ClassificationOutput();
            out.urgency = classifyUrgency(text);
            out.caseType = classifyType(text);
            results.add(out);
        }
        return results;
    }

    private static String classifyUrgency(String text) {
        Set<String> highKeywords = new Set<String>{'down', 'urgent', 'blocked', 'outage', 'cannot access', 'critical', 'asap'};
        Set<String> mediumKeywords = new Set<String>{'issue', 'error', 'not working', 'slow', 'problem'};
        for (String kw : highKeywords) if (text.contains(kw)) return 'High';
        for (String kw : mediumKeywords) if (text.contains(kw)) return 'Medium';
        return 'Low';
    }

    private static String classifyType(String text) {
        if (text.contains('invoice') || text.contains('billing') || text.contains('charge') || text.contains('payment')) return 'Billing';
        if (text.contains('password') || text.contains('login') || text.contains('access') || text.contains('permission')) return 'Access Request';
        if (text.contains('error') || text.contains('bug') || text.contains('not working') || text.contains('down') || text.contains('system')) return 'Technical';
        return 'General Inquiry';
    }
}