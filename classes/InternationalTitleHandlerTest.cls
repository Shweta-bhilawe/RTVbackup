@isTest
private class InternationalTitleHandlerTest {
    
    // Test data setup
    @testSetup
    static void setupTestData() {
        // Create test territories
        List<Territory__c> territories = new List<Territory__c>();
        territories.add(new Territory__c(
            Name = 'Spain',
            Country_language__c = 'Spanish',Market_id__c=55
        ));
        territories.add(new Territory__c(
            Name = 'France',
            Country_language__c = 'French', Market_id__c = 56
        ));
        insert territories;
        
        // Create Empty Partner
        Account emptyPartner = new Account(
            Name = 'Empty Partner',
            Integration_type__c = 'external_streaming',
            External_key_entity__c = 'Wurl',
            Territory1__c=territories[0].Id
        );
        insert emptyPartner;
        
        // Create Global Partner
        Account globalPartner = new Account(
            Name = 'Global Partner Test',
            Integration_type__c = 'external_streaming',
            External_key_entity__c = 'Wurl',
            Territory1__c=territories[0].Id,
            Category__c = 'Global Partner'
        );
        insert globalPartner;
        
        // Create Local Partners
        List<Account> localPartners = new List<Account>();
        localPartners.add(new Account(
            Name = 'Local Partner Spain',
            ParentId = globalPartner.Id,Integration_type__c = 'external_streaming',
            External_key_entity__c = 'Wurl',
            
            Territory1__c = territories[0].Id
        ));
        localPartners.add(new Account(
            Name = 'Local Partner France',
            ParentId = globalPartner.Id,
            Integration_type__c = 'external_streaming',
            External_key_entity__c = 'Wurl',
            Territory1__c = territories[1].Id
        ));
        insert localPartners;
    }
    
    // Test BEFORE INSERT
    @isTest
    static void testBeforeInsert() {
        Test.startTest();
        
        // Test with ID_Orzon populated
        International_Title__c intTitle1 = new International_Title__c(
            Name = 'Test Title 1',
            Original_Title__c = 'Test Title 1',
            ID_Orzon__c = 'ORZON123',Year__c='2022'
        );
        insert intTitle1;
        
        // Test without ID_Orzon
        International_Title__c intTitle2 = new International_Title__c(
            Name = 'Test Title 2',
            Original_Title__c = 'Test Title 2',
             Year__c = '2024'
        );
        insert intTitle2;
        
        Test.stopTest();
        
        // Query to verify results (no assertions)
        List<International_Title__c> results = [
            SELECT Id, Send_to_Ingest__c, ID_Orzon__c 
            FROM International_Title__c
        ];
    }
    
    // Test BEFORE UPDATE
    @isTest
    static void testBeforeUpdate() {
        // Create test record
        International_Title__c intTitle = new International_Title__c(
            Name = 'Test Title',
            Original_Title__c = 'Test Title',
             Year__c = '2024'
        );
        insert intTitle;
        
        Test.startTest();
        
        // Test Update__c flag
        intTitle.Update__c = true;
        update intTitle;
        
        // Test ID_Orzon change
        intTitle.ID_Orzon__c = 'ORZON456';
        update intTitle;
        
        Test.stopTest();
        
        // Query to verify results (no assertions)
        International_Title__c result = [
            SELECT Id, Update__c, Send_to_Ingest__c 
            FROM International_Title__c 
            WHERE Id = :intTitle.Id
        ];
    }
    
    // Test AFTER INSERT
    @isTest
    static void testAfterInsert() {
        Account globalPartner = [SELECT Id,Category__c FROM Account WHERE Name = 'Global Partner Test' LIMIT 1];
        
        Test.startTest();
        
        // Test with Create_local_titles flag
        International_Title__c intTitle1 = new International_Title__c(
            Name = 'Test Title 1',
            Original_Title__c = 'Test Title 1',
            Partner__c = globalPartner.Id,
            Create_local_titles__c = true,
            Territories__c = 'Spain;France',
            TMDB_ID__c = '12345',
            Year__c = '2024',
            Quality__c='SD',
            Version__c = 'Restored version'
        );
        insert intTitle1;
        
        // Test with Send_to_Ingest flag
        International_Title__c intTitle2 = new International_Title__c(
            Name = 'Test Title 2',
            Original_Title__c = 'Test Title 2',
             Year__c = '2024',
            Send_to_Ingest__c = true
        );
        insert intTitle2;
        
        // Test with ID_Orzon populated
        International_Title__c intTitle3 = new International_Title__c(
            Name = 'Test Title 3',
            Original_Title__c = 'Test Title 3',
             Year__c = '2024',
            ID_Orzon__c = 'ORZON789'
        );
        insert intTitle3;
        
        Test.stopTest();
        
        // Query to verify results (no assertions)
        List<Title_Territory__c> localTitles = [
            SELECT Id, International_title__c 
            FROM Title_Territory__c
        ];
    }
    
    // Test AFTER UPDATE
    @isTest
    static void testAfterUpdate() {
        Account globalPartner = [SELECT Id FROM Account WHERE Name = 'Global Partner Test' LIMIT 1];
        
        // Create test record
        International_Title__c intTitle = new International_Title__c(
            Name = 'Test Title',
            Original_Title__c = 'Test Title',
            Partner__c = globalPartner.Id,
            Territories__c = 'Spain',
            TMDB_ID__c = '12345',
            Year__c = '2024',
            Quality__c='SD',
            Version__c = 'Normal edition'
        );
        insert intTitle;
        
        Test.startTest();
        
        // Test Create_local_titles change
        intTitle.Create_local_titles__c = true;
        update intTitle;
        
        // Test Version change
        intTitle.Version__c = 'Normal edition';
        update intTitle;
        
        // Test Send_to_Ingest change
        intTitle.Send_to_Ingest__c = true;
        update intTitle;
        
        // Test ID_Orzon change
        intTitle.ID_Orzon__c = 'ORZON999';
        update intTitle;
        
        Test.stopTest();
        
        // Query to verify results (no assertions)
        List<Title_Territory__c> localTitles = [
            SELECT Id, Version__c 
            FROM Title_Territory__c
        ];
    }
    
    // Test AFTER DELETE
    @isTest
    static void testAfterDelete() {
        // Create test record with ID_Orzon
        International_Title__c intTitle = new International_Title__c(
            Name = 'Test Title',
            Original_Title__c = 'Test Title',
            ID_Orzon__c = 'ORZON111',
            Year__c='1999'
        );
        insert intTitle;
        
        Test.startTest();
        
        delete intTitle;
        
        Test.stopTest();
        
        // Query to verify deletion (no assertions)
        List<International_Title__c> results = [
            SELECT Id 
            FROM International_Title__c 
            WHERE Id = :intTitle.Id 
            ALL ROWS
        ];
    }
    
    // Test AFTER UNDELETE
    @isTest
    static void testAfterUndelete() {
        // Create and delete test record
        International_Title__c intTitle = new International_Title__c(
            Name = 'Test Title',
            Original_Title__c = 'Test Title',
            Year__c='2000'
        );
        insert intTitle;
        delete intTitle;
        
        Test.startTest();
        
        undelete intTitle;
        
        Test.stopTest();
        
        // Query to verify undelete (no assertions)
        International_Title__c result = [
            SELECT Id, IsDeleted 
            FROM International_Title__c 
            WHERE Id = :intTitle.Id
        ];
    }
    
    // Test actualizarFormulas method
    @isTest
    static void testActualizarFormulas() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        // Create International Title
        International_Title__c intTitle = new International_Title__c(
            Name = 'Test Title',
            Original_Title__c = 'Test Title',
            Year__c='1999'
        );
        insert intTitle;
        
        // Create Title Territory
        Title_Territory__c localTitle = new Title_Territory__c(
            Name = 'Local Title',
            International_title__c = intTitle.Id,
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Audio__c = 'English;Spanish',
            Subtitles__c = 'French;German',
            Avails_ID__c = 'AVAIL123'
        );
        insert localTitle;
        
        Test.startTest();
        
        // Trigger Update__c to invoke actualizarFormulas
        intTitle.Update__c = true;
        update intTitle;
        
        Test.stopTest();
        
        // Query to verify results (no assertions)
        International_Title__c result = [
            SELECT Id, Audios_on_local_titles__c, Subtitles_on_local_titles__c, 
                   Avails_ID_on_local_titles__c, Titles_Created_in__c
            FROM International_Title__c 
            WHERE Id = :intTitle.Id
        ];
    }
    
    // Test bulk operations
    @isTest
    static void testBulkInsert() {
        Account globalPartner = [SELECT Id FROM Account WHERE Name = 'Global Partner Test' LIMIT 1];
        
        List<International_Title__c> intTitles = new List<International_Title__c>();
        
        for (Integer i = 0; i < 200; i++) {
            intTitles.add(new International_Title__c(
                Name = 'Bulk Test Title ' + i,
                Original_Title__c = 'Bulk Test Title ' + i,
                Partner__c = globalPartner.Id, Year__c = '2024',
                TMDB_ID__c = String.valueOf(10000 + i)
            ));
        }
        
        Test.startTest();
        
        insert intTitles;
        
        Test.stopTest();
        
        // Query to verify results (no assertions)
        List<International_Title__c> results = [
            SELECT Id 
            FROM International_Title__c
        ];
    }
    
    // Test bulk update operations
    @isTest
    static void testBulkUpdate() {
        List<International_Title__c> intTitles = new List<International_Title__c>();
        
        for (Integer i = 0; i < 200; i++) {
            intTitles.add(new International_Title__c(
                Name = 'Bulk Test Title ' + i, Year__c = '2024',
                Original_Title__c = 'Bulk Test Title ' + i
            ));
        }
        insert intTitles;
        
        Test.startTest();
        
        for (International_Title__c it : intTitles) {
            it.ID_Orzon__c = 'ORZON' + it.Id;
        }
        update intTitles;
        
        Test.stopTest();
        
        // Query to verify results (no assertions)
        List<International_Title__c> results = [
            SELECT Id, ID_Orzon__c, Send_to_Ingest__c 
            FROM International_Title__c
        ];
    }
}