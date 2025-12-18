@isTest
public class FilterTriggerHandler_Test {

    // ---------------------------------------------------------------------
    // Utility method to create sample Filter records
    // ---------------------------------------------------------------------
    private static List<Filter__c> createFilters(Integer count) {
        List<Filter__c> filters = new List<Filter__c>();
        for (Integer i = 0; i < count; i++) {
            filters.add(new Filter__c(
                Territories__c = 'Germany',
                Budget__c = '4k Content Budget',
                Proposed_Month__c = Date.today().toStartOfMonth()
            ));
        }
        return filters;
    }

    // ---------------------------------------------------------------------
    // BEFORE INSERT TEST
    // ---------------------------------------------------------------------
    @isTest
    static void testBeforeInsert() {
        List<Filter__c> filters = createFilters(2);

        Test.startTest();
        insert filters;   // triggers BEFORE INSERT
        Test.stopTest();
    }

    // ---------------------------------------------------------------------
    // BEFORE UPDATE TEST
    // ---------------------------------------------------------------------
    @isTest
    static void testBeforeUpdate() {
        List<Filter__c> filters = createFilters(1);
        insert filters;

        Filter__c f = filters[0];
        f.Territories__c = 'Germany;Spain';
        f.Update_Budget_Fields__c = true;
        f.Update_Country_Budget_Fields__c = true;

        Test.startTest();
        update f;    // triggers BEFORE UPDATE
        Test.stopTest();
    }

    // ---------------------------------------------------------------------
    // AFTER UPDATE TEST (Filter_Title updates)
    // ---------------------------------------------------------------------
    @isTest
    static void testAfterUpdate() {

        Filter__c fil = createFilters(1)[0];
        insert fil;

        Territory__c terr = new Territory__c(
            Name = 'French',
            Market_id__c = 55,
            Country_language__c = 'French'
        );
        insert terr;

        Account partner = new Account(
            Name = 'Partner Test',
            Integration_type__c = 'external_streaming',
            External_key_entity__c = 'Wurl',
            Territory1__c = terr.Id
        );
        insert partner;

        Title_Territory__c titleRecord = new Title_Territory__c(
            Name = 'Test Title',
            Partner__c = partner.Id,
            Territory__c=terr.Id,
            Theatrical_release_year__c='1999'
        );
        insert titleRecord;

        Filter_Title__c ft = new Filter_Title__c(
            Filter__c = fil.Id,
            Title__c = titleRecord.Id,
            Update_cost__c = false
        );
        insert ft;

        fil.Territories__c = 'Ireland';
        fil.Approved_month__c = Date.today().toStartOfMonth();

        Test.startTest();
        update fil;
        Test.stopTest();
    }

    // ---------------------------------------------------------------------
    // BULK TEST (INSERT + UPDATE, NO DELETE)
    // ---------------------------------------------------------------------
    @isTest
    static void testBulkProcessing() {

        List<Filter__c> manyFilters = createFilters(5);
        insert manyFilters;

        for (Filter__c f : manyFilters) {
            f.Territories__c = 'Germany;France';
        }

        Test.startTest();
        update manyFilters;
        Test.stopTest();
    }
}