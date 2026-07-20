# Solution Architecture

## Data model

### Property (`Property__c`)

Required business fields: Property Name (standard Name), Address, City, State, Postal Code, Country, Type, Status, Rent, and Description. Furnishing Status is optional as stated. Tenant is an optional lookup used for the current assignment. `Image_Confirmed__c` is a hidden technical guard required to enforce the mandatory-file rule across standard UI and API creation paths; it is set only inside the atomic creation service.

### Tenant (`Tenant__c`)

Name plus optional Phone Number and Email, exactly as requested. One tenant can be referenced by multiple properties and lease agreements.

### Lease Agreement (`Lease_Agreement__c`)

Auto-number Name, Terms, Agreed Monthly Rent, Start Date, End Date, required Property, and required Tenant. The Tenant relationship is necessary for the reminder recipient and preserves lease history when the property's current tenant later changes.

### Vendor (`Vendor__c`)

Name, Phone Number, and Email. No workload field is stored; workload is derived from Open and In Progress maintenance requests, avoiding stale denormalized data.

### Maintenance Request (`Maintenance_Request__c`)

Auto-number Name, required Property, system-assigned Vendor, required Status, and Description.

## Automation

1. Property Tenant Assignment Task runs after a property first meets `Tenant is not blank`. It creates one standard Task related to the Property. The changed-to-meet-criteria setting prevents duplicate tasks on unrelated edits.
2. Lease Expiry Reminder schedules an email for 30 days before End Date. A Flow text template is used because the recipient email is on a custom Tenant object. A matching reusable Email Template is included for administrator reference.
3. Maintenance Request Auto Assignment runs after create and invokes `VendorWorkloadAssignment`. Candidate vendors are locked, active requests are counted, bulk inputs are balanced in memory, and updates occur once.

## Apex decisions

`PropertySearchController` exists because the assignment explicitly requires server-side pagination and combined filters, and property plus one-or-more Files must commit atomically. It uses bound dynamic SOQL, user-mode queries, CRUD/FLS stripping, keyset pagination, and a fixed page size of 25.

`VendorWorkloadAssignment` exists because Flow cannot safely select and reserve a least-loaded vendor under concurrent transactions. The service is bulkified and uses deterministic locking and tie-breaking.

No triggers, batch classes, queueables, platform events, helper classes, or custom trigger framework are present because the stated requirements do not need them.

## Record types

None. Picklists cover the required categories, and there are no distinct processes, ownership rules, or page layouts that justify record types.

## Scale

- Keyset pagination avoids growing query cost and the 2,000-row OFFSET ceiling.
- No SOQL or DML runs inside loops.
- Vendor workloads are queried once per invocation; updates are batched.
- Flow entry conditions keep automation scoped.
- Salesforce Files provide native versioning, sharing, preview, and multi-file support.
