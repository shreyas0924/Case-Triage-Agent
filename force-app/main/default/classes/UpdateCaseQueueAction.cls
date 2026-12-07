public with sharing class UpdateCaseQueueAction {

    public class UpdateQueueInput {
        @InvocableVariable(required=true label='Case Id')
        public Id caseId;
        @InvocableVariable(required=true label='Queue Name')
        public String queueName;
    }

    public class UpdateQueueOutput {
        @InvocableVariable(label='Success')
        public Boolean success;
        @InvocableVariable(label='Message')
        public String message;
    }

    @InvocableMethod(label='Update Case Queue' description='Reassigns a Case to the queue matching the given queue name. Call only after a rep has confirmed the recommended routing.')
    public static List<UpdateQueueOutput> updateCaseQueue(List<UpdateQueueInput> inputs) {
        List<UpdateQueueOutput> results = new List<UpdateQueueOutput>();

        Set<String> queueNames = new Set<String>();
        for (UpdateQueueInput i : inputs) {
            if (i.queueName != null) queueNames.add(i.queueName);
        }

        Map<String, Id> queueIdsByName = new Map<String, Id>();
        for (Group g : [SELECT Id, Name FROM Group WHERE Type = 'Queue' AND Name IN :queueNames]) {
            queueIdsByName.put(g.Name, g.Id);
        }

        List<Case> toUpdate = new List<Case>();
        List<Integer> validIndexes = new List<Integer>();

        for (Integer idx = 0; idx < inputs.size(); idx++) {
            UpdateQueueInput i = inputs[idx];
            Id queueId = queueIdsByName.get(i.queueName);
            if (queueId == null) {
                UpdateQueueOutput out = new UpdateQueueOutput();
                out.success = false;
                out.message = 'No queue found matching name: ' + i.queueName;
                results.add(out);
                continue;
            }
            toUpdate.add(new Case(Id = i.caseId, OwnerId = queueId));
            validIndexes.add(idx);
        }

        if (!toUpdate.isEmpty()) {
            List<Database.SaveResult> saveResults = Database.update(toUpdate, false);
            for (Database.SaveResult sr : saveResults) {
                UpdateQueueOutput out = new UpdateQueueOutput();
                out.success = sr.isSuccess();
                out.message = sr.isSuccess() ? 'Case reassigned successfully.' : sr.getErrors()[0].getMessage();
                results.add(out);
            }
        }

        return results;
    }
}