@isTest
public class CostTriggerHandler_Test {

    @TestSetup
    static void setupData() {

        // Territory
        Territory__c terr = new Territory__c(
            Name = 'France', // Corrected from 'French'
            Market_id__c = 55,
            Country_language__c = 'French'
        );
        insert terr;

        // Partner with all asset cost fields
        Account partner = new Account(
            Name = 'Partner Test',
            SD_Material_Cost__c = 100,
            HD_Material_Cost__c = 200,
            UHD_Material_Cost__c = 300,
            Subtitles_Material_Cost__c = 50,
            Audio_asset_cost__c = 75,
            Subtitles_full_asset_cost__c = 60,
            Subtitles_forced_asset_cost__c = 40,
            Video_file_SD_asset_cost__c = 150,
            Video_file_HD_asset_cost__c = 250,
            Video_file_UHD_asset_cost__c = 350,
            Trailer_asset_cost__c = 80,
            Metadata_asset_cost__c = 30,
            Integration_type__c = 'external_streaming',
            External_key_entity__c = 'Wurl',
            Territory1__c = terr.Id
        );
        insert partner;

        // Title Territory
        Title_Territory__c title = new Title_Territory__c(
            Name = 'Test Title',
            Partner__c = partner.Id,
            Territory__c = terr.Id,
            Theatrical_release_year__c = '2000',
            Territory1__c = 'France' // Corrected picklist value
        );
        insert title;

        // Dummy Invoice
        Invoice__c inv = new Invoice__c(
            Name = 'Invoice 1',
            Update__c = false,
            Territories__c = 'France' // Corrected picklist value
        );
        insert inv;

        // Contact for Deal
        Contact salesContact1 = new Contact(
            FirstName = 'Test',
            LastName = 'Sales Contact1',
            Email = 'test.sales1@example.com'
        );
        insert salesContact1;

        // Dummy Deal
        Deal__c del = new Deal__c(
            Name = 'Test Deal',
            DealPartner__c = partner.Id,
            Sales_Contact__c = salesContact1.Id
        );
        insert del;
    }

    // Utility getters
    private static Title_Territory__c getTitle() {
        return [SELECT Id FROM Title_Territory__c LIMIT 1];
    }
    private static Invoice__c getInvoice() {
        return [SELECT Id, Update__c FROM Invoice__c LIMIT 1];
    }
    private static Deal__c getDeal() {
        return [SELECT Id FROM Deal__c LIMIT 1];
    }

    @isTest
    static void test_Valid_Assets() {
        Cost__c c = new Cost__c(
            Name = 'Valid',
            Title_del__c = getTitle().Id,
            Assets_included__c = 'Audio x1;Video HD;Metadata',
            Deal__c = getDeal().Id
        );
        insert c;
    }

    @isTest
    static void test_Package_Assets() {
        Cost__c c = new Cost__c(
            Name = 'Pkg',
            Title_del__c = getTitle().Id,
            Assets_included__c = 'package SD;package HD;package Subtitles',
            Deal__c = getDeal().Id
        );
        insert c;
    }

    @isTest
    static void test_Multiple_Audio() {
        Cost__c c = new Cost__c(
            Name = 'AudioMulti',
            Title_del__c = getTitle().Id,
            Assets_included__c = 'Audio x2;Audio x3',
            Deal__c = getDeal().Id
        );
        insert c;
    }

    @isTest
    static void test_No_Assets() {
        Cost__c c = new Cost__c(
            Name = 'NoAsset',
            Title_del__c = getTitle().Id,
            Assets_included__c = null,
            Deal__c = getDeal().Id
        );
        insert c;
    }

    @isTest
    static void test_Invalid_Asset() {
        Cost__c c = new Cost__c(
            Name = 'Invalid',
            Title_del__c = getTitle().Id,
            Assets_included__c = 'InvalidAsset',
            Deal__c = getDeal().Id
        );

        try {
            insert c;
        } catch (DmlException e) {
            // Exception caught, no assert
        }
    }

    @isTest
    static void test_Update_Assets() {
        Cost__c c = new Cost__c(
            Name = 'Upd',
            Title_del__c = getTitle().Id,
            Assets_included__c = 'Audio x1',
            Deal__c = getDeal().Id
        );
        insert c;

        c.Assets_included__c = 'Audio x1;Video HD';
        update c;
    }

    @isTest
    static void test_Invoice_On_Insert() {
        Invoice__c inv = getInvoice();
        inv.Update__c = false;
        update inv;

        Cost__c c = new Cost__c(
            Name = 'InvoiceInsert',
            Title_del__c = getTitle().Id,
            Assets_included__c = 'Audio x1',
            Invoice_code__c = inv.Id,
            Deal__c = getDeal().Id
        );
        insert c;
    }

    @isTest
    static void test_Invoice_On_Update() {
        Invoice__c inv1 = getInvoice();
        Invoice__c inv2 = new Invoice__c(
            Name = 'Invoice2',
            Update__c = false,
            Territories__c = 'France' // Corrected picklist value
        );
        insert inv2;

        Cost__c c = new Cost__c(
            Name = 'InvoiceUpdate',
            Title_del__c = getTitle().Id,
            Assets_included__c = 'Audio x1',
            Invoice_code__c = inv1.Id,
            Deal__c = getDeal().Id
        );
        insert c;

        inv1.Update__c = false;
        inv2.Update__c = false;
        update new List<Invoice__c>{inv1, inv2};

        c.Invoice_code__c = inv2.Id;
        update c;
    }

    @isTest
    static void test_Bulk_Insert() {
        List<Cost__c> listCost = new List<Cost__c>();
        Deal__c del = getDeal();
        Title_Territory__c title = getTitle();

        for (Integer i = 0; i < 200; i++) {
            listCost.add(new Cost__c(
                Name = 'B' + i,
                Title_del__c = title.Id,
                Assets_included__c = 'Audio x1;Metadata',
                Deal__c = del.Id
            ));
        }

        insert listCost;
    }
}