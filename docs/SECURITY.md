# Security and Sharing Model

## Organization-wide defaults

All five custom objects declare `Private` sharing. This follows least privilege and prevents cross-team exposure by default. Standard role hierarchy, territories, or criteria-based sharing can be added by the subscriber only when its real organizational model is known; none is invented here.

## Permission sets

- **Real Estate Manager**: full CRUD, View All, and Modify All on the five custom objects; access to tabs and both production Apex services.
- **Real Estate User**: create/read/edit without delete on operational objects; read-only Vendor master data; access remains constrained by sharing. Vendor lookup field edit access is required for the user-mode assignment transaction.

Neither permission set grants access to `Property__c.Image_Confirmed__c`. Standard/API creation therefore fails the image validation rule; only the reviewed atomic service may set the guard after enforcing object/field access and validating image content.

## Application security controls

- Apex classes use `with sharing`.
- Queries use user mode and bind variables.
- Property input is passed through `Security.stripInaccessible` before system insertion of the internal guard field.
- File creation and vendor updates use user-mode DML.
- No credentials, named credentials, remote sites, guest access, or unauthenticated endpoints exist.
- Validation rules protect dates, positive money values, occupancy/tenant consistency, and property-image creation.

## AppExchange review notes

Run Salesforce Code Analyzer and Checkmarx before packaging. Document the intentional system-mode property insert: all user-controlled fields are CRUD/FLS filtered, the sole system-set field is the private image guard, and the subsequent File inserts are user mode in the same transaction.
