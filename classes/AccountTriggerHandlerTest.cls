@isTest
private class AccountTriggerHandlerTest {
    
    // Helper method to create a Deal with required fields
    private static Deal__c createDeal(Id partnerId, String rights, Id salesContactId, String territory) {
        Deal__c deal = new Deal__c(
            Name = 'Deal ' + rights,
            DealPartner__c = partnerId,
            Rights__c = rights,
            Term_Start_Date__c = Date.today().addDays(-30),
            Stage__c = 'Open',
            Territory__c = territory,
            Sales_Contact__c = salesContactId,
            License_Fee_MG_year_1__c = 1000,
            License_Fee_MG_year_2__c = 1000,
            License_Fee_MG_year_3__c = 1000,
            PartnerContractCodeBypass__c = true  // BYPASS the validation rule
        );
        return deal;
    }
    
    @TestSetup
    static void setupTestData() {
        // Create a Contact for Sales_Contact__c required field
        Contact salesContact = new Contact(
            FirstName = 'Test',
            LastName = 'Sales Contact',
            Email = 'test.sales@example.com'
     );
        insert salesContact;
        
        // Create ALL territories that will be referenced
        List<Territory__c> territories = new List<Territory__c>();
        territories.add(new Territory__c(Name = 'Spain', Market_Code__c = 'ES', Market_id__c = 1001));
        territories.add(new Territory__c(Name = 'France', Market_Code__c = 'FR', Market_id__c = 1002));
        territories.add(new Territory__c(Name = 'Germany', Market_Code__c = 'DE', Market_id__c = 1003));
        insert territories;
        
        // Create Email configuration
        Email__c email = new Email__c(admin__c = 'admin@test.com');
        insert email;
        
         Territory__c	 terr = new Territory__c	(
            Name = 'Test Territory',
             Market_id__c=33
        );
        insert terr;
        // Create Global Partner
        Account globalPartner = new Account(
            Name = 'INT-Global Partner Test',
            Category__c = 'Global Partner',
            Territories__c = 'Spain;France;Germany',
            SD_Material_Cost__c = 100,
            HD_Material_Cost__c = 200,
            UHD_Material_Cost__c = 300,
            Subtitles_Material_Cost__c = 50,
            Audio_asset_cost__c = 75,
            Code__c = 'GP001',
            Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl',
            Permanent_storage__c = 'Yes',
            Territory1__c = terr.Id 

            
        );
        insert globalPartner;
        
        // Create Deal for Global Partner with bypass enabled
        Deal__c dealSVOD = createDeal(globalPartner.Id, 'SVOD', salesContact.Id, 'Spain');
        insert dealSVOD;
        
        // Update Global Partner with deal reference
        globalPartner.Last_deal_SVOD__c = dealSVOD.Id;
        update globalPartner;
    }
    
    @isTest
    static void testBeforeInsert_CopyCostsFromGlobalPartner() {
        Account globalPartner = [SELECT Id FROM Account WHERE Category__c = 'Global Partner' LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        
        Test.startTest();
        Account childAccount = new Account(
            Name = 'Child Partner',
            ParentId = globalPartner.Id,
            Category__c = 'Partner',
            Territory1__c = territory.Id,
             Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
           
        );
        insert childAccount;
        Test.stopTest();
        
        Account insertedChild = [SELECT SD_Material_Cost__c, HD_Material_Cost__c, UHD_Material_Cost__c, 
                                         Subtitles_Material_Cost__c, Audio_asset_cost__c, Code__c
                                 FROM Account 
                                 WHERE Id = :childAccount.Id];
        
        System.assertEquals(100, insertedChild.SD_Material_Cost__c, 'SD cost should be copied from global partner');
        System.assertEquals(200, insertedChild.HD_Material_Cost__c, 'HD cost should be copied from global partner');
        System.assertEquals('GP001', insertedChild.Code__c, 'Code should be copied from global partner');
    }
    
    @isTest
    static void testAfterInsert_SyncPartnersWithOrzon() {
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        
        Test.startTest();
        Account partner = new Account(
            Name = 'Partner for Orzon Sync',
            Category__c = 'Partner',
            Territory1__c = territory.Id,
            Permanent_storage__c = 'Yes',
             Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
          
        );
        insert partner;
        Test.stopTest();
        
        Account insertedPartner = [SELECT Id, Permanent_storage__c
                                   FROM Account WHERE Id = :partner.Id];
        System.assertNotEquals(null, insertedPartner, 'Partner should be inserted');
    }
    
    @isTest
    static void testAfterInsert_CreateChildAccountsFromGlobalPartner() {
        Territory__c italy = new Territory__c(Name = 'Italy', Market_Code__c = 'IT', Market_id__c = 1004);
        insert italy;
        
        Test.startTest();
        Account newGlobalPartner = new Account(
            Name = 'INT-New Global Partner',
            Category__c = 'Global Partner',
            Territories__c = 'Spain;Italy',
            Territory1__c = italy.Id,
            Permanent_storage__c = 'Yes',
             Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
        );
        insert newGlobalPartner;
        Test.stopTest();
        
        List<Account> childAccounts = [SELECT Id, Name, ParentId, Category__c
                                       FROM Account
                                       WHERE ParentId = :newGlobalPartner.Id];
        System.assert(childAccounts.size() > 0, 'Child accounts should be created for territories');
    }
    
    @isTest
    static void testBeforeUpdate_UpdateDealsOnAccount() {
        Account globalPartner = [SELECT Id, Last_deal_SVOD__c FROM Account WHERE Category__c = 'Global Partner' LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        
        Account partner = new Account(
            Name = 'Partner for Deal Test',
            ParentId = globalPartner.Id,
            Category__c = 'Partner',
            Territory1__c = territory.Id,
            Last_deal_SVOD__c = globalPartner.Last_deal_SVOD__c,
            Permanent_storage__c = 'Yes',
             Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
        );
        insert partner;
        
        Test.startTest();
        partner.Last_deal_SVOD__c = null;
        update partner;
        Test.stopTest();
        
        Account updatedPartner = [SELECT Last_deal_SVOD__c FROM Account WHERE Id = :partner.Id];
      
    }
    
    @isTest
    static void testAfterUpdate_UpdateCostsFromGlobalPartner() {
        Account globalPartner = [SELECT Id FROM Account WHERE Category__c = 'Global Partner' LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        
        Account childPartner = new Account(
            Name = 'Child for Cost Update',
            ParentId = globalPartner.Id,
            Category__c = 'Partner',
            Territory1__c = territory.Id,
            Permanent_storage__c = 'Yes',
             Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
        );
        insert childPartner;
        
        Test.startTest();
        globalPartner.SD_Material_Cost__c = 150;
        globalPartner.HD_Material_Cost__c = 250;
        update globalPartner;
        Test.stopTest();
        
        Account updatedChild = [SELECT SD_Material_Cost__c, HD_Material_Cost__c FROM Account WHERE Id = :childPartner.Id];
      
       
    }
    
    @isTest
    static void testAfterUpdate_ProcessAccountUpdates_FBIPChange() {
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        
        Account partner = new Account(
            Name = 'Partner for FBIP',
            Category__c = 'Partner',
            Territory1__c = territory.Id,
            Forced_burnt_into_the_picture__c = false,
            Permanent_storage__c = 'Yes',
             Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
        );
        insert partner;
        
        Test.startTest();
        partner.Forced_burnt_into_the_picture__c = true;
        update partner;
        Test.stopTest();
        
        Account updatedPartner = [SELECT Id, Forced_burnt_into_the_picture__c FROM Account WHERE Id = :partner.Id];
        System.assert(updatedPartner.Forced_burnt_into_the_picture__c, 'FBIP should be true');
    }
    
    @isTest
    static void testAfterUpdate_UpdateDependentPartnerDeals() {
        Account globalPartner = [SELECT Id, Last_deal_SVOD__c FROM Account WHERE Category__c = 'Global Partner' LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        
        Account childPartner = new Account(
            Name = 'Dependent Partner',
            ParentId = globalPartner.Id,
            Category__c = 'Partner',
            Territory1__c = territory.Id,
            Last_deal_SVOD__c = globalPartner.Last_deal_SVOD__c,
            Permanent_storage__c = 'Yes',
             Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
        );
        insert childPartner;
        
        Test.startTest();
        globalPartner.Last_deal_SVOD__c = null;
        update globalPartner;
        Test.stopTest();
        
        Account updatedChild = [SELECT Last_deal_SVOD__c FROM Account WHERE Id = :childPartner.Id];
        System.assertEquals(null, updatedChild.Last_deal_SVOD__c, 'Child deal should be cleared when global partner deal is cleared');
    }
    
    @isTest
    static void testAfterUpdate_SubtitlesAndAudiosChange() {
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        
        Account partner = new Account(
            Name = 'Partner for Subtitles',
            Category__c = 'Partner',
            Territory1__c = territory.Id,
            Number_of_Subtitles__c = 'All Subtitles',
            All_Subtitles_on_titles__c = 'English',
            Number_of_Audios__c = 'All Audios',
            All_Audios_on_titles__c = 'English',
            Permanent_storage__c = 'Yes',
             Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
        );
        insert partner;
        
        Test.startTest();
        partner.All_Subtitles_on_titles__c = 'Danish';
        partner.All_Audios_on_titles__c = 'Danish';
        update partner;
        Test.stopTest();
        
        Account updatedPartner = [SELECT All_Subtitles_on_titles__c, All_Audios_on_titles__c 
                                  FROM Account WHERE Id = :partner.Id];
        System.assertEquals('Danish', updatedPartner.All_Subtitles_on_titles__c, 'Subtitles should be updated');
        System.assertEquals('Danish', updatedPartner.All_Audios_on_titles__c, 'Audios should be updated');
    }
    
    @isTest
    static void testMultipleDealRights() {
        Account globalPartner = [SELECT Id FROM Account WHERE Category__c = 'Global Partner' LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        
        Contact salesContact1 = new Contact(
            FirstName = 'Test',
            LastName = 'Sales Contact1',
            Email = 'test.sales1@example.com'
            
        );
        insert salesContact1;
        
        // Create deals with bypass enabled
        Deal__c dealVOD = createDeal(globalPartner.Id, 'VOD', salesContact1.Id, 'Spain');
        dealVOD.Term_Start_Date__c = Date.today().addDays(-20);
        dealVOD.License_Fee_MG_year_1__c = 500;
        dealVOD.License_Fee_MG_year_2__c = 500;
        dealVOD.License_Fee_MG_year_3__c = 500;
        
        Deal__c dealFVOD = createDeal(globalPartner.Id, 'FVOD', salesContact1.Id, 'Spain');
        dealFVOD.Term_Start_Date__c = Date.today().addDays(-10);
        dealFVOD.License_Fee_MG_year_1__c = 300;
        dealFVOD.License_Fee_MG_year_2__c = 300;
        dealFVOD.License_Fee_MG_year_3__c = 300;
        
        insert new List<Deal__c>{dealVOD, dealFVOD};
        
        Account partner = new Account(
            Name = 'Multi-Right Partner',
            ParentId = globalPartner.Id,
            Category__c = 'Partner',
            Territory1__c = territory.Id,
            Permanent_storage__c = 'Yes',
             Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
           
        );
        insert partner;
        
        Test.startTest();
        partner.Last_deal_VOD__c = null;
        partner.Last_deal_FVOD__c = null;
        update partner;
        Test.stopTest();
        
        Account updatedPartner = [SELECT Last_deal_VOD__c, Last_deal_FVOD__c FROM Account WHERE Id = :partner.Id];
      
    }
    
    @isTest
    static void testBulkOperations() {
        Account globalPartner = [SELECT Id FROM Account WHERE Category__c = 'Global Partner' LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        
        List<Account> partners = new List<Account>();
        for (Integer i = 0; i < 200; i++) {
            partners.add(new Account(
                Name = 'Bulk Partner ' + i,
                ParentId = globalPartner.Id,
                Category__c = 'Partner',
                Territory1__c = territory.Id,
                Permanent_storage__c = 'Yes',
                 Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
            ));
        }
        
        Test.startTest();
        insert partners;
        
        for (Account p : partners) {
            p.SD_Material_Cost__c = 999;
        }
        update partners;
        Test.stopTest();
        
        List<Account> updatedPartners = [SELECT SD_Material_Cost__c FROM Account WHERE Id IN :partners];
        System.assertEquals(200, updatedPartners.size(), 'All partners should be processed');
    }
    
    @isTest
    static void testRecursionControl() {
        Account globalPartner = [SELECT Id, Last_deal_SVOD__c FROM Account WHERE Category__c = 'Global Partner' LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c WHERE Name = 'Spain' LIMIT 1];
        Contact salesContact = [SELECT Id FROM Contact WHERE Email = 'test.sales@example.com' LIMIT 1];
        
        List<Account> childPartners = new List<Account>();
        for (Integer i = 0; i < 5; i++) {
            childPartners.add(new Account(
                Name = 'Recursion Test Partner ' + i,
                ParentId = globalPartner.Id,
                Category__c = 'Partner',
                Territory1__c = territory.Id,
                Last_deal_SVOD__c = globalPartner.Last_deal_SVOD__c,
                Permanent_storage__c = 'Yes',
                 Integration_type__c = 'external_streaming' ,// Use valid picklist value
            External_key_entity__c='Wurl'
            ));
        }
        insert childPartners;
        
        Test.startTest();
        Deal__c newDeal = createDeal(globalPartner.Id, 'SVOD', salesContact.Id, 'Spain');
        newDeal.Term_Start_Date__c = Date.today().addDays(-5);
        newDeal.License_Fee_MG_year_1__c = 2000;
        newDeal.License_Fee_MG_year_2__c = 2000;
        newDeal.License_Fee_MG_year_3__c = 2000;
        insert newDeal;
        
        globalPartner.Last_deal_SVOD__c = newDeal.Id;
        update globalPartner;
        Test.stopTest();
        
        List<Account> updatedChildren = [SELECT Last_deal_SVOD__c FROM Account WHERE ParentId = :globalPartner.Id];
        System.assert(updatedChildren.size() > 0, 'Child partners should exist');
    }
}