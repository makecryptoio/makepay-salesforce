global with sharing class MakePayConfig {
    global static final String DEFAULT_NAMED_CREDENTIAL = 'MakePay_API';
    global static final String DEFAULT_BASE_PATH = '';
    global static final Integer DEFAULT_TIMESTAMP_TOLERANCE_SECONDS = 300;

    @TestVisible
    static String webhookSecretOverride;

    global static String namedCredential() {
        MakePay_Settings__mdt settings = settingsRecord();
        if (settings != null && !String.isBlank(settings.Named_Credential__c)) {
            return settings.Named_Credential__c.trim();
        }

        return DEFAULT_NAMED_CREDENTIAL;
    }

    global static String basePath() {
        MakePay_Settings__mdt settings = settingsRecord();
        if (settings != null && !String.isBlank(settings.Base_Path__c)) {
            String value = settings.Base_Path__c.trim();
            return value.startsWith('/') ? value : '/' + value;
        }

        return DEFAULT_BASE_PATH;
    }

    global static String webhookSecret() {
        if (Test.isRunningTest() && webhookSecretOverride != null) {
            return webhookSecretOverride;
        }

        MakePay_Settings__mdt settings = settingsRecord();
        if (settings != null && !String.isBlank(settings.Webhook_Secret__c)) {
            return settings.Webhook_Secret__c;
        }

        return null;
    }

    global static Integer timestampToleranceSeconds() {
        MakePay_Settings__mdt settings = settingsRecord();
        if (settings != null && settings.Timestamp_Tolerance_Seconds__c != null) {
            return settings.Timestamp_Tolerance_Seconds__c.intValue();
        }

        return DEFAULT_TIMESTAMP_TOLERANCE_SECONDS;
    }

    private static MakePay_Settings__mdt settingsRecord() {
        return MakePay_Settings__mdt.getInstance('Default');
    }
}
