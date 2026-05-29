# Contributing

Thanks for helping improve the MakePay Salesforce package.

## Development

```bash
npm run validate
```

If you have Salesforce CLI available, you can also deploy the metadata to a
scratch org or sandbox:

```bash
sf project deploy start --source-dir force-app
sf apex run test --test-level RunLocalTests --code-coverage
```

## Pull Requests

- Keep credentials, tokens, org-specific URLs, and webhook secrets out of git.
- Add Apex tests or validation checks for behavior changes.
- Keep the public API stable unless the changelog calls out the migration.

