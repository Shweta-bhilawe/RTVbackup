public class GlobalTierHandler {

    public static void createLocalTiers(List<Global_Tier__c> newGlobalTiers) {
        // Get all Territories once
        List<Territory__c> ters = [SELECT Id, Name FROM Territory__c];
        Map<String, Id> mapTers = new Map<String, Id>();
        for (Territory__c t : ters) {
            mapTers.put(t.Name, t.Id);
        }

        List<Tier__c> newTiers = new List<Tier__c>();

        for (Global_Tier__c gt : newGlobalTiers) {
            if (gt.Territories__c != null && gt.Qualities__c != null) {
                newTiers.addAll(createTierLocal(gt, mapTers));
            }
        }

        if (!newTiers.isEmpty()) {
            insert newTiers;
        }
    }

    private static List<Tier__c> createTierLocal(Global_Tier__c gt, Map<String, Id> mapTers) {
        List<Tier__c> tiersToInsert = new List<Tier__c>();

        List<String> territories = gt.Territories__c.split(';');
        List<String> qualities = gt.Qualities__c.split(';');

        for (String ter : territories) {
            for (String quality : qualities) {
                Tier__c t = new Tier__c();
                t.Name = gt.Name;
                t.Deal__c = gt.Deal__c;
                t.Territory1__c = mapTers.get(ter);
                t.Parent__c = gt.Id;
                t.Quality__c = quality;
                t.Approval_Date__c = gt.Approval_Date__c;
                t.MFPB__c = gt.MFPB__c;
                t.MG_per_title__c = gt.MG_per_title__c;
                t.Other_information__c = gt.Other_information__c;
                t.Revenue_Share__c = gt.Revenue_Share__c;
                t.Sales_Price__c = gt.Sales_Price__c;
                t.Tier_Description__c = gt.Tier_Description__c;
                t.CurrencyIsoCode = gt.CurrencyIsoCode;
                tiersToInsert.add(t);
            }
        }
        return tiersToInsert;
    }
}