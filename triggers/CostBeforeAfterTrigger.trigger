trigger CostBeforeAfterTrigger on Cost__c (before insert, before update, after insert, after update) {

    if(Trigger.isBefore) {
        CostTriggerHandler.handleBefore(Trigger.new);
    }
    
    if(Trigger.isAfter) {
        CostTriggerHandler.handleAfter(Trigger.new, Trigger.oldMap, Trigger.isInsert, Trigger.isUpdate);
    }
}