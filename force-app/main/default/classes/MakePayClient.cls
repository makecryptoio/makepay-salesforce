global with sharing class MakePayClient {
    private static final String PAYMENT_LINKS_PATH = '/api/partner/v1/makepay/payment-links';

    global class MakePayException extends Exception {}

    global class PaymentLinkRequest {
        global String title;
        global Decimal amount;
        global String amountText;
        global String currencyIsoCode;
        global String returnUrl;
        global String successUrl;
        global String failureUrl;
        global Map<String, Object> metadata;
    }

    global class PaymentLinkResult {
        global Boolean success;
        global String uid;
        global String url;
        global String rawResponse;
        global String error;
    }

    global static PaymentLinkResult createPaymentLink(PaymentLinkRequest paymentRequest) {
        if (paymentRequest == null) {
            throw new MakePayException('Payment link request is required.');
        }

        HttpRequest request = new HttpRequest();
        request.setEndpoint(endpoint());
        request.setMethod('POST');
        request.setHeader('Accept', 'application/json');
        request.setHeader('Content-Type', 'application/json');
        request.setTimeout(20000);
        request.setBody(JSON.serialize(new Map<String, Object>{
            'status' => 'active',
            'sendPaymentRequestEmail' => false,
            'payload' => payloadFrom(paymentRequest)
        }));

        Http http = new Http();
        HttpResponse response = http.send(request);
        PaymentLinkResult result = parseResponse(response);
        if (!result.success) {
            throw new MakePayException(result.error);
        }

        return result;
    }

    private static String endpoint() {
        return 'callout:' + MakePayConfig.namedCredential() + MakePayConfig.basePath() + PAYMENT_LINKS_PATH;
    }

    private static Map<String, Object> payloadFrom(PaymentLinkRequest paymentRequest) {
        Map<String, Object> payload = new Map<String, Object>();
        payload.put('title', String.isBlank(paymentRequest.title) ? 'Salesforce payment' : paymentRequest.title);

        if (paymentRequest.amount != null) {
            payload.put('amount', String.valueOf(paymentRequest.amount));
        } else if (!String.isBlank(paymentRequest.amountText)) {
            payload.put('amount', paymentRequest.amountText);
        }

        payload.put('currency', String.isBlank(paymentRequest.currencyIsoCode) ? 'USD' : paymentRequest.currencyIsoCode);
        putIfPresent(payload, 'returnUrl', paymentRequest.returnUrl);
        putIfPresent(payload, 'successUrl', paymentRequest.successUrl);
        putIfPresent(payload, 'failureUrl', paymentRequest.failureUrl);

        if (paymentRequest.metadata != null && !paymentRequest.metadata.isEmpty()) {
            payload.put('metadata', paymentRequest.metadata);
        }

        return payload;
    }

    private static void putIfPresent(Map<String, Object> target, String key, String value) {
        if (!String.isBlank(value)) {
            target.put(key, value);
        }
    }

    private static PaymentLinkResult parseResponse(HttpResponse response) {
        PaymentLinkResult result = new PaymentLinkResult();
        result.rawResponse = response == null ? '' : response.getBody();

        if (response == null) {
            result.success = false;
            result.error = 'MakePay did not return a response.';
            return result;
        }

        if (response.getStatusCode() < 200 || response.getStatusCode() >= 300) {
            result.success = false;
            result.error = 'MakePay returned HTTP ' + response.getStatusCode() + ': ' + response.getBody();
            return result;
        }

        Map<String, Object> decoded = (Map<String, Object>) JSON.deserializeUntyped(response.getBody());
        Map<String, Object> paymentLink = decoded;
        if (decoded.containsKey('paymentLink') && decoded.get('paymentLink') != null) {
            paymentLink = (Map<String, Object>) decoded.get('paymentLink');
        }

        result.success = true;
        result.uid = firstString(paymentLink, new List<String>{ 'uid', 'id' });
        result.url = firstString(paymentLink, new List<String>{ 'url', 'checkoutUrl', 'paymentUrl' });
        return result;
    }

    private static String firstString(Map<String, Object> source, List<String> keys) {
        for (String key : keys) {
            if (source.containsKey(key) && source.get(key) != null) {
                return String.valueOf(source.get(key));
            }
        }

        return '';
    }
}
