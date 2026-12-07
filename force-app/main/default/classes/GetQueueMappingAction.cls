public with sharing class GetQueueMappingAction {

    public class QueueMappingInput {
        @InvocableVariable(required=true label='Case Type')
        public String caseType;
        @InvocableVariable(required=true label='Urgency')
        public String urgency;
    }

    public class QueueMappingOutput {
        @InvocableVariable(label='Recommended Queue Name')
        public String recommendedQueue;
    }

    @InvocableMethod(label='Get Queue Mapping' description='Looks up Queue_Routing_Rule__mdt to decide the target queue for a given case type and urgency.')
    public static List<QueueMappingOutput> getQueueMapping(List<QueueMappingInput> inputs) {
        List<QueueMappingOutput> results = new List<QueueMappingOutput>();

        Map<String, Queue_Routing_Rule__mdt> rules = new Map<String, Queue_Routing_Rule__mdt>();
        for (Queue_Routing_Rule__mdt rule : [
            SELECT Case_Type__c, Urgency__c, Target_Queue_Name__c FROM Queue_Routing_Rule__mdt
        ]) {
            rules.put(rule.Case_Type__c + '|' + rule.Urgency__c, rule);
        }

        for (QueueMappingInput i : inputs) {
            QueueMappingOutput out = new QueueMappingOutput();
            String key = i.caseType + '|' + i.urgency;
            if (rules.containsKey(key)) {
                out.recommendedQueue = rules.get(key).Target_Queue_Name__c;
            } else {
                String fallback = null;
                for (Queue_Routing_Rule__mdt rule : rules.values()) {
                    if (rule.Case_Type__c == i.caseType) {
                        fallback = rule.Target_Queue_Name__c;
                        break;
                    }
                }
                out.recommendedQueue = fallback != null ? fallback : 'General Support Queue';
            }
            results.add(out);
        }
        return results;
    }
}