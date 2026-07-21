/**
 * Server-side property search and atomic property/image creation service.
 * Uses keyset pagination to avoid the 2,000-row OFFSET limit. All filters are
 * bound values and CRUD/FLS enforcement uses user-mode database operations.
 */
public with sharing class PropertySearchController {
    private static final Integer PAGE_SIZE = 25;
    private static final Integer MAX_IMAGE_BYTES = 4500000;

    public class PageResult {
        @AuraEnabled public List<Property__c> records { get; set; }
        @AuraEnabled public Integer totalRecords { get; set; }
        @AuraEnabled public Boolean hasMore { get; set; }
        public PageResult(List<Property__c> records, Integer totalRecords, Boolean hasMore) {
            this.records = records; this.totalRecords = totalRecords; this.hasMore = hasMore;
        }
    }
    public class PropertyInput {
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String address { get; set; }
        @AuraEnabled public String city { get; set; }
        @AuraEnabled public String state { get; set; }
        @AuraEnabled public String postalCode { get; set; }
        @AuraEnabled public String country { get; set; }
        @AuraEnabled public String propertyType { get; set; }
        @AuraEnabled public String furnishingStatus { get; set; }
        @AuraEnabled public String status { get; set; }
        @AuraEnabled public Decimal rent { get; set; }
        @AuraEnabled public String description { get; set; }
    }
    public class ImageInput {
        @AuraEnabled public String fileName { get; set; }
        @AuraEnabled public String contentType { get; set; }
        @AuraEnabled public String base64Data { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static PageResult searchProperties(
        Decimal minRent, Decimal maxRent, String availabilityStatus,
        String furnishingStatus, String afterName, Id afterId
    ) {
        if (!Schema.sObjectType.Property__c.isAccessible()) {
            throw new AuraHandledException('You do not have access to properties.');
        }
        Map<String, Object> binds = new Map<String, Object>();
        List<String> filters = new List<String>();
        if (minRent != null) { filters.add('Rent__c >= :minRent'); binds.put('minRent', minRent); }
        if (maxRent != null) { filters.add('Rent__c <= :maxRent'); binds.put('maxRent', maxRent); }
        if (String.isNotBlank(availabilityStatus)) { filters.add('Status__c = :status'); binds.put('status', availabilityStatus); }
        if (String.isNotBlank(furnishingStatus)) { filters.add('Furnishing_Status__c = :furnishing'); binds.put('furnishing', furnishingStatus); }
        String baseWhere = filters.isEmpty() ? '' : ' WHERE ' + String.join(filters, ' AND ');
        Integer total = Database.countQueryWithBinds('SELECT COUNT() FROM Property__c' + baseWhere, binds, AccessLevel.USER_MODE);

        List<String> pageFilters = new List<String>(filters);
        if (String.isNotBlank(afterName) && afterId != null) {
            pageFilters.add('(Name > :afterName OR (Name = :afterName AND Id > :afterId))');
            binds.put('afterName', afterName); binds.put('afterId', afterId);
        }
        String whereClause = pageFilters.isEmpty() ? '' : ' WHERE ' + String.join(pageFilters, ' AND ');
        binds.put('pageLimit', PAGE_SIZE + 1);
        String soql = 'SELECT Id, Name, Address__c, City__c, State__c, Postal_Code__c, Country__c, Type__c, ' +
            'Furnishing_Status__c, Status__c, Rent__c, Description__c FROM Property__c' + whereClause +
            ' ORDER BY Name, Id LIMIT :pageLimit';
        List<Property__c> rows = Database.queryWithBinds(soql, binds, AccessLevel.USER_MODE);
        Boolean hasMore = rows.size() > PAGE_SIZE;
        if (hasMore) rows.remove(rows.size() - 1);
        return new PageResult(rows, total, hasMore);
    }

    @AuraEnabled
    public static Id createPropertyWithImages(PropertyInput input, List<ImageInput> images) {
        if (input == null || images == null || images.isEmpty()) {
            throw new AuraHandledException('At least one property image is required.');
        }
        if (!Schema.sObjectType.Property__c.isCreateable()) {
            throw new AuraHandledException('You do not have permission to create properties.');
        }
        Property__c requestedProperty = new Property__c(
            Name=input.name, Address__c=input.address, City__c=input.city, State__c=input.state,
            Postal_Code__c=input.postalCode, Country__c=input.country, Type__c=input.propertyType,
            Furnishing_Status__c=input.furnishingStatus, Status__c=input.status,
            Rent__c=input.rent, Description__c=input.description
        );
        Savepoint creationSavepoint = Database.setSavepoint();
        try {
            SObjectAccessDecision accessDecision = Security.stripInaccessible(
                AccessType.CREATABLE, new List<Property__c>{ requestedProperty }, true
            );
            Property__c propertyRecord = (Property__c)accessDecision.getRecords()[0];
            propertyRecord.Image_Confirmed__c = true;
            insert propertyRecord;
            List<ContentVersion> versions = new List<ContentVersion>();
            for (ImageInput image : images) {
                Blob imageBody = validateImage(image);
                versions.add(new ContentVersion(
                    Title=fileTitle(image.fileName), PathOnClient=image.fileName,
                    VersionData=imageBody,
                    FirstPublishLocationId=propertyRecord.Id
                ));
            }
            Database.insert(versions, AccessLevel.USER_MODE);
            return propertyRecord.Id;
        } catch (Exception ex) {
            Database.rollback(creationSavepoint);
            throw new AuraHandledException('Property could not be created: ' + ex.getMessage());
        }
    }

    private static Blob validateImage(ImageInput image) {
        if (image == null || String.isBlank(image.fileName) || String.isBlank(image.base64Data) ||
            String.isBlank(image.contentType) || !image.contentType.toLowerCase().startsWith('image/')) {
            throw new AuraHandledException('Every attachment must be a valid image.');
        }
        Blob imageBody = EncodingUtil.base64Decode(image.base64Data);
        if (imageBody.size() > MAX_IMAGE_BYTES) {
            throw new AuraHandledException('Each image must be 4.5 MB or smaller.');
        }
        return imageBody;
    }
    private static String fileTitle(String fileName) {
        Integer dot = fileName.lastIndexOf('.');
        return dot > 0 ? fileName.substring(0, dot) : fileName;
    }
}