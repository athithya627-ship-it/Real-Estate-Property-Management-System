/*
 * Real Estate Property Management demo data
 *
 * Run from the repository root:
 * sf apex run --file scripts/apex/demo-data.apex --target-org <org-alias>
 *
 * The script uses unique DEMO prefixes and can be run repeatedly. Existing
 * demo records are removed first. Do not run this in a production org.
 */

String demoPrefix = 'DEMO - ';

// Remove prior demo records in child-to-parent order.
List<Maintenance_Request__c> oldRequests = [
    SELECT Id FROM Maintenance_Request__c
    WHERE Property__r.Name LIKE :demoPrefix + '%'
];
if (!oldRequests.isEmpty()) delete oldRequests;

List<Lease_Agreement__c> oldLeases = [
    SELECT Id FROM Lease_Agreement__c
    WHERE Property__r.Name LIKE :demoPrefix + '%'
];
if (!oldLeases.isEmpty()) delete oldLeases;

List<Property__c> oldProperties = [
    SELECT Id FROM Property__c WHERE Name LIKE :demoPrefix + '%'
];
if (!oldProperties.isEmpty()) delete oldProperties;

List<Tenant__c> oldTenants = [
    SELECT Id FROM Tenant__c WHERE Email__c LIKE 'demo.%@example.com'
];
if (!oldTenants.isEmpty()) delete oldTenants;

List<Vendor__c> oldVendors = [
    SELECT Id FROM Vendor__c WHERE Email__c LIKE 'demo.vendor.%@example.com'
];
if (!oldVendors.isEmpty()) delete oldVendors;

// Tenants
List<Tenant__c> tenants = new List<Tenant__c>{
    new Tenant__c(Name='Arun Kumar', Phone__c='+91 90000 10001', Email__c='demo.arun@example.com'),
    new Tenant__c(Name='Divya Priya', Phone__c='+91 90000 10002', Email__c='demo.divya@example.com'),
    new Tenant__c(Name='Mohammed Irfan', Phone__c='+91 90000 10003', Email__c='demo.irfan@example.com')
};
insert tenants;

// Vendors. Maintenance-request automation should select the least-loaded vendor.
List<Vendor__c> vendors = new List<Vendor__c>{
    new Vendor__c(Name='QuickFix Electricals', Phone__c='+91 90000 20001', Email__c='demo.vendor.electrical@example.com'),
    new Vendor__c(Name='AquaCare Plumbing', Phone__c='+91 90000 20002', Email__c='demo.vendor.plumbing@example.com'),
    new Vendor__c(Name='HomeShield Services', Phone__c='+91 90000 20003', Email__c='demo.vendor.general@example.com')
};
insert vendors;

// A valid 1x1 PNG used only to satisfy the mandatory-image requirement.
String tinyPngBase64 = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Y9ZQmcAAAAASUVORK5CYII=';

List<Map<String, Object>> propertyDefinitions = new List<Map<String, Object>>{
    new Map<String, Object>{
        'name' => demoPrefix + 'Anna Nagar Apartment', 'address' => '12 Second Avenue',
        'city' => 'Chennai', 'state' => 'Tamil Nadu', 'postalCode' => '600040',
        'country' => 'India', 'propertyType' => 'Residential',
        'furnishingStatus' => 'Furnished', 'status' => 'Occupied',
        'rent' => 28000, 'description' => 'Two-bedroom furnished apartment near metro and shopping.',
        'tenantIndex' => 0
    },
    new Map<String, Object>{
        'name' => demoPrefix + 'OMR Tech Office', 'address' => '45 Rajiv Gandhi Salai',
        'city' => 'Chennai', 'state' => 'Tamil Nadu', 'postalCode' => '600096',
        'country' => 'India', 'propertyType' => 'Commercial',
        'furnishingStatus' => 'Semi-Furnished', 'status' => 'Available',
        'rent' => 75000, 'description' => 'Commercial office space with meeting rooms and parking.',
        'tenantIndex' => null
    },
    new Map<String, Object>{
        'name' => demoPrefix + 'Velachery Villa', 'address' => '8 Lake View Road',
        'city' => 'Chennai', 'state' => 'Tamil Nadu', 'postalCode' => '600042',
        'country' => 'India', 'propertyType' => 'Residential',
        'furnishingStatus' => 'Unfurnished', 'status' => 'Occupied',
        'rent' => 42000, 'description' => 'Independent three-bedroom villa with covered parking.',
        'tenantIndex' => 1
    },
    new Map<String, Object>{
        'name' => demoPrefix + 'T Nagar Studio', 'address' => '21 North Usman Road',
        'city' => 'Chennai', 'state' => 'Tamil Nadu', 'postalCode' => '600017',
        'country' => 'India', 'propertyType' => 'Residential',
        'furnishingStatus' => 'Semi-Furnished', 'status' => 'Available',
        'rent' => 18000, 'description' => 'Compact studio suitable for a single working professional.',
        'tenantIndex' => null
    }
};

