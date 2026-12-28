public class OpportunityClass {
    public static void handleAfterInsert(List<Opportunity> newOpps) {
        if (newOpps == null || newOpps.isEmpty()) {
            return;
        }

        Set<Id> oppIds = new Set<Id>();
        for (Opportunity opp : newOpps) {
            oppIds.add(opp.Id);
        }

        Set<Id> existingOppIds = new Set<Id>();
        for (Sales_Order__c so : [
            SELECT Opportunity__c
            FROM Sales_Order__c
            WHERE Opportunity__c IN :oppIds
        ]) {
            existingOppIds.add(so.Opportunity__c);
        }

        List<Sales_Order__c> OrdersToInsert = new List<Sales_Order__c>();
        for (Opportunity opp : newOpps) {
            if (!existingOppIds.contains(opp.Id)) {
                OrdersToInsert.add(mapOppToSalesOrder(opp, new Sales_Order__c()));
            }
        }

        if (!OrdersToInsert.isEmpty()) {
            insert OrdersToInsert;
        }
    }
    private static Sales_Order__c mapOppToSalesOrder(Opportunity opp, Sales_Order__c so) {
        so.Name = opp.Name;
        so.Opportunity__c = opp.Id;
        so.Amount__c = opp.Amount;
        so.Stage__c = opp.StageName;
        so.Close_Date__c = opp.CloseDate;
      return so;
    }
    
    public static void handleAfterUpdate(List<Opportunity> newOpps, Map<Id, Opportunity> oldOppMap) {
        if (newOpps == null || newOpps.isEmpty()) {
            return;
        }

        Set<Id> oppIds = new Set<Id>();
        for (Opportunity opp : newOpps) {
            oppIds.add(opp.Id);
        }

        Map<Id, Sales_Order__c> oppIdToSalesOrderMap = new Map<Id, Sales_Order__c>();
        for (Sales_Order__c so : [
            SELECT Id, Opportunity__c, Name, Amount__c, Stage__c, Close_Date__c
            FROM Sales_Order__c
            WHERE Opportunity__c IN :oppIds
        ]) {
            oppIdToSalesOrderMap.put(so.Opportunity__c, so);
        }

        List<Sales_Order__c> salesOrdersToUpsert = new List<Sales_Order__c>();
        for (Opportunity opp : newOpps) {
            Sales_Order__c existingSo = oppIdToSalesOrderMap.get(opp.Id);
            if (existingSo != null) {
                salesOrdersToUpsert.add(mapOppToSalesOrder(opp, existingSo));
            } else {
                salesOrdersToUpsert.add(mapOppToSalesOrder(opp, new Sales_Order__c()));
            }
        }

        if (!salesOrdersToUpsert.isEmpty()) {
            upsert salesOrdersToUpsert;
        }
    }
    
    public static void handleBeforeDelete(Map<Id, Opportunity> oldOppMap) {
        if (oldOppMap == null || oldOppMap.isEmpty()) {
            return;
        }

        List<Sales_Order__c> salesOrdersToDelete = [
            SELECT Id
            FROM Sales_Order__c
            WHERE Opportunity__c IN :oldOppMap.keySet()
        ];

        if (salesOrdersToDelete.isEmpty()) {
            return;
        }

        Set<Id> salesOrderIds = new Set<Id>();
        for (Sales_Order__c so : salesOrdersToDelete) {
            salesOrderIds.add(so.Id);
        }

        List<Sales_Order_Line__c> linesToDelete = [
            SELECT Id
            FROM Sales_Order_Line__c
            WHERE Sales_Order__c IN :salesOrderIds
        ];

        if (!linesToDelete.isEmpty()) {
            delete linesToDelete;
        }

        delete salesOrdersToDelete;
    }
}
