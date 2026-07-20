# Real Estate Property Management System

Salesforce DX implementation of the Junior Salesforce Developer mini-project. The solution manages properties, tenants, lease agreements, vendors, maintenance requests, automated vendor assignment, lease-expiry reminders, and the requested reporting dashboard.

## Implemented requirements

| Requirement | Implementation |
|---|---|
| Property tracking | `Property__c` with address, location, type, furnishing, status, rent, description, tenant and mandatory-image controls |
| Property list and filters | `propertyManager` LWC with server-side 25-record pagination and filters for rent, availability and furnishing status |
| Property creation with images | LWC and Apex transaction create the property and one or more Salesforce Files; creation is rejected when no image is supplied |
| Tenant management | `Tenant__c` object, tab and list view; one tenant can be related to multiple properties |
| Lease-generation task | Record-triggered flow creates a task when a tenant is assigned to a property |
| Lease agreements | `Lease_Agreement__c` object, tab and list view with terms, rent, property, tenant, start date and end date |
| Lease expiry email | Scheduled flow sends an email 30 days before the agreement end date |
| Vendor management | `Vendor__c` object, tab and list view |
| Maintenance requests | `Maintenance_Request__c` with property, vendor, status and description |
| Least-workload assignment | Record-triggered flow calls bulkified Apex to assign the vendor with the lowest active workload |
| Reporting | Reports for expiring leases, maintenance requests by status and property occupancy, combined in a dashboard |
| Unit testing | Apex tests for property search/creation, vendor assignment and automation behavior |

## Design

- Validation rules and record-triggered flows handle declarative business rules.
- Apex is used for server-side pagination, atomic property-and-image creation and concurrency-safe vendor assignment.
- Salesforce Files support multiple property images without requiring a custom image object.
- Permission sets provide user and manager access.

## Project structure

- `force-app/` – deployable Salesforce metadata
- `manifest/` – deployment manifests
- `config/` – scratch-org definition
- `scripts/` – optional demo-data and SOQL utilities
- `docs/` – architecture, deployment, security and testing guidance
- `diagrams/` – Mermaid architecture and data-model diagrams
- `tests/` – test execution guidance

## Deploy to a scratch org

```bash
sf org create scratch --definition-file config/project-scratch-def.json --alias real-estate-dev --duration-days 30 --set-default
sf project deploy start --manifest manifest/package.xml --target-org real-estate-dev --test-level RunLocalTests --wait 30
sf org assign permset --name Real_Estate_Manager --target-org real-estate-dev
sf org open --target-org real-estate-dev
```

Before validating email automation, set Salesforce Deliverability to **All Email**.

## Run tests

```bash
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 20
```

The assessment requires at least 80% Apex coverage. The included tests cover pagination and filtering, mandatory-image validation, property creation, bulk vendor balancing, tie handling and the no-vendor scenario.

## Operational notes

- The LWC limits individual image files to 4.5 MB to stay within synchronous request and heap limits.
- Property pagination uses a server-side keyset cursor rather than `OFFSET`.
- Completed and Cancelled maintenance requests are excluded from active vendor workload.
- The repository includes a screen-recording checklist, but an actual recording must be produced from a deployed Salesforce org.

See `docs/ARCHITECTURE.md`, `docs/DEPLOYMENT.md` and `docs/TEST-PLAN.md` for implementation and validation details.
