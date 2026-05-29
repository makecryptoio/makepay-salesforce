# Setup

## 1. Deploy Metadata

Deploy the source to a sandbox or scratch org:

```bash
sf project deploy start --source-dir force-app
```

Run tests:

```bash
sf apex run test --test-level RunLocalTests --code-coverage
```

## 2. Create Named Credential

Create an External Credential and Named Credential for MakePay.

Use:

- Named Credential API name: `MakePay_API`
- URL: `https://www.makecrypto.io`
- Authentication protocol: custom, with custom headers

Custom headers:

- `X-MakeCrypto-Key-Id`: MakePay key ID
- `X-MakeCrypto-Key-Secret`: MakePay key secret

Salesforce stores these values in credential records instead of Apex source.
Grant the integration user access to the External Credential principal.

## 3. Configure Webhook Secret

Update the `Default` record for `MakePay Settings` with:

- `Named Credential`: `MakePay_API`
- `Webhook Secret`: the MakePay webhook signing secret
- `Timestamp Tolerance Seconds`: `300`

For managed packaging, keep this metadata protected. For internal deployments,
use the most restrictive setup process available in the org.

## 4. Add Flow Action

Add Apex action `Create MakePay Payment Link` to a Flow and pass either:

- Opportunity ID, plus optional return URL and currency.
- Explicit title, amount, currency, return URL, success URL, and failure URL.

Persist the returned URL and UID in fields owned by your Salesforce org.

## 5. Configure MakePay Webhook

Create a MakePay webhook target:

```text
https://your-domain.my.salesforce.com/services/apexrest/makepay/webhooks/
```

The endpoint verifies `X-MakePay-Signature` before calling
`MakePayWebhookProcessor.process`.