List<Property__c> properties = new List<Property__c>();
for (Map<String, Object> definition : propertyDefinitions) {
    PropertySearchController.PropertyInput input = new PropertySearchController.PropertyInput();
    input.name = (String)definition.get('name');
    input.address = (String)definition.get('address');
    input.city = (String)definition.get('city');
    input.state = (String)definition.get('state');
    input.postalCode = (String)definition.get('postalCode');
    input.country = (String)definition.get('country');
    input.propertyType = (String)definition.get('propertyType');
    input.furnishingStatus = (String)definition.get('furnishingStatus');
    input.status = (String)definition.get('status');
    input.rent = Decimal.valueOf(String.valueOf(definition.get('rent')));
    input.description = (String)definition.get('description');

    PropertySearchController.ImageInput image = new PropertySearchController.ImageInput();
    image.fileName = 'demo-property.png';
    image.contentType = 'image/png';
    image.base64Data = tinyPngBase64;

    Id propertyId = PropertySearchController.createPropertyWithImages(
        input,
        new List<PropertySearchController.ImageInput>{ image }
    );
    properties.add(new Property__c(Id=propertyId));
}

// Assign tenants after image-backed property creation. This also exercises the
// record-triggered task automation for occupied properties.
properties[0].Tenant__c = tenants[0].Id;
properties[2].Tenant__c = tenants[1].Id;
update new List<Property__c>{ properties[0], properties[2] };

// Lease agreements: one expiring within 30 days, one later, and one historical.
Date today = Date.today();
List<Lease_Agreement__c> leases = new List<Lease_Agreement__c>{
    new Lease_Agreement__c(
        Property__c=properties[0].Id, Tenant__c=tenants[0].Id,
        Terms__c='12-month residential lease; rent due by the fifth of each month.',
        Agreed_Monthly_Rent__c=28000, Start_Date__c=today.addMonths(-11), End_Date__c=today.addDays(25)
    ),
    new Lease_Agreement__c(
        Property__c=properties[2].Id, Tenant__c=tenants[1].Id,
        Terms__c='Residential lease with tenant responsible for electricity charges.',
        Agreed_Monthly_Rent__c=42000, Start_Date__c=today.addMonths(-3), End_Date__c=today.addMonths(9)
    ),
    new Lease_Agreement__c(
        Property__c=properties[3].Id, Tenant__c=tenants[2].Id,
        Terms__c='Completed short-term lease retained for reporting demonstration.',
        Agreed_Monthly_Rent__c=17500, Start_Date__c=today.addMonths(-8), End_Date__c=today.addMonths(-2)
    )
};
insert leases;

// Maintenance requests. Vendor is intentionally omitted so the least-workload
// assignment automation can populate it.
List<Maintenance_Request__c> requests = new List<Maintenance_Request__c>{
    new Maintenance_Request__c(Property__c=properties[0].Id, Status__c='Open', Description__c='Bedroom ceiling fan is not working.'),
    new Maintenance_Request__c(Property__c=properties[2].Id, Status__c='In Progress', Description__c='Kitchen sink has a slow water leak.'),
    new Maintenance_Request__c(Property__c=properties[0].Id, Status__c='Completed', Description__c='Living-room light fixture replacement completed.'),
    new Maintenance_Request__c(Property__c=properties[3].Id, Status__c='Cancelled', Description__c='Painting request cancelled after inspection.'),
    new Maintenance_Request__c(Property__c=properties[2].Id, Status__c='Open', Description__c='Front gate lock requires repair.')
};
insert requests;

System.debug(LoggingLevel.INFO,
    'Demo data created: ' + properties.size() + ' properties, ' + tenants.size() +
    ' tenants, ' + vendors.size() + ' vendors, ' + leases.size() +
    ' lease agreements and ' + requests.size() + ' maintenance requests.'
);
