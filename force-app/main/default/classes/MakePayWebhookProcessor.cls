global with sharing class MakePayWebhookProcessor {
    global static void process(Map<String, Object> eventBody) {
        String eventType = 'unknown';
        if (eventBody != null && eventBody.containsKey('type') && eventBody.get('type') != null) {
            eventType = String.valueOf(eventBody.get('type'));
        }

        System.debug(LoggingLevel.INFO, 'MakePay webhook accepted: ' + eventType);
    }
}

