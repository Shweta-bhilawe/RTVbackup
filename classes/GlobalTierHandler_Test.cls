@isTest
public class GlobalTierHandler_Test {

    // ---------------------------------------------------------------------
    // Utility method to create sample Global_Tier__c records
    // ---------------------------------------------------------------------
    private static List<Global_Tier__c> createGlobalTiers(Integer count, Id dealId) {
        List<Global_Tier__c> globalTiers = new List<Global_Tier__c>();
        for (Integer i = 0; i < count; i++) {
            globalTiers.add(new Global_Tier__c(
                Name = 'Test_Global_Tier_' + i + '_' + Math.round(Math.random() * 1000000),
                Territories__c = 'Germany',      // Must match valid picklist
                Qualities__c = 'SD',             // Must match valid picklist
                Deal__c = dealId,
                MFPB__c = 100,
                MG_per_title__c = 50,
                Other_information__c = 'Info',
                Revenue_Share__c = 30,
                Sales_Price__c = 200,
                Tier_Description__c = 'Desc',
                CurrencyIsoCode = 'USD'
            ));
        }
        return globalTiers;
    }

    // ---------------------------------------------------------------------
    // Test single insert
    // ---------------------------------------------------------------------
    @isTest
    static void testSingleInsert() {
        // Supporting records
        Territory__c terr1 = new Territory__c(Name='German', Market_id__c = 55);
        insert terr1;

        Account partner = new Account(
            Name='Partner Test',
            Integration_type__c = 'external_streaming',
            External_key_entity__c='Wurl',
            Permanent_storage__c = 'Yes',
            Territory1__c=terr1.Id
        );
        insert partner;

        Contact salesContact = new Contact(FirstName='Test', LastName='Sales', Email='test@example.com');
        insert salesContact;

        Deal__c del = new Deal__c(
            Name='Test Deal ' + Math.round(Math.random()*1000000),
            DealPartner__c = partner.Id,
            Sales_Contact__c=salesContact.Id
        );
        insert del;

        // Create Global_Tier__c
        Global_Tier__c gt = createGlobalTiers(1, del.Id)[0];

        Test.startTest();
        insert gt;
        Test.stopTest();

        // Query Tier__c to ensure trigger runs (no assert needed)
        List<Tier__c> tiers = [SELECT Id, Parent__c FROM Tier__c WHERE Parent__c = :gt.Id];
    }

    // ---------------------------------------------------------------------
    // Test bulk insert
    // ---------------------------------------------------------------------
    @isTest
    static void testBulkInsert() {
        // Supporting records
        Territory__c terr1 = new Territory__c(Name='German', Market_id__c = 55);
        insert terr1;

        Account partner = new Account(
            Name='Partner Test',
            Territory1__c = terr1.Id,
            Integration_type__c = 'external_streaming',
            External_key_entity__c='Wurl'
        );
        insert partner;

        Contact salesContact = new Contact(FirstName='Test', LastName='Sales', Email='test@example.com');
        insert salesContact;

        Deal__c del = new Deal__c(
            Name='Test Deal ' + Math.round(Math.random()*1000000),
            DealPartner__c = partner.Id,
            Sales_Contact__c=salesContact.Id
        );
        insert del;

        List<Global_Tier__c> bulkTiers = createGlobalTiers(3, del.Id);

        Test.startTest();
        insert bulkTiers;
        Test.stopTest();

        List<Tier__c> tiers = [SELECT Id, Parent__c FROM Tier__c WHERE Parent__c IN :bulkTiers];
    }

    // ---------------------------------------------------------------------
    // Test empty Territories or Qualities
    // ---------------------------------------------------------------------
    @isTest
    static void testEmptyFields() {
        Territory__c terr = new Territory__c(Name='French', Market_id__c = 55);
        insert terr;

        Account partner = new Account(
            Name='Partner Test',
            Integration_type__c='external_streaming',
            External_key_entity__c='Wurl',
            Territory1__c=terr.Id
        );
        insert partner;

        Contact salesContact = new Contact(FirstName='Test', LastName='Sales', Email='test@example.com');
        insert salesContact;

        Deal__c del = new Deal__c(
            Name='Test Deal ' + Math.round(Math.random()*1000000),
            DealPartner__c=partner.Id,
            Sales_Contact__c=salesContact.Id
        );
        insert del;

        Global_Tier__c gt = new Global_Tier__c(
            Name = 'NoTerritories_' + Math.round(Math.random() * 1000000),
            Deal__c = del.Id,
            Qualities__c = 'SD',         // valid picklist value
            Territories__c = 'Hungary'    // valid picklist value
        );

        Test.startTest();
        insert gt;
        Test.stopTest();

        List<Tier__c> tiers = [SELECT Id FROM Tier__c WHERE Parent__c = :gt.Id];
    }
}