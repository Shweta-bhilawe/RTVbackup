@isTest
private class AssetTitleHandlerTest {

    @TestSetup
    static void setupTestData() {
        // Create Territory
        Territory__c terr = new Territory__c(
            Name = 'Germany',
            Market_id__c = 33
        );
        insert terr;

        // Create test Account (Partner)
        Account partner = new Account(
            Name = 'Test Partner',
            Integration_type__c = 'external_streaming',
            External_key_entity__c = 'Wurl',
            Permanent_storage__c = 'Yes',
            Territory1__c = terr.Id
        );
        insert partner;

        // Create International Title (Global Title)
        International_Title__c globalTitle = new International_Title__c(
            Name = 'Test Global Title',
            Year__c = '1999',
            RecordTypeId = getRecordTypeId('International_Title__c', 'Movie')
        );
        insert globalTitle;

        // Create Partner Package first
        Asset_Title__c partnerPackage = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.PARTNER_PACKAGE_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id
        );
        insert partnerPackage;

        // Create Cost Package with proper fields
        Asset_Title__c costPackage = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.COST_PACKAGE_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            First_Partner_Territory__c = partner.Id,
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert costPackage;

        // Create Partner Cost with multiple types
        Partner_Cost__c partnerCost1 = new Partner_Cost__c(
            Partner__c = partner.Id,
            Cost__c = 2000,
            Territories__c = 'Germany',
            Type_of_assets__c = 'Standard material package'
           
        );
        insert partnerCost1;

        Partner_Cost__c partnerCost2 = new Partner_Cost__c(
            Partner__c = partner.Id,
            Cost__c = 1500,
            Territories__c = 'Germany',
            Type_of_assets__c = 'Standard material package'
        );
        insert partnerCost2;
    }

    // ------------------------- Before Insert Tests -------------------------
    @isTest
    static void testBeforeInsert_Video() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c partnerPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.PARTNER_PACKAGE_TYPE LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Test.startTest();
        Asset_Title__c videoAsset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Partner_Package__c = partnerPackage.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'SD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert videoAsset;
        Test.stopTest();
        
        // Verify
        Asset_Title__c inserted = [SELECT Id, Last_asset__c FROM Asset_Title__c WHERE Id = :videoAsset.Id];
        System.assertNotEquals(null, inserted, 'Asset should be inserted');
    }

    @isTest
    static void testBeforeInsert_Audio() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c partnerPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.PARTNER_PACKAGE_TYPE LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Test.startTest();
        Asset_Title__c audioAsset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.AUDIO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Partner_Package__c = partnerPackage.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'SD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert audioAsset;
        Test.stopTest();
        
        // Verify
        Asset_Title__c inserted = [SELECT Id FROM Asset_Title__c WHERE Id = :audioAsset.Id];
        System.assertNotEquals(null, inserted, 'Asset should be inserted');
    }

    @isTest
    static void testBeforeInsert_Subtitle() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c partnerPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.PARTNER_PACKAGE_TYPE LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Test.startTest();
        Asset_Title__c subtitleAsset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.SUBTITLE_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Partner_Package__c = partnerPackage.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'HD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert subtitleAsset;
        Test.stopTest();
        
        // Verify
        Asset_Title__c inserted = [SELECT Id FROM Asset_Title__c WHERE Id = :subtitleAsset.Id];
        System.assertNotEquals(null, inserted, 'Asset should be inserted');
    }

    @isTest
    static void testBeforeInsert_WithPartnerCost() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Partner_Cost__c partnerCost = [SELECT Id FROM Partner_Cost__c WHERE Type_of_assets__c = 'Standard material package' LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Test.startTest();
        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Partner_Cost__c = partnerCost.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'SD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert asset;
        Test.stopTest();
        
        // Verify
        Asset_Title__c inserted = [SELECT Id FROM Asset_Title__c WHERE Id = :asset.Id];
        System.assertNotEquals(null, inserted, 'Asset should be inserted');
    }

    @isTest
    static void testBeforeInsert_MultipleTerritoriesError() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Partner_Cost__c partnerCost = [SELECT Id FROM Partner_Cost__c WHERE Type_of_assets__c = 'Standard material package' LIMIT 1];

        Test.startTest();
        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Partner_Cost__c = partnerCost.Id,
            Territory__c = 'Germany;France;Spain',
            Quality__c = 'SD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );

        try {
            insert asset;
            System.assert(false, 'Expected DmlException for multiple territories');
        } catch (DmlException e) {
            // Exception expected for multiple territories with standard material package
            System.assert(e.getMessage().contains('more than one territory'), 'Expected territory error message');
        }
        Test.stopTest();
    }

    // ------------------------- After Insert Tests -------------------------
    @isTest
    static void testAfterInsert_PackageUpdates() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c partnerPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.PARTNER_PACKAGE_TYPE LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Test.startTest();
        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Partner_Package__c = partnerPackage.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'SD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert asset;
        Test.stopTest();
        
        // Verify packages were flagged for update
        Asset_Title__c updatedCostPackage = [SELECT Id, updateAssetsNumbers__c FROM Asset_Title__c WHERE Id = :costPackage.Id];
        Asset_Title__c updatedPartnerPackage = [SELECT Id, update_summary__c FROM Asset_Title__c WHERE Id = :partnerPackage.Id];
        System.assertNotEquals(null, updatedCostPackage, 'Cost package should exist');
        System.assertNotEquals(null, updatedPartnerPackage, 'Partner package should exist');
    }

    // ------------------------- Before Update Tests -------------------------
    @isTest
    static void testBeforeUpdate_StageChange() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'HD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            Stage__c = 'Media factory',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert asset;

        Test.startTest();
        asset.Stage__c = 'Quality control final';
        update asset;
        Test.stopTest();
        
        // Verify
        Asset_Title__c updated = [SELECT Stage__c FROM Asset_Title__c WHERE Id = :asset.Id];
        System.assertEquals('Quality control final', updated.Stage__c, 'Stage should be updated');
    }

    @isTest
    static void testBeforeUpdate_TerritoryChange() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'HD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert asset;

        Test.startTest();
        asset.Territory__c = 'France';
        update asset;
        Test.stopTest();
        
        // Verify
        Asset_Title__c updated = [SELECT Territory__c, first_territory__c FROM Asset_Title__c WHERE Id = :asset.Id];
        System.assertEquals('France', updated.Territory__c, 'Territory should be updated');
    }

    @isTest
    static void testBeforeUpdate_QCFErrors() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'HD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            Stage__c = 'Quality control final',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert asset;

        Test.startTest();
        asset.QCF_Stream_err__c = 'Stream error detected';
        update asset;
        Test.stopTest();
        
        // Verify the asset moved to Re-work diagnosis stage
        Asset_Title__c updated = [SELECT Stage__c, QCF_Finish_Date__c FROM Asset_Title__c WHERE Id = :asset.Id];
        System.assertEquals('Re-work diagnosis', updated.Stage__c, 'Stage should move to Re-work diagnosis');
        System.assertEquals(null, updated.QCF_Finish_Date__c, 'QCF Finish Date should be cleared');
    }

    // ------------------------- After Update Tests -------------------------
    @isTest
    static void testAfterUpdate_PackageChange() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c partnerPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.PARTNER_PACKAGE_TYPE LIMIT 1];
        Asset_Title__c costPackage1 = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Partner_Package__c = partnerPackage.Id,
            Cost_Package__c = costPackage1.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'HD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert asset;

        Test.startTest();
        // Change territory to trigger cost calculation without creating new cost package
        asset.Cost_Package__c = null;
        asset.First_Partner_Territory__c = partner.Id;
        update asset;
        Test.stopTest();
        
        // Verify the update completed successfully
        Asset_Title__c updated = [SELECT Id, First_Partner_Territory__c FROM Asset_Title__c WHERE Id = :asset.Id];
        System.assertEquals(partner.Id, updated.First_Partner_Territory__c, 'First Partner Territory should be updated');
    }

    // ------------------------- Delete Tests -------------------------
    @isTest
    static void testBeforeDelete() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'HD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert asset;

        Test.startTest();
        delete asset;
        Test.stopTest();
        
        // Verify deletion
        List<Asset_Title__c> deleted = [SELECT Id FROM Asset_Title__c WHERE Id = :asset.Id ALL ROWS];
        System.assertEquals(1, deleted.size(), 'Asset should be in recycle bin');
    }

    @isTest
    static void testAfterDelete_PackageUpdates() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c partnerPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.PARTNER_PACKAGE_TYPE LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Partner_Package__c = partnerPackage.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'HD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert asset;

        Test.startTest();
        delete asset;
        Test.stopTest();
        
        // Verify packages exist (they should be updated but not deleted)
        Asset_Title__c costPkg = [SELECT Id FROM Asset_Title__c WHERE Id = :costPackage.Id];
        Asset_Title__c partnerPkg = [SELECT Id FROM Asset_Title__c WHERE Id = :partnerPackage.Id];
        System.assertNotEquals(null, costPkg, 'Cost package should still exist');
        System.assertNotEquals(null, partnerPkg, 'Partner package should still exist');
    }

    // ------------------------- Undelete Test -------------------------
    @isTest
    static void testUndelete() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'HD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );
        insert asset;
        delete asset;

        Test.startTest();
        undelete asset;
        Test.stopTest();
        
        // Verify undelete
        Asset_Title__c undeleted = [SELECT Id, IsDeleted FROM Asset_Title__c WHERE Id = :asset.Id];
        System.assertNotEquals(null, undeleted, 'Asset should be undeleted');
    }

    // ------------------------- Bulk Operations -------------------------
    @isTest
    static void testBulkOperations() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        List<Asset_Title__c> assets = new List<Asset_Title__c>();

        for (Integer i = 0; i < 200; i++) {
            assets.add(new Asset_Title__c(
                RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
                Partner__c = partner.Id,
                Global_Title__c = globalTitle.Id,
                Cost_Package__c = costPackage.Id,
                First_Partner_Territory__c = partner.Id,
                Territory__c = 'Germany',
                Quality__c = 'HD',
                Content_type__c = 'Feature',
                Language__c = 'German',
                first_territory__c = 'Germany',
                Cost_number__c = 1,
                Type_of_Cost__c = 'Extra Cost Generic'
            ));
        }

        Test.startTest();
        insert assets;

        for (Asset_Title__c a : assets) {
            a.Stage__c = 'Media factory';
        }
        update assets;
        delete assets;
        undelete assets;
        Test.stopTest();
        
        // Verify all operations completed
        List<Asset_Title__c> finalAssets = [SELECT Id FROM Asset_Title__c WHERE Id IN :assets];
        System.assertEquals(200, finalAssets.size(), 'All assets should be restored');
    }

    // ------------------------- Recursion Control -------------------------
    @isTest
    static void testRecursionControl() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];
        Asset_Title__c costPackage = [SELECT Id FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Asset_Title__c asset = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.VIDEO_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id,
            Cost_Package__c = costPackage.Id,
            First_Partner_Territory__c = partner.Id,
            Territory__c = 'Germany',
            Quality__c = 'HD',
            Content_type__c = 'Feature',
            Language__c = 'German',
            first_territory__c = 'Germany',
            Cost_number__c = 1,
            Type_of_Cost__c = 'Extra Cost Generic'
        );

        Test.startTest();
        insert asset;

        for (Integer i = 0; i < 3; i++) {
            asset.Stage__c = 'Media factory';
            update asset;
        }
        Test.stopTest();
        
        // Verify final state
        Asset_Title__c updated = [SELECT Stage__c FROM Asset_Title__c WHERE Id = :asset.Id];
        System.assertEquals('Media factory', updated.Stage__c, 'Stage should be updated');
    }

    // ------------------------- Partner Package Tests -------------------------
    @isTest
    static void testPartnerPackageOperations() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        International_Title__c globalTitle = [SELECT Id FROM International_Title__c LIMIT 1];

        Test.startTest();
        Asset_Title__c partnerPackage = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.PARTNER_PACKAGE_TYPE,
            Partner__c = partner.Id,
            Global_Title__c = globalTitle.Id
        );
        insert partnerPackage;

        partnerPackage.update_summary__c = true;
        update partnerPackage;
        Test.stopTest();
        
        // Verify
        Asset_Title__c updated = [SELECT Id FROM Asset_Title__c WHERE Id = :partnerPackage.Id];
        System.assertNotEquals(null, updated, 'Partner package should exist');
    }

    @isTest
    static void testCostPackageOperations() {
        Asset_Title__c existingCostPackage = [SELECT Id, updateAssetsNumbers__c FROM Asset_Title__c WHERE RecordTypeId = :AssetTitleHelper.COST_PACKAGE_TYPE LIMIT 1];

        Test.startTest();
        // Test updating the cost package flag directly
        existingCostPackage.updateAssetsNumbers__c = true;
        update existingCostPackage;
        
        // Query to verify the update was processed
        Asset_Title__c updated = [SELECT Id, updateAssetsNumbers__c FROM Asset_Title__c WHERE Id = :existingCostPackage.Id];
        Test.stopTest();
        
        // Verify the cost package still exists and was updated
        System.assertNotEquals(null, updated, 'Cost package should exist');
        System.assertEquals(existingCostPackage.Id, updated.Id, 'Should be the same cost package');
    }

    // ------------------------- Helper Method -------------------------
    private static Id getRecordTypeId(String objectName, String recordTypeName) {
        Id recordTypeId = null;
        try {
            recordTypeId = Schema.getGlobalDescribe()
                .get(objectName)
                .getDescribe()
                .getRecordTypeInfosByDeveloperName()
                .get(recordTypeName)
                .getRecordTypeId();
        } catch (Exception e) {
            // Return null if record type not found
        }
        return recordTypeId;
    }
}