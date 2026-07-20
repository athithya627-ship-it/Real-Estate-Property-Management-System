Tenant__c tenant = new Tenant__c(Name='Sample Tenant', Phone__c='+1 555 0100', Email__c='tenant@example.com');
insert tenant;
Vendor__c vendor = new Vendor__c(Name='Sample Vendor', Phone__c='+1 555 0200', Email__c='vendor@example.com');
insert vendor;
System.debug('Use the Property Manager app to create a property with at least one image.');
