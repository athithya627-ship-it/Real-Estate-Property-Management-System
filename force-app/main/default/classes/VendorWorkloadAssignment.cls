/**
 * Invocable service used by the maintenance-request flow. It locks the vendor
 * candidate rows, counts active requests, and assigns new requests to the
 * least-loaded vendor with deterministic tie-breaking.
 */
public with sharing class VendorWorkloadAssignment {
    public class RequestInput {
        @InvocableVariable(required=true label='Maintenance Request Id')
        public Id maintenanceRequestId;
    }

    @InvocableMethod(label='Assign Least-Loaded Vendor' description='Assigns unassigned requests to the vendor with the fewest Open or In Progress requests.')
    public static void assign(List<RequestInput> inputs) {
        Set<Id> requestIds = new Set<Id>();
        for (RequestInput input : inputs) if (input != null && input.maintenanceRequestId != null) requestIds.add(input.maintenanceRequestId);
        if (requestIds.isEmpty()) return;

        List<Vendor__c> vendors = [SELECT Id FROM Vendor__c FOR UPDATE];
        if (vendors.isEmpty()) return;
        Map<Id, Integer> workload = new Map<Id, Integer>();
        for (Vendor__c vendor : vendors) workload.put(vendor.Id, 0);
        for (AggregateResult result : [
            SELECT Vendor__c vendorId, COUNT(Id) requestCount
            FROM Maintenance_Request__c
            WHERE Vendor__c IN :workload.keySet() AND Status__c IN ('Open', 'In Progress')
            GROUP BY Vendor__c
        ]) workload.put((Id)result.get('vendorId'), (Integer)result.get('requestCount'));

        List<Maintenance_Request__c> updates = new List<Maintenance_Request__c>();
        for (Maintenance_Request__c requestRecord : [
            SELECT Id, Vendor__c FROM Maintenance_Request__c WHERE Id IN :requestIds ORDER BY CreatedDate, Id
        ]) {
            if (requestRecord.Vendor__c != null) continue;
            Id selectedVendorId = leastLoaded(vendors, workload);
            updates.add(new Maintenance_Request__c(Id=requestRecord.Id, Vendor__c=selectedVendorId));
            workload.put(selectedVendorId, workload.get(selectedVendorId) + 1);
        }
        if (!updates.isEmpty()) Database.update(updates, AccessLevel.USER_MODE);
    }

    private static Id leastLoaded(List<Vendor__c> vendors, Map<Id, Integer> workload) {
        Id selectedId = vendors[0].Id;
        for (Vendor__c vendor : vendors) if (workload.get(vendor.Id) < workload.get(selectedId)) selectedId = vendor.Id;
        return selectedId;
    }
}
