@IsTest
private class PropertySearchControllerTest {
    @TestSetup
    static void setupData() {
        List<Property__c> properties = new List<Property__c>();
        for (Integer i = 0; i < 30; i++) {
            properties.add(new Property__c(
                Name='Property ' + String.valueOf(i).leftPad(2, '0'), Address__c=i + ' Main Street',
                City__c='Chennai', State__c='Tamil Nadu', Postal_Code__c='600001', Country__c='India',
                Type__c='Residential', Furnishing_Status__c=Math.mod(i, 2) == 0 ? 'Furnished' : 'Unfurnished',
                Status__c='Available', Rent__c=10000 + i, Description__c='Test property', Image_Confirmed__c=true
            ));
        }
        insert properties;
    }

    @IsTest
    static void returnsKeysetPagesAndFilters() {
        User appUser = createManagerUser('search');
        System.runAs(appUser) {
            Test.startTest();
            PropertySearchController.PageResult firstPage = PropertySearchController.searchProperties(10000, 20000, 'Available', null, null, null);
            Property__c lastRecord = firstPage.records[firstPage.records.size() - 1];
            PropertySearchController.PageResult secondPage = PropertySearchController.searchProperties(10000, 20000, 'Available', null, lastRecord.Name, lastRecord.Id);
            PropertySearchController.PageResult furnished = PropertySearchController.searchProperties(null, null, null, 'Furnished', null, null);
            Test.stopTest();
            System.assertEquals(25, firstPage.records.size()); System.assertEquals(30, firstPage.totalRecords);
            System.assertEquals(true, firstPage.hasMore); System.assertEquals(5, secondPage.records.size()); System.assertEquals(15, furnished.totalRecords);
        }
    }

    @IsTest
    static void createsPropertyAndImageAtomically() {
        PropertySearchController.PropertyInput input = validInput('Image Property');
        PropertySearchController.ImageInput image = new PropertySearchController.ImageInput();
        image.fileName='front.png'; image.contentType='image/png';
        image.base64Data=EncodingUtil.base64Encode(Blob.valueOf('test image bytes'));
        User appUser = createManagerUser('create'); Id propertyId;
        System.runAs(appUser) { Test.startTest(); propertyId = PropertySearchController.createPropertyWithImages(input, new List<PropertySearchController.ImageInput>{image}); Test.stopTest(); }
        System.assertEquals(1, [SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId=:propertyId]);
    }

    @IsTest
    static void rejectsMissingImage() {
        User appUser = createManagerUser('missing');
        System.runAs(appUser) { try { PropertySearchController.createPropertyWithImages(validInput('No Image'), new List<PropertySearchController.ImageInput>()); System.assert(false, 'Expected missing-image exception'); } catch (AuraHandledException expected) { System.assertNotEquals(null, expected); } }
        System.assertEquals(0, [SELECT COUNT() FROM Property__c WHERE Name='No Image']);
    }

    @IsTest
    static void rejectsNonImageAndRollsBack() {
        PropertySearchController.ImageInput file = new PropertySearchController.ImageInput();
        file.fileName='notes.txt'; file.contentType='text/plain';
        file.base64Data=EncodingUtil.base64Encode(Blob.valueOf('not an image'));
        User appUser = createManagerUser('invalid');
        System.runAs(appUser) { try { PropertySearchController.createPropertyWithImages(validInput('Invalid Image'), new List<PropertySearchController.ImageInput>{file}); System.assert(false, 'Expected invalid-image exception'); } catch (AuraHandledException expected) { System.assertNotEquals(null, expected); } }
        System.assertEquals(0, [SELECT COUNT() FROM Property__c WHERE Name='Invalid Image']);
    }

    private static PropertySearchController.PropertyInput validInput(String name) {
        PropertySearchController.PropertyInput input = new PropertySearchController.PropertyInput();
        input.name=name; input.address='1 Test Road'; input.city='Chennai'; input.state='Tamil Nadu';
        input.postalCode='600001'; input.country='India'; input.propertyType='Residential';
        input.furnishingStatus='Furnished'; input.status='Available'; input.rent=25000; input.description='Test';
        return input;
    }

    private static User createManagerUser(String suffix) {
        Profile profileRecord = [SELECT Id FROM Profile WHERE UserType='Standard' ORDER BY Name LIMIT 1];
        String unique = suffix + String.valueOf(DateTime.now().getTime());
        User appUser = new User(Alias=('u' + suffix).left(8), Email=unique + '@example.com', EmailEncodingKey='UTF-8', LastName='Property Test', LanguageLocaleKey='en_US', LocaleSidKey='en_US', ProfileId=profileRecord.Id, TimeZoneSidKey='Asia/Kolkata', Username=unique + '@example.test');
        insert appUser;
        PermissionSet manager = [SELECT Id FROM PermissionSet WHERE Name='Real_Estate_Manager' LIMIT 1];
        insert new PermissionSetAssignment(AssigneeId=appUser.Id, PermissionSetId=manager.Id);
        return appUser;
    }
}
