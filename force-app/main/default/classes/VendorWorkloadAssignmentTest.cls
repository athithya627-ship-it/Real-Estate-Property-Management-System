@IsTest
private class VendorWorkloadAssignmentTest {
    @IsTest
    static void assignsLeastLoadedVendorAndBalancesBulkRequests() {
        User appUser = createManagerUser('balance');
        System.runAs(appUser) {
        List<Vendor__c> vendors = new List<Vendor__c>{new Vendor__c(Name='Vendor A'), new Vendor__c(Name='Vendor B')};
        insert vendors;
        Property__c propertyRecord = new Property__c(Name='Test Property', Address__c='1 Main', City__c='Chennai',
            State__c='Tamil Nadu', Postal_Code__c='600001', Country__c='India', Type__c='Residential',
            Status__c='Available', Rent__c=10000, Description__c='Test', Image_Confirmed__c=true);
        insert propertyRecord;
        insert new Maintenance_Request__c(Property__c=propertyRecord.Id, Vendor__c=vendors[0].Id, Status__c='Open');
        List<Maintenance_Request__c> requests = new List<Maintenance_Request__c>{
            new Maintenance_Request__c(Property__c=propertyRecord.Id, Status__c='Open'),
            new Maintenance_Request__c(Property__c=propertyRecord.Id, Status__c='Open')
        };
        insert requests;
        List<VendorWorkloadAssignment.RequestInput> inputs = new List<VendorWorkloadAssignment.RequestInput>();
        for (Maintenance_Request__c requestRecord : requests) {
            VendorWorkloadAssignment.RequestInput input = new VendorWorkloadAssignment.RequestInput();
            input.maintenanceRequestId=requestRecord.Id; inputs.add(input);
        }
        Test.startTest(); VendorWorkloadAssignment.assign(inputs); Test.stopTest();
        Map<Id, Integer> counts = new Map<Id, Integer>{vendors[0].Id=>0, vendors[1].Id=>0};
        for (Maintenance_Request__c requestRecord : [SELECT Vendor__c FROM Maintenance_Request__c WHERE Id IN :requests]) {
            System.assertNotEquals(null, requestRecord.Vendor__c);
            counts.put(requestRecord.Vendor__c, counts.get(requestRecord.Vendor__c) + 1);
        }
        System.assertEquals(1, counts.get(vendors[0].Id));
        System.assertEquals(1, counts.get(vendors[1].Id));
        }
    }

    @IsTest
    static void handlesNoVendorsAndNoInputs() {
        User appUser = createManagerUser('novendor');
        System.runAs(appUser) {
        Property__c propertyRecord = new Property__c(Name='No Vendor Property', Address__c='1 Main', City__c='Chennai',
            State__c='Tamil Nadu', Postal_Code__c='600001', Country__c='India', Type__c='Residential',
            Status__c='Available', Rent__c=10000, Description__c='Test', Image_Confirmed__c=true);
        insert propertyRecord;
        Maintenance_Request__c requestRecord = new Maintenance_Request__c(Property__c=propertyRecord.Id, Status__c='Open');
        insert requestRecord;
        VendorWorkloadAssignment.RequestInput input = new VendorWorkloadAssignment.RequestInput();
        input.maintenanceRequestId=requestRecord.Id;
        Test.startTest();
        VendorWorkloadAssignment.assign(new List<VendorWorkloadAssignment.RequestInput>());
        VendorWorkloadAssignment.assign(new List<VendorWorkloadAssignment.RequestInput>{input});
        Test.stopTest();
        System.assertEquals(0, [SELECT COUNT() FROM Vendor__c]);
        System.assertEquals(null, [SELECT Vendor__c FROM Maintenance_Request__c WHERE Id=:requestRecord.Id].Vendor__c);
        }
    }

    private static User createManagerUser(String suffix) {
        Profile profileRecord = [SELECT Id FROM Profile WHERE UserType='Standard' ORDER BY Name LIMIT 1];
        String unique = suffix + String.valueOf(DateTime.now().getTime());
        User appUser = new User(Alias=('u' + suffix).left(8), Email=unique + '@example.com', EmailEncodingKey='UTF-8', LastName='Vendor Test', LanguageLocaleKey='en_US', LocaleSidKey='en_US', ProfileId=profileRecord.Id, TimeZoneSidKey='Asia/Kolkata', Username=unique + '@example.test');
        insert appUser;
        PermissionSet manager = [SELECT Id FROM PermissionSet WHERE Name='Real_Estate_Manager' LIMIT 1];
        insert new PermissionSetAssignment(AssigneeId=appUser.Id, PermissionSetId=manager.Id);
        return appUser;
    }
}
