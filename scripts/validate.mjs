import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';

const root = process.cwd();
const requiredFiles = [
  'README.md',
  'package.json',
  'sfdx-project.json',
  'manifest/package.xml',
  'docs/SETUP.md',
  'docs/ROADMAP.md',
  'docs/REPOSITORY_PROTECTION.md',
  'SECURITY.md',
  'CONTRIBUTING.md',
  'LICENSE',
  '.github/workflows/validate.yml',
  '.github/dependabot.yml',
  'force-app/main/default/classes/MakePayClient.cls',
  'force-app/main/default/classes/MakePayClientTest.cls',
  'force-app/main/default/classes/MakePayConfig.cls',
  'force-app/main/default/classes/MakePayCreatePaymentLinkAction.cls',
  'force-app/main/default/classes/MakePayWebhookProcessor.cls',
  'force-app/main/default/classes/MakePayWebhookRest.cls',
  'force-app/main/default/classes/MakePayWebhookVerifier.cls',
  'force-app/main/default/objects/MakePay_Settings__mdt/MakePay_Settings__mdt.object-meta.xml',
  'force-app/main/default/customMetadata/MakePay_Settings.Default.md-meta.xml',
  'force-app/main/default/permissionsets/MakePay_Integration_User.permissionset-meta.xml',
];

const forbidden = [
  new RegExp('Jo' + 'zef', 'i'),
  new RegExp('orange' + 'btc', 'i'),
  new RegExp('vcp' + '_[A-Za-z0-9]+'),
  new RegExp('sbp' + '_[A-Za-z0-9]+'),
  new RegExp('Payments' + '2025'),
];

function fail(message) {
  console.error(`validate: ${message}`);
  process.exitCode = 1;
}

function walk(dir) {
  const entries = [];
  for (const name of readdirSync(dir)) {
    if (['.git', 'node_modules', '.sf', '.sfdx'].includes(name)) {
      continue;
    }

    const path = join(dir, name);
    const stat = statSync(path);
    if (stat.isDirectory()) {
      entries.push(...walk(path));
    } else {
      entries.push(path);
    }
  }
  return entries;
}

for (const file of requiredFiles) {
  if (!existsSync(join(root, file))) {
    fail(`missing ${file}`);
  }
}

const pkg = JSON.parse(readFileSync(join(root, 'package.json'), 'utf8'));
if (pkg.name !== '@makepay/salesforce') {
  fail('unexpected package name');
}

const sfdx = JSON.parse(readFileSync(join(root, 'sfdx-project.json'), 'utf8'));
if (sfdx.sourceApiVersion !== '61.0') {
  fail('unexpected Salesforce API version');
}

const apexFiles = walk(join(root, 'force-app/main/default/classes')).filter((file) => file.endsWith('.cls'));
for (const cls of apexFiles) {
  const meta = `${cls}-meta.xml`;
  if (!existsSync(meta)) {
    fail(`missing metadata for ${relative(root, cls)}`);
  }
}

const client = readFileSync(join(root, 'force-app/main/default/classes/MakePayClient.cls'), 'utf8');
for (const expected of ['callout:', '/api/partner/v1/makepay/payment-links', 'JSON.serialize', 'HttpRequest']) {
  if (!client.includes(expected)) {
    fail(`MakePayClient.cls missing ${expected}`);
  }
}

const action = readFileSync(join(root, 'force-app/main/default/classes/MakePayCreatePaymentLinkAction.cls'), 'utf8');
for (const expected of ['@InvocableMethod', 'callout=true', 'Opportunity', 'Create MakePay Payment Link']) {
  if (!action.includes(expected)) {
    fail(`MakePayCreatePaymentLinkAction.cls missing ${expected}`);
  }
}

const webhook = readFileSync(join(root, 'force-app/main/default/classes/MakePayWebhookRest.cls'), 'utf8');
for (const expected of ['@RestResource', '@HttpPost', 'X-MakePay-Signature', 'MakePayWebhookVerifier.verify']) {
  if (!webhook.includes(expected)) {
    fail(`MakePayWebhookRest.cls missing ${expected}`);
  }
}

const verifier = readFileSync(join(root, 'force-app/main/default/classes/MakePayWebhookVerifier.cls'), 'utf8');
for (const expected of ['Crypto.generateMac', 'HmacSHA256', 'signedPayload', 'constantTimeEquals']) {
  if (!verifier.includes(expected)) {
    fail(`MakePayWebhookVerifier.cls missing ${expected}`);
  }
}

const setup = readFileSync(join(root, 'docs/SETUP.md'), 'utf8');
for (const expected of ['Named Credential', 'X-MakeCrypto-Key-Id', 'X-MakeCrypto-Key-Secret', 'Webhook Secret']) {
  if (!setup.includes(expected)) {
    fail(`SETUP.md missing ${expected}`);
  }
}

for (const path of walk(root)) {
  const rel = relative(root, path);
  const content = readFileSync(path, 'utf8');
  for (const pattern of forbidden) {
    if (pattern.test(content)) {
      fail(`${rel} contains forbidden pattern ${pattern}`);
    }
  }
}

if (process.exitCode) {
  process.exit();
}

console.log('validate: Salesforce package metadata and safety checks passed');
