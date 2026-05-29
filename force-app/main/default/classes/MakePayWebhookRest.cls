@RestResource(urlMapping='/makepay/webhooks/*')
global with sharing class MakePayWebhookRest {
    @HttpPost
    global static void handlePost() {
        RestRequest request = RestContext.request;
        RestResponse response = RestContext.response;
        if (response == null) {
            response = new RestResponse();
            RestContext.response = response;
        }

        String rawBody = request == null || request.requestBody == null ? '' : request.requestBody.toString();
        String signature = request == null ? null : request.headers.get('X-MakePay-Signature');
        String webhookSecret = MakePayConfig.webhookSecret();

        if (String.isBlank(webhookSecret)) {
            writeJson(response, 500, '{"error":"MakePay webhook secret is not configured."}');
            return;
        }

        Boolean verified = MakePayWebhookVerifier.verify(
            rawBody,
            signature,
            webhookSecret,
            MakePayConfig.timestampToleranceSeconds()
        );
        if (!verified) {
            writeJson(response, 401, '{"error":"Invalid MakePay signature."}');
            return;
        }

        Map<String, Object> eventBody = (Map<String, Object>) JSON.deserializeUntyped(rawBody);
        MakePayWebhookProcessor.process(eventBody);
        writeJson(response, 202, '{"received":true}');
    }

    private static void writeJson(RestResponse response, Integer statusCode, String body) {
        response.statusCode = statusCode;
        response.addHeader('Content-Type', 'application/json');
        response.responseBody = Blob.valueOf(body);
    }
}

