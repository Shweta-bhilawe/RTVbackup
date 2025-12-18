trigger Global_Tiers_after_insert on Global_Tier__c (after insert) {
    System.debug('::Global_Tiers_after_insert Trigger Fired::');
    
    if (Trigger.isAfter && Trigger.isInsert) {
        GlobalTierHandler.createLocalTiers(Trigger.new);
    }
}