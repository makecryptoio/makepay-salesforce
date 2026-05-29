@IsTest
private class MakePayClientTest {
    private class SuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            System.assertEquals('POST', request.getMethod());
            System.assert(request.getEndpoint().contains('/api/partner/v1/makepay/payment-links'));
            System.assertEquals('application/json', request.getHeader('Content-Type'));

            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setBody('{"paymentLink":{"uid":"plink_test","url":"https://pay.example/plink_test"}}');
            return response;
        }
    }

    @IsTest
    static void createsPaymentLink() {
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        MakePayClient.PaymentLinkRequest request = new MakePayClient.PaymentLinkRequest();
        request.title = 'Test payment';
        request.amount = 25.50;
        request.currencyIsoCode = 'USD';
        request.returnUrl = 'https://example.com/return';
        request.metadata = new Map<String, Object>{ 'source' => 'salesforce-test' };

        Test.startTest();
        MakePayClient.PaymentLinkResult result = MakePayClient.createPaymentLink(request);
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertEquals('plink_test', result.uid);
        System.assertEquals('https://pay.example/plink_test', result.url);
    }

    @IsTest
    static void verifiesWebhookSignature() {
        String rawBody = '{"type":"payment.succeeded"}';
        Long timestamp = DateTime.now().getTime() / 1000;
        String signedPayload = String.valueOf(timestamp) + '.' + rawBody;
        String signature = EncodingUtil.convertToHex(
            Crypto.generateMac('HmacSHA256', Blob.valueOf(signedPayload), Blob.valueOf('whsec_test'))
        );

        System.assertEquals(
            true,
            MakePayWebhookVerifier.verify(rawBody, 't=' + timestamp + ',v1=' + signature, 'whsec_test')
        );
        System.assertEquals(
            false,
            MakePayWebhookVerifier.verify(rawBody, 't=' + timestamp + ',v1=' + signature, 'wrong_secret')
        );
    }

    @IsTest
    static void acceptsSignedRestWebhook() {
        MakePayConfig.webhookSecretOverride = 'whsec_test';

        String rawBody = '{"type":"payment.succeeded"}';
        Long timestamp = DateTime.now().getTime() / 1000;
        String signedPayload = String.valueOf(timestamp) + '.' + rawBody;
        String signature = EncodingUtil.convertToHex(
            Crypto.generateMac('HmacSHA256', Blob.valueOf(signedPayload), Blob.valueOf('whsec_test'))
        );

        RestRequest request = new RestRequest();
        request.requestUri = '/services/apexrest/makepay/webhooks/';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf(rawBody);
        request.addHeader('X-MakePay-Signature', 't=' + timestamp + ',v1=' + signature);
        RestContext.request = request;
        RestContext.response = new RestResponse();

        MakePayWebhookRest.handlePost();

        System.assertEquals(202, RestContext.response.statusCode);
    }

    @IsTest
    static void flowActionReturnsResult() {
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        MakePayCreatePaymentLinkAction.Request request = new MakePayCreatePaymentLinkAction.Request();
        request.title = 'Flow payment';
        request.amount = 10;
        request.currencyIsoCode = 'USD';

        Test.startTest();
        List<MakePayCreatePaymentLinkAction.Response> responses =
            MakePayCreatePaymentLinkAction.createPaymentLinks(new List<MakePayCreatePaymentLinkAction.Request>{ request });
        Test.stopTest();

        System.assertEquals(1, responses.size());
        System.assertEquals(true, responses[0].success);
        System.assertEquals('plink_test', responses[0].uid);
    }
}

