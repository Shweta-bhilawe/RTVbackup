trigger TitleTerritoryTriggerAll on Title_Territory__c (before insert, before update,after insert, after update, after delete) {
    new TitleTerritoryTriggerHandler().run();
}