<<<<<<< HEAD
<<<<<<< Updated upstream
=======
<<<<<<< HEAD
# Real-Estate-Property-Management-System
=======
>>>>>>> Stashed changes
# Real Estate Property Management

Production-oriented Salesforce DX implementation of the junior developer recruitment assessment. The solution manages properties, tenants, lease agreements, vendors, maintenance requests, automated work assignment, lease reminders, and the requested analytics.

## Architecture principles

- Declarative first: validation rules and record-triggered flows own business automation.
- Apex only where required: keyset server pagination/atomic image creation and concurrency-safe least-workload vendor selection.
- No triggers or trigger framework: none are necessary.
- No record types: the requirements do not define divergent processes or page layouts.
- Private sharing and permission-set-based access.
- Salesforce Files store multiple property images; no custom image object exists.

## Functional map

| Requirement | Implementation |
|---|---|
| Property list, filters, 25 rows per page | `propertyManager` LWC + keyset-paginated Apex |
| Property create with mandatory images | Atomic Apex transaction creates `Property__c` and Salesforce Files; internal guard blocks other creation paths |
| Tenant list | `Tenant__c` tab and All Tenants list view |
| Task on tenant assignment | `Property Tenant Assignment Task` record-triggered Flow |
| Lease list/create | `Lease_Agreement__c` tab and list view |
| Reminder 30 days before end | Scheduled path in `Lease Expiry Reminder` Flow |
| Least-workload vendor assignment | Maintenance after-save Flow calling one bulkified invocable Apex service |
| Dashboard | Three source reports and Property Management Overview dashboard |

## Quick start

```bash
sf org create scratch --definition-file config/project-scratch-def.json --alias real-estate-dev --duration-days 30 --set-default
sf project deploy start --manifest manifest/package.xml --target-org real-estate-dev --test-level RunLocalTests --wait 30
sf org assign permset --name Real_Estate_Manager --target-org real-estate-dev
sf org open --target-org real-estate-dev
```

Before production deployment, configure Deliverability to **All Email**, verify the default workflow user, and run the acceptance cases in `docs/TEST-PLAN.md`.

## Repository

- `force-app/` deployable metadata
- `manifest/` deployment manifest
- `config/` scratch-org definition
- `scripts/` sample SOQL and safe demo data
- `docs/` architecture, security, deployment, testing, and interview notes
- `diagrams/` source-controlled Mermaid diagrams
- `data/` data-loading guidance
- `tests/` test execution guidance

## Tests

```bash
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 20
```

The Apex tests cover pagination boundaries, filters, atomic file creation, missing-image rejection, bulk balancing, tie handling, and the no-vendor path. The deployment gate is at least 80% coverage; production target is 90% or higher for the two services.

## GitHub initialization

```bash
git init
git add .
git commit -m "Deployment Ready"
git branch -M main
git remote add origin https://github.com/<username>/real-estate-property-management.git
git push -u origin main
```

Recommended commit sequence: `Initial Project Setup`, `Create Property Object`, `Create Tenant Object`, `Implement Property Flow`, `Implement Lease Automation`, `Implement Vendor Assignment`, `Add Email Automation`, `Create Reports`, `Write Test Classes`, `Deployment Ready`.

## Limits and operational notes

- Property images are restricted to 4.5 MB each to keep the synchronous base64 transaction under platform request and heap limits. For larger images, use Salesforce Files after client-side compression or a production-approved external file service.
- Keyset pagination remains efficient beyond the Salesforce `OFFSET 2000` ceiling. Previous-page cursors are held in the browser session.
- The vendor service locks candidate vendor rows and deterministically resolves ties. Completed and Cancelled requests do not count as active workload.
- The assessment also requests a screen recording. A repeatable recording script is provided in `docs/SCREEN-RECORDING-SCRIPT.md`; recording requires a deployed org and is intentionally not fabricated in the repository.

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for the full handoff.
<<<<<<< Updated upstream
=======
>>>>>>> 0ef81f0 (Latest updates)
>>>>>>> Stashed changes
=======
# Real-Estate-Property-Management-System
>>>>>>> d597f7b6555a53f596392026375eb83b1e504649
