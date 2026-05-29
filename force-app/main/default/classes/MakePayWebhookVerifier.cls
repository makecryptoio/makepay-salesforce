global with sharing class MakePayWebhookVerifier {
    global static Boolean verify(String rawBody, String signatureHeader, String secret) {
        return verify(rawBody, signatureHeader, secret, MakePayConfig.DEFAULT_TIMESTAMP_TOLERANCE_SECONDS);
    }

    global static Boolean verify(String rawBody, String signatureHeader, String secret, Integer toleranceSeconds) {
        if (String.isBlank(rawBody) || String.isBlank(signatureHeader) || String.isBlank(secret)) {
            return false;
        }

        Map<String, String> parts = parseHeader(signatureHeader);
        if (!parts.containsKey('t') || !parts.containsKey('v1')) {
            return false;
        }

        Long timestamp;
        try {
            timestamp = Long.valueOf(parts.get('t'));
        } catch (Exception ex) {
            return false;
        }

        Long nowSeconds = DateTime.now().getTime() / 1000;
        Long delta = nowSeconds > timestamp ? nowSeconds - timestamp : timestamp - nowSeconds;
        if (delta > toleranceSeconds) {
            return false;
        }

        String timestampText = String.valueOf(timestamp);
        String signedPayload = timestampText + '.' + rawBody;
        String expected = EncodingUtil.convertToHex(
            Crypto.generateMac('HmacSHA256', Blob.valueOf(signedPayload), Blob.valueOf(secret))
        ).toLowerCase();

        return constantTimeEquals(expected, parts.get('v1').toLowerCase());
    }

    private static Map<String, String> parseHeader(String signatureHeader) {
        Map<String, String> parts = new Map<String, String>();
        for (String part : signatureHeader.split(',')) {
            Integer separator = part.indexOf('=');
            if (separator <= 0) {
                continue;
            }

            String key = part.substring(0, separator).trim();
            String value = part.substring(separator + 1).trim();
            if (!String.isBlank(key) && !String.isBlank(value)) {
                parts.put(key, value);
            }
        }

        return parts;
    }

    private static Boolean constantTimeEquals(String expected, String actual) {
        if (expected == null || actual == null || expected.length() != actual.length()) {
            return false;
        }

        Integer diff = 0;
        for (Integer i = 0; i < expected.length(); i++) {
            if (expected.substring(i, i + 1) != actual.substring(i, i + 1)) {
                diff++;
            }
        }

        return diff == 0;
    }
}

