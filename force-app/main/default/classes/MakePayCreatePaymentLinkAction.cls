global with sharing class MakePayCreatePaymentLinkAction {
    global class Request {
        @InvocableVariable(label='Opportunity ID')
        global Id opportunityId;

        @InvocableVariable(label='Title')
        global String title;

        @InvocableVariable(label='Amount')
        global Decimal amount;

        @InvocableVariable(label='Currency ISO Code')
        global String currencyIsoCode;

        @InvocableVariable(label='Return URL')
        global String returnUrl;

        @InvocableVariable(label='Success URL')
        global String successUrl;

        @InvocableVariable(label='Failure URL')
        global String failureUrl;
    }

    global class Response {
        @InvocableVariable(label='Success')
        global Boolean success;

        @InvocableVariable(label='MakePay Payment Link UID')
        global String uid;

        @InvocableVariable(label='MakePay Payment Link URL')
        global String url;

        @InvocableVariable(label='Raw MakePay Response')
        global String rawResponse;

        @InvocableVariable(label='Error')
        global String error;
    }

    @InvocableMethod(
        label='Create MakePay Payment Link'
        description='Creates a hosted MakePay payment link from Salesforce Flow.'
        callout=true
    )
    global static List<Response> createPaymentLinks(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null || requests.isEmpty()) {
            return responses;
        }

        Map<Id, Opportunity> opportunities = loadOpportunities(requests);

        for (Request item : requests) {
            Response response = new Response();
            try {
                MakePayClient.PaymentLinkRequest makePayRequest = toMakePayRequest(item, opportunities);
                MakePayClient.PaymentLinkResult makePayResult = MakePayClient.createPaymentLink(makePayRequest);
                response.success = true;
                response.uid = makePayResult.uid;
                response.url = makePayResult.url;
                response.rawResponse = makePayResult.rawResponse;
            } catch (Exception ex) {
                response.success = false;
                response.error = ex.getMessage();
            }
            responses.add(response);
        }

        return responses;
    }

    private static Map<Id, Opportunity> loadOpportunities(List<Request> requests) {
        Set<Id> opportunityIds = new Set<Id>();
        for (Request item : requests) {
            if (item != null && item.opportunityId != null) {
                opportunityIds.add(item.opportunityId);
            }
        }

        if (opportunityIds.isEmpty()) {
            return new Map<Id, Opportunity>();
        }

        return new Map<Id, Opportunity>([
            SELECT Id, Name, Amount
            FROM Opportunity
            WHERE Id IN :opportunityIds
        ]);
    }

    private static MakePayClient.PaymentLinkRequest toMakePayRequest(
        Request item,
        Map<Id, Opportunity> opportunities
    ) {
        Opportunity opportunity = item == null ? null : opportunities.get(item.opportunityId);
        MakePayClient.PaymentLinkRequest request = new MakePayClient.PaymentLinkRequest();
        request.title = firstNonBlank(item == null ? null : item.title, opportunity == null ? null : opportunity.Name);
        request.amount = item == null || item.amount == null ? (opportunity == null ? null : opportunity.Amount) : item.amount;
        request.currencyIsoCode = firstNonBlank(item == null ? null : item.currencyIsoCode, 'USD');
        request.returnUrl = item == null ? null : item.returnUrl;
        request.successUrl = item == null ? null : item.successUrl;
        request.failureUrl = item == null ? null : item.failureUrl;
        request.metadata = new Map<String, Object>{ 'source' => 'salesforce' };

        if (item != null && item.opportunityId != null) {
            request.metadata.put('opportunityId', String.valueOf(item.opportunityId));
        }

        return request;
    }

    private static String firstNonBlank(String preferred, String fallback) {
        return String.isBlank(preferred) ? fallback : preferred;
    }
}
