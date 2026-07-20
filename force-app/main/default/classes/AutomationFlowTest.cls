@IsTest
private class AutomationFlowTest {
    @IsTest
    static void tenantAssignmentCreatesOneTask() {
        Tenant__c tenant = new Tenant__c(Name='Flow Tenant', Email__c='flow@example.com');
        insert tenant;
        Property__c propertyRecord = new Property__c(Name='Flow Property', Address__c='1 Main', City__c='Chennai',
            State__c='Tamil Nadu', Postal_Code__c='600001', Country__c='India', Type__c='Residential',
            Status__c='Available', Rent__c=10000, Description__c='Test', Image_Confirmed__c=true);
        insert propertyRecord;
        Test.startTest();
        propertyRecord.Tenant__c=tenant.Id; propertyRecord.Status__c='Occupied'; update propertyRecord;
        propertyRecord.Description__c='Unrelated edit'; update propertyRecord;
        Test.stopTest();
        System.assertEquals(1, [SELECT COUNT() FROM Task WHERE WhatId=:propertyRecord.Id AND Subject='Generate lease agreement']);
    }

    @IsTest
    static void leaseDateValidationProtectsSchedule() {
        Tenant__c tenant = new Tenant__c(Name='Lease Tenant', Email__c='lease@example.com'); insert tenant;
        Property__c propertyRecord = new Property__c(Name='Lease Property', Address__c='1 Main', City__c='Chennai',
            State__c='Tamil Nadu', Postal_Code__c='600001', Country__c='India', Type__c='Residential',
            Status__c='Occupied', Tenant__c=tenant.Id, Rent__c=10000, Description__c='Test', Image_Confirmed__c=true);
        insert propertyRecord;
        try {
            insert new Lease_Agreement__c(Property__c=propertyRecord.Id, Tenant__c=tenant.Id, Agreed_Monthly_Rent__c=10000,
                Start_Date__c=Date.today(), End_Date__c=Date.today());
            System.assert(false, 'Expected invalid date validation');
        } catch (DmlException expected) {
            System.assert(expected.getMessage().contains('End Date must be after Start Date'));
        }
    }
}
