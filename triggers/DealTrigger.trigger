/**
 * @description Single trigger for Deal__c object following best practices
 * Consolidates Deal_afterInsert_afterUpdate and Deal_AfterUpdate_WhenClosed triggers
 */
trigger DealTrigger on Deal__c (after insert, after update) {

    // Rights and territory processing (insert and update)
    DealTriggerHandler.processDeals(Trigger.new, Trigger.oldMap, Trigger.isInsert, Trigger.isUpdate);

    // Original Bulk processing when deal becomes closed (update only)
    if (Trigger.isUpdate) {
        for (Deal__c deal : Trigger.new) {
            Deal__c oldDeal = Trigger.oldMap.get(deal.Id);

            // Only trigger BulkDeal if stage changed to Closed
            if (deal.Stage__c == 'Closed' && oldDeal.Stage__c != 'Closed' && !Test.isRunningTest()) {
                Deal_Helper.BulkDeal(deal.Id);
            }
        }
    }
}