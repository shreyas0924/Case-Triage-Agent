public with sharing class DraftFirstResponseAction {

    public class DraftReplyInput {
        @InvocableVariable(required=true label='Subject')
        public String subject;
        @InvocableVariable(required=true label='Case Type')
        public String caseType;
        @InvocableVariable(required=true label='Urgency')
        public String urgency;
    }

    public class DraftReplyOutput {
        @InvocableVariable(label='Draft Reply')
        public String draftReply;
    }

    @InvocableMethod(label='Draft First Response' description='Generates a draft first-response reply based on case subject, type, and urgency.')
    public static List<DraftReplyOutput> draftFirstResponse(List<DraftReplyInput> inputs) {
        List<DraftReplyOutput> results = new List<DraftReplyOutput>();
        for (DraftReplyInput i : inputs) {
            DraftReplyOutput out = new DraftReplyOutput();
            String ack = 'Thank you for reaching out regarding "' + i.subject + '". ';
            String body;
            if (i.urgency == 'High') {
                body = 'We understand this is impacting you significantly and have flagged this case as high priority for immediate review.';
            } else if (i.urgency == 'Medium') {
                body = 'We have logged this ' + i.caseType.toLowerCase() + ' request and a member of our team will review it shortly.';
            } else {
                body = 'We have received your request and will get back to you as soon as possible.';
            }
            out.draftReply = 'Hi,\n\n' + ack + body + '\n\nWe will follow up with next steps shortly.\n\nBest regards,\nSupport Team';
            results.add(out);
        }
        return results;
    }
}