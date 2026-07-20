# Deployment Guide

## Prerequisites

- Enterprise, Unlimited, Developer, or scratch org with Lightning Experience and Salesforce Files.
- Salesforce CLI authenticated to the target org.
- Deployment user with Modify All Data for metadata deployment.
- Email Deliverability set appropriately in non-production testing.

## Validate and deploy

```bash
sf project deploy validate --manifest manifest/package.xml --target-org <alias> --test-level RunLocalTests --wait 30
sf project deploy start --manifest manifest/package.xml --target-org <alias> --test-level RunLocalTests --wait 30
sf apex run test --test-level RunLocalTests --code-coverage --target-org <alias> --wait 20
```

If deploying reports and dashboards to a highly customized org, deploy the report folder/reports before the dashboard so report-type availability can be confirmed.

## Post-deployment

1. Assign `Real_Estate_Manager` to administrators/property managers and `Real_Estate_User` to operators.
2. Open the Real Estate Property Management app.
3. Create at least one Vendor before raising a maintenance request.
4. Confirm org-wide email address and Deliverability settings.
5. Confirm the Default Workflow User is active for scheduled paths.
6. Run every acceptance scenario in `TEST-PLAN.md`.
7. Refresh the Property Management Overview dashboard.

## Rollback

Use the previous source tag as the deployment authority. For metadata removal, create and review a destructive-changes manifest; do not delete business data automatically. Export custom-object data before any destructive schema change.

## Production cutover

Validate in a full/partial sandbox, obtain UAT sign-off, deploy during a controlled window, assign permission sets, smoke-test property creation/files and vendor automation, verify a scheduled reminder interview, and capture the deployment/test reports for audit evidence.
