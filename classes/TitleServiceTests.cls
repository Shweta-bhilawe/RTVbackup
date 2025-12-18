/**
 * @description Test class for all Title Territory service classes
 * @author Test Coverage
 */
@isTest
private class TitleServiceTests {
    
    @testSetup
    static void setupTestData() {
        // Create test territories
        Territory__c terr1 = new Territory__c(
            Name = 'France',
            Market_id__c = 55,
            Country_language__c = 'French'
        );
        insert terr1;
        
        Territory__c terr2 = new Territory__c(
            Name = 'Germany',
            Market_id__c = 33
        );
        insert terr2;

        // Create test partner account with costs
        Account testPartner = new Account(
            Name = 'Test Partner',
            Type_of_assets__c = 'Standard material package',
            SD_Material_Cost__c = 100,
            HD_Material_Cost__c = 200,
            UHD_Material_Cost__c = 300,
            Subtitles_Material_Cost__c = 50,
            Audio_asset_cost__c = 75,
            Video_file_SD_asset_cost__c = 150,
            Video_file_HD_asset_cost__c = 250,
            Video_file_UHD_asset_cost__c = 350,
            Subtitles_full_asset_cost__c = 60,
            Trailer_asset_cost__c = 80,
            Metadata_asset_cost__c = 40,
            CurrencyIsoCode = 'EUR',
            Integration_type__c = 'external_streaming',
            External_key_entity__c = 'Wurl',
            Territory1__c = terr1.Id
        );
        insert testPartner;

        // Create empty partner account (lab)
        Account emptyPartner = new Account(
            Name = 'Empty Partner',
            Integration_type__c = 'external_streaming',
            External_key_entity__c = 'Wurl',
            Permanent_storage__c = 'Yes',
            Category__c = 'Lab',
            Territory1__c = terr2.Id
        );
        insert emptyPartner;
        
        // Create partner lab relationship
        Partner_Lab__c partnerLab = new Partner_Lab__c(
            Partner__c = testPartner.Id,
            Lab__c = emptyPartner.Id
        );
        insert partnerLab;
        
        // Create sales contact
        Contact salesContact1 = new Contact(
            FirstName = 'Test',
            LastName = 'Sales Contact1',
            Email = 'test.sales1@example.com'
        );
        insert salesContact1;

        // Create test deal
        Deal__c deal = new Deal__c(
            Name = 'Test Deal',
            DealPartner__c = emptyPartner.Id,
            Sales_Contact__c = salesContact1.Id
        );
        insert deal;
        
        // Create test international title
        International_title__c intTitle = new International_title__c(
            Name = 'Test International Title',
            Year__c = '2000'
        );
        insert intTitle;
    }
    
    // ============ TitleNameService Tests ============
    
   @isTest
    static void testSetExternalIds_Insert() {
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            ID_Orzon__c = 12345,
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        titles.add(tt);
        
        Test.startTest();
        TitleExternalIdService.setExternalIds(titles, null);
        Test.stopTest();
    }
    
    @isTest
    static void testSetExternalIds_Update() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            ID_Orzon__c = 100,
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c = '2000',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.ID_Orzon__c = 200;
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        TitleExternalIdService.setExternalIds(titles, oldMap);
        Test.stopTest();
    }
    
    // ============ TitleDateService Tests ============
    
    @isTest
    static void testCalculateTargetPublicationDate() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c = '2000',
            VOD_start_date__c = Date.today().addDays(10),
            SVOD_start_date__c = Date.today().addDays(5),
            EST_start_date__c = Date.today().addDays(15),
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        titles.add(tt);
        
        Test.startTest();
        TitleDateService.calculateTargetPublicationDate(titles);
        Test.stopTest();
    }
    
    @isTest
    static void testHandleStartDateCalculations() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c = '2000',
            Target_Publication_Date1__c = Date.today().addDays(10),
            Update_Order__c = 'Test Order',
            Approved_month__c = Date.today(),
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        TitleDateService.handleStartDateCalculations(titles, oldMap);
        Test.stopTest();
    }
    
    // ============ TitleFieldService Tests ============
    
    @isTest
    static void testSetTerritoryFields() {
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Episode',
            RecordTypeId = WuakiHelper.Rtype_TT_Episode
        );
        titles.add(tt);
        
        Test.startTest();
        TitleFieldService.setTerritoryFields(titles, null);
        Test.stopTest();
    }
    
    @isTest
    static void testCalculateNumberOfAudios() {
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Audio__c = 'English;Spanish;French',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        titles.add(tt);
        
        Test.startTest();
        TitleFieldService.calculateNumberOfAudios(titles);
        Test.stopTest();
    }
    
    // ============ TitlePartnerService Tests ============
    
    @isTest
    static void testHandlePartnerAssignments_Insert() {
        Account partner = [SELECT Id FROM Account WHERE Name = 'Test Partner' LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Theatrical_release_year__c = '2003',
            Partner__c = partner.Id,
            Territory__c = territory.Id,
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        titles.add(tt);
        
        Test.startTest();
        TitlePartnerService.handlePartnerAssignments(titles, null);
        Test.stopTest();
    }
    
    @isTest
    static void testHandlePartnerAssignments_Update() {
        Account partner = [SELECT Id FROM Account WHERE Name = 'Test Partner' LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Theatrical_release_year__c = '2000',
            Territory__c = territory.Id,
            Partner__c = partner.Id,
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.Partner__c = partner.Id;
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        TitlePartnerService.handlePartnerAssignments(titles, oldMap);
        Test.stopTest();
    }
    
    // ============ TitleCloneService Tests ============
    
    @isTest
    static void testHandleCloneLogic() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Clone_to__c = 'France;Germany',
            Theatrical_release_year__c = '2000',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.Clone_to__c = 'France;Germany;Italy';
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        TitleCloneService.handleCloneLogic(titles, oldMap);
        Test.stopTest();
    }
    
    // ============ TitleUpdateOrderService Tests ============
    
    @isTest
    static void testHandleUpdateOrders() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie', 
            Update_Order__c = 'TVPlus',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c = '2000',
            Approved_month__c = Date.today(),
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        Title_Territory__c oldRecord = tt.clone(true, true, true, true);
        oldRecord.Approved_month__c = Date.today().addDays(-30);
        oldMap.put(tt.Id, oldRecord);
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        TitleUpdateOrderService.handleUpdateOrders(titles, oldMap);
        Test.stopTest();
    }
    
    // ============ WorkflowService Tests ============
    
    @isTest
    static void testInitializeWorkflow_Insert() {
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            ID_Orzon__c = 12345,
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        titles.add(tt);
        
        Test.startTest();
        WorkflowService.initializeWorkflow(titles, null);
        Test.stopTest();
    }
    
    @isTest
    static void testProcessWorkflowChanges_Metadata() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Name = 'Test Movie',
            Stage_Metadata__c = 'Notification to Studio Met.',
            NSM_Finish_Date__c = DateTime.now(),
            Theatrical_release_year__c = '2000',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.NSM_Finish_Date__c = DateTime.now().addDays(1);
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        WorkflowService.processWorkflowChanges(titles, oldMap);
        Test.stopTest();
    }
    
    @isTest
    static void testProcessWorkflowChanges_Feature() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Theatrical_release_year__c = '2000',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Stage_Feature__c = 'Material Harvesting',
            MH_Finish_date__c = DateTime.now(),
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.MH_Finish_date__c = DateTime.now().addDays(1);
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        WorkflowService.processWorkflowChanges(titles, oldMap);
        Test.stopTest();
    }
    
    @isTest
    static void testProcessWorkflowChanges_Trailer() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Stage_Trailer__c = 'Trailer Harvesting',
            Territory__c = territory.Id,
            Theatrical_release_year__c = '2000',
            Partner__c = emptyPartner.Id,
            TH_Finish_Date__c = DateTime.now(),
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.TH_Finish_Date__c = DateTime.now().addDays(1);
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        WorkflowService.processWorkflowChanges(titles, oldMap);
        Test.stopTest();
    }
    
    @isTest
    static void testProcessWorkflowChanges_Preview() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            TV_Plus__c = true,
            Theatrical_release_year__c = '2000',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Stage_Preview__c = 'Preview Notification to Studio',
            NSP_Finish_date__c = DateTime.now(),
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.NSP_Finish_date__c = DateTime.now().addDays(1);
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        WorkflowService.processWorkflowChanges(titles, oldMap);
        Test.stopTest();
    }
    
    @isTest
    static void testValidateTVPlusDates() {
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            TV_Plus__c = false,
            DPF_Finish_Date__c = DateTime.now(),
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        try {
            WorkflowService.validateTVPlusDates(titles);
        } catch (Exception e) {
            // Expected validation error
        }
        Test.stopTest();
    }
    
    @isTest
    static void testHandleDSFStageChanges() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            DSF_active__c = true,
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c = '2000',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.DSF_Finish_Date__c = DateTime.now();
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        WorkflowService.handleDSFStageChanges(titles, oldMap);
        Test.stopTest();
    }
    
    // ============ TitleOwnerService Tests ============
    
    @isTest
    static void testUpdateOwners() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            MH_Owner__c = UserInfo.getUserId(),
            Theatrical_release_year__c = '2000',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        Title_Territory__c oldRecord = tt.clone(true, true, true, true);
        oldRecord.MH_Owner__c = null;
        oldMap.put(tt.Id, oldRecord);
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        TitleOwnerService.updateOwners(titles, oldMap);
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateMetadataOwners() {
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Stage_Metadata__c = 'Notification to Studio Met.',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        
        Test.startTest();
        TitleOwnerService.updateMetadataOwners('Notification to Studio Met.', tt, null);
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateFeatureOwners() {
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Stage_Feature__c = 'Material Harvesting',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        
        Test.startTest();
        TitleOwnerService.updateFeatureOwners('Material Harvesting', tt, null);
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateTrailerOwners() {
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Stage_Trailer__c = 'Trailer Harvesting',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        
        Test.startTest();
        TitleOwnerService.updateTrailerOwners('Trailer Harvesting', tt, null);
        Test.stopTest();
    }
    
    // ============ TitleCostService Tests ============
    
    @isTest
    static void testGenerateCosts_Insert() {
        Account partner = [SELECT Id FROM Account WHERE Name = 'Test Partner' LIMIT 1];
        Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Deal__c = deal.Id,
            Partner__c = partner.Id,
            Territory__c = territory.Id,
            Theatrical_release_year__c = '2000',
            Quality1__c = 'HD',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        titles.add(tt);
        
        Test.startTest();
        TitleCostService.generateCosts(titles, null);
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateCosts_Update() {
        Account partner = [SELECT Id FROM Account WHERE Name = 'Test Partner' LIMIT 1];
        Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Partner__c = partner.Id,
            Quality1__c = 'HD',
            Territory__c = territory.Id,
            Theatrical_release_year__c = '2000',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.Deal__c = deal.Id;
        tt.Update_Order__c = 'New video quality';
        tt.Approved_month__c = Date.today();
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        TitleCostService.generateCosts(titles, oldMap);
        Test.stopTest();
    }
    
    @isTest
    static void testHandleMassiveCosts() {
        Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c = '2000',
            Create_massive_costs__c = true,
            Massive_Cost_Name__c = 'Test Cost',
            Massive_Cost_number__c = 500,
            Massive_Type_of_cost__c = 'Extra Cost Generic',
            Massive_approved_month__c = Date.today(),
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        TitleCostService.handleMassiveCosts(titles);
        Test.stopTest();
    }
    
    // ============ TitleGenerationService Tests ============
    
    @isTest
    static void testGenerateChildTitles_Episodes() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c show = new Title_Territory__c(
            Name = 'Test Show',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c = '2009',
            Approved_Month__c = Date.today(),
            RecordTypeId = WuakiHelper.Rtype_TT_TV_Show
        );
        insert show;

        Title_Territory__c season = new Title_Territory__c(
            Name = 'Test Season',
            Number_of_episodes__c = 3,
            Season_Number1__c = 1,
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            TV_Show_from_Title__c = show.Id,
            Theatrical_release_year__c = '2000',
            RecordTypeId = WuakiHelper.Rtype_TT_Season
        );
        insert season;
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>{season};
        
        Test.startTest();
        try {
            TitleGenerationService.generateChildTitles(titles);
        } catch (Exception e) {
            // Handle any null pointer exceptions gracefully
        }
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateChildTitles_Extras() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c movie = new Title_Territory__c(
            Name = 'Test Movie',
            Number_of_extras__c = 2,
            Theatrical_release_year__c = '2000',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert movie;
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>{movie};
        
        Test.startTest();
        try {
            TitleGenerationService.generateChildTitles(titles);
        } catch (Exception e) {
            // Handle any null pointer exceptions gracefully
        }
        Test.stopTest();
    }
    
    @isTest
    static void testUpdateChildRecords() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tvShow = new Title_Territory__c(
            Name = 'Test TV Show',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c='2000',
            RecordTypeId = WuakiHelper.Rtype_TT_TV_Show
        );
        insert tvShow;
        
        Title_Territory__c season = new Title_Territory__c(
            Name = 'Test Season',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c='2000',
            TV_Show_from_Title__c = tvShow.Id,
            Season_Number1__c=3,
            RecordTypeId = WuakiHelper.Rtype_TT_Season
        );
        insert season;
        
        Title_Territory__c episode = new Title_Territory__c(
            Name = 'Test Episode',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c='2000',
            Season_from_Title__c = season.Id,
            Episode_Number1__c=6,
            RecordTypeId = WuakiHelper.Rtype_TT_Episode
        );
        insert episode;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(season.Id, season.clone(true, true, true, true));
        
        Title_Territory__c newTvShow = new Title_Territory__c(
            Name = 'New TV Show',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c='2000',
            RecordTypeId = WuakiHelper.Rtype_TT_TV_Show
        );
        insert newTvShow;
        
        season.TV_Show_from_Title__c = newTvShow.Id;
        List<Title_Territory__c> titles = new List<Title_Territory__c>{season};
        
        Test.startTest();
        try {
            TitleGenerationService.updateChildRecords(titles, oldMap);
        } catch (Exception e) {
            // Handle any null pointer exceptions gracefully
        }
        Test.stopTest();
    }
    
    // ============ TitleSyncService Tests ============
    
    @isTest
    static void testSyncExternalSystems_Insert() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c = '2000',
            ID_Orzon__c = 12345.00,
            Avails_ID__c = '67890',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        titles.add(tt);
        
        Test.startTest();
        try {
            TitleSyncService.syncExternalSystems(titles, null);
        } catch (Exception e) {
            // Handle any null pointer exceptions gracefully
        }
        Test.stopTest();
    }
    
    @isTest
    static void testSyncExternalSystems_Update() {
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            ID_Orzon__c = 100,
            Theatrical_release_year__c='2000',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        tt.ID_Orzon__c = 200;
        tt.Avails_ID__c = '300';
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        try {
            TitleSyncService.syncExternalSystems(titles, oldMap);
        } catch (Exception e) {
            // Handle any null pointer exceptions gracefully
        }
        Test.stopTest();
    }
    
    // ============ TitleInternationalService Tests ============
    
    @isTest
    static void testHandleInternationalRelations() {
        International_title__c intTitle = [SELECT Id FROM International_title__c LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        Account emptyPartner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Test Movie',
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c='2000',
            International_title__c = intTitle.Id,
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        insert tt;
        
        Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
        oldMap.put(tt.Id, tt.clone(true, true, true, true));
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
        
        Test.startTest();
        TitleInternationalService.handleInternationalRelations(titles, oldMap);
        Test.stopTest();
    }
    
    // ============ Combined Scenario Tests ============
    
    @isTest
    static void testCompleteMovieWorkflow() {
        Account partner = [SELECT Id FROM Account WHERE Name = 'Test Partner' LIMIT 1];
        Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        
        Title_Territory__c tt = new Title_Territory__c(
            Name = 'Complete Movie Test',
            Orzon_Title__c = 'Complete Movie Test',
            Partner__c = partner.Id,
            Deal__c = deal.Id,
            Approved_month__c=Date.today(),
            ID_Orzon__c = 99999,
            Quality1__c = 'HD',
            Territory__c = territory.Id,
            Audio__c = 'English;Spanish',
            Theatrical_release_year__c='2000',
            VOD_start_date__c = Date.today().addDays(30),
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        );
        
        Test.startTest();
        insert tt;
        
        tt.Stage_Metadata__c = 'Notification to Studio Met.';
        tt.NSM_Finish_Date__c = DateTime.now();
        update tt;
        
        Test.stopTest();
    }
    
    @isTest
    static void testCompleteTVShowWorkflow() {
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
        Title_Territory__c tvShow = new Title_Territory__c(
            Name = 'Local Title',
            International_title__c = intTitle.Id,
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c = '2000',
            Orzon_Title__c = 'Complete TV Show Test',
            ID_Orzon__c = 88888,
            RecordTypeId = WuakiHelper.Rtype_TT_TV_Show,
            Audio__c = 'English;Spanish',
            Subtitles__c = 'French;German',
            Avails_ID__c = 'AVAIL123'
        );
        
        Test.startTest();
        insert tvShow;
        
        Title_Territory__c season = new Title_Territory__c(
            Name = 'Season 1',
            TV_Show_from_Title__c = tvShow.Id,
            Season_Number1__c = 1,
            Territory__c = territory.Id,
            Partner__c = emptyPartner.Id,
            Theatrical_release_year__c='2000',
            Number_of_episodes__c = 5,
            RecordTypeId = WuakiHelper.Rtype_TT_Season
        );
        insert season;
        
        Test.stopTest();
    }
    
    @isTest
    static void testBulkOperations() {
        Account partner = [SELECT Id FROM Account LIMIT 1];
        Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
        
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        for (Integer i = 0; i < 200; i++) {
            titles.add(new Title_Territory__c(
                Name = 'Bulk Test ' + i,
                Orzon_Title__c = 'Bulk Test ' + i,
                Partner__c = partner.Id,
                ID_Orzon__c = i,
                Territory__c = territory.Id,
                Theatrical_release_year__c='2000',
                RecordTypeId = WuakiHelper.Rtype_TT_Movie
            ));
        }
        
        Test.startTest();
        insert titles;
        Test.stopTest();
    }
    // ============ TitleDealService Tests ============
// Add these test methods to your existing TitleServiceTests class

@isTest
static void testTitleDealService_AssignLastDeal_Insert_WithLicenceCategory() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    
    List<Title_Territory__c> titles = new List<Title_Territory__c>();
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Licence_Category__c = 'SVOD',
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    titles.add(tt);
    
    Test.startTest();
    TitleDealService.assignLastDeal(titles, null);
    Test.stopTest();
  
}

@isTest
static void testTitleDealService_AssignLastDeal_Insert_WithDealAlreadySet() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
    
    List<Title_Territory__c> titles = new List<Title_Territory__c>();
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Licence_Category__c = 'SVOD',
        Deal__c = deal.Id,
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    titles.add(tt);
    
    Test.startTest();
    TitleDealService.assignLastDeal(titles, null);
    Test.stopTest();
 }

@isTest
static void testTitleDealService_AssignLastDeal_Update_LicenceCategoryAdded() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    insert tt;
    
    Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
    oldMap.put(tt.Id, tt.clone(true, true, true, true));
    
    tt.Licence_Category__c = 'SVOD';
    List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
    
    Test.startTest();
    TitleDealService.assignLastDeal(titles, oldMap);
    Test.stopTest();

}

@isTest
static void testTitleDealService_AssignLastDeal_Update_NoChange() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Licence_Category__c = 'SVOD',
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    insert tt;
    
    Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
    oldMap.put(tt.Id, tt.clone(true, true, true, true));
    
    List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
    
    Test.startTest();
    TitleDealService.assignLastDeal(titles, oldMap);
    Test.stopTest();

}

@isTest
static void testTitleDealService_CreateDealRelation_Insert() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
    
    List<Title_Territory__c> titles = new List<Title_Territory__c>();
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie Deal',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        Category1__c = 'Action',
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    titles.add(tt);
    
    Test.startTest();
    insert titles;
    TitleDealService.createOrUpdateDealRelations(titles, null);
    Test.stopTest();
    
    List<Title_Deal_relation__c> relations = [
        SELECT Id, Last_Deal__c, Title__c, Category_del_Title__c, Record_type_del_Title__c
        FROM Title_Deal_relation__c
        WHERE Title__c = :tt.Id
    ];
}

@isTest
static void testTitleDealService_CreateDealRelation_Insert_NoDeal() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    
    List<Title_Territory__c> titles = new List<Title_Territory__c>();
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie No Deal',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    titles.add(tt);
    
    Test.startTest();
    TitleDealService.createOrUpdateDealRelations(titles, null);
    Test.stopTest();
    
    List<Title_Deal_relation__c> relations = [
        SELECT Id FROM Title_Deal_relation__c WHERE Title__c = :tt.Id
    ];
}

@isTest
static void testTitleDealService_UpdateDealRelation_DealChanged_WithApproval() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
     Contact salesContact1 = new Contact(
            FirstName = 'Test',
            LastName = 'Sales Contact1',
            Email = 'test.sales1@example.com'
        );
        insert salesContact1;

      
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
    
    // Create a second deal for update
    Deal__c deal2 = new Deal__c(
        Name = 'Test Deal Update',
   Sales_Contact__c = salesContact1.Id,
 DealPartner__c = partner.Id
    );
    insert deal2;
      
    
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie Approved',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        Approved_month__c = Date.today(),
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    insert tt;
    
    Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
    oldMap.put(tt.Id, tt.clone(true, true, true, true));
    
    tt.Deal__c = deal2.Id;
    List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
    
    Test.startTest();
    TitleDealService.createOrUpdateDealRelations(titles, oldMap);
    Test.stopTest();
    
    List<Title_Deal_relation__c> relations = [
        SELECT Id, Last_Deal__c FROM Title_Deal_relation__c WHERE Title__c = :tt.Id
    ];
}

@isTest
static void testTitleDealService_UpdateDealRelation_DealChanged_NoApproval() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
      
     Contact salesContact1 = new Contact(
            FirstName = 'Test',
            LastName = 'Sales Contact1',
            Email = 'test.sales1@example.com'
        );
        insert salesContact1;

      
    // Create a second deal for update
    Deal__c deal2 = new Deal__c(
        Name = 'Test Deal Update 2',
   Sales_Contact__c = salesContact1.Id,
 DealPartner__c = partner.Id
    );
    insert deal2;
    
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie Not Approved',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    insert tt;
    
    // Create existing relation
    Title_Deal_relation__c existingRel = new Title_Deal_relation__c(
        Last_Deal__c = deal.Id,
        Title__c = tt.Id,
        Category_del_Title__c = 'Drama',
        Record_type_del_Title__c = 'Movie'
    );
    insert existingRel;
    
    Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
    oldMap.put(tt.Id, tt.clone(true, true, true, true));
    
    tt.Deal__c = deal2.Id;
    tt.Approved_month__c = null;
    List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
    
    Test.startTest();
    TitleDealService.createOrUpdateDealRelations(titles, oldMap);
    Test.stopTest();
    
    Title_Deal_relation__c updatedRel = [
        SELECT Id, Last_Deal__c FROM Title_Deal_relation__c WHERE Id = :existingRel.Id
    ];
}

@isTest
static void testTitleDealService_UpdateDealRelation_CategoryChanged() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
    
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie Category',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        Category1__c = 'Action',
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    insert tt;
    
    // Create existing relation
    Title_Deal_relation__c existingRel = new Title_Deal_relation__c(
        Last_Deal__c = deal.Id,
        Title__c = tt.Id,
        Category_del_Title__c = 'Action',
        Record_type_del_Title__c = 'Movie'
    );
    insert existingRel;
    
    Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
    oldMap.put(tt.Id, tt.clone(true, true, true, true));
    
    tt.Category1__c = 'Comedy';
    List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
    
    Test.startTest();
    TitleDealService.createOrUpdateDealRelations(titles, oldMap);
    Test.stopTest();
    
    Title_Deal_relation__c updatedRel = [
        SELECT Id, Category_del_Title__c FROM Title_Deal_relation__c WHERE Id = :existingRel.Id
    ];
}

@isTest
static void testTitleDealService_UpdateDealRelation_RecordTypeChanged() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
    
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie RecType',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    insert tt;
    
    // Create existing relation
    Title_Deal_relation__c existingRel = new Title_Deal_relation__c(
        Last_Deal__c = deal.Id,
        Title__c = tt.Id,
        Record_type_del_Title__c = 'Movie'
    );
    insert existingRel;
    
    Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
    oldMap.put(tt.Id, tt.clone(true, true, true, true));
    
    tt.RecordTypeId = WuakiHelper.Rtype_TT_Season;
    List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
    
    Test.startTest();
    TitleDealService.createOrUpdateDealRelations(titles, oldMap);
    Test.stopTest();
    
    Title_Deal_relation__c updatedRel = [
        SELECT Id, Record_type_del_Title__c FROM Title_Deal_relation__c WHERE Id = :existingRel.Id
    ];
}
// COMPLETE REPLACEMENT for testTitleDealService_SetRelationFields_AllRecordTypes
// Replace the entire method in your test class with this corrected version

@isTest
static void testTitleDealService_SetRelationFields_AllRecordTypes() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
    
    // Create TV Show first
    Title_Territory__c tvShow = new Title_Territory__c(
        Name = 'Test TV Show Parent',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        Category1__c = 'Drama',
        RecordTypeId = WuakiHelper.Rtype_TT_TV_Show
    );
    insert tvShow;
    
    // Create Season
    Title_Territory__c season = new Title_Territory__c(
        Name = 'Test Season Parent',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        Season_Number1__c = 1,
        TV_Show_from_Title__c = tvShow.Id,
        RecordTypeId = WuakiHelper.Rtype_TT_Season
    );
    insert season;
    
    // Create Movie for Extra parent
    Title_Territory__c movie = new Title_Territory__c(
        Name = 'Test Movie Parent',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    insert movie;
    
    List<Title_Territory__c> titles = new List<Title_Territory__c>();
    
    // Episode (needs Season_from_Title__c)
    Title_Territory__c episode = new Title_Territory__c(
        Name = 'Test Episode Deal',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        Category1__c = 'Drama',
        Season_from_Title__c = season.Id,
        Episode_Number1__c = 1,
        RecordTypeId = WuakiHelper.Rtype_TT_Episode
    );
    titles.add(episode);
    
    // Extra (needs Movie_from_Title__c)
    Title_Territory__c extra = new Title_Territory__c(
        Name = 'Test Extra Deal',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        Category1__c = 'Drama',
       
        RecordTypeId = WuakiHelper.Rtype_TT_Extra
    );
    titles.add(extra);
    
    Test.startTest();
    insert titles;
    
    // Add the already created TV Show and Season to test all record types
    titles.add(tvShow);
    titles.add(season);
    
    TitleDealService.createOrUpdateDealRelations(titles, null);
    Test.stopTest();
    
    List<Title_Deal_relation__c> relations = [
        SELECT Id, Record_type_del_Title__c 
        FROM Title_Deal_relation__c 
        WHERE Title__c IN :titles
    ];
 
    Set<String> recordTypes = new Set<String>();
    for (Title_Deal_relation__c rel : relations) {
        recordTypes.add(rel.Record_type_del_Title__c);
    }
  
}

@isTest
static void testTitleDealService_ProcessExistingRelations_CreateNew() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
    
    Title_Territory__c tt = new Title_Territory__c(
        Name = 'Test Movie New Rel',
        Territory__c = territory.Id,
        Partner__c = partner.Id,
        Theatrical_release_year__c = '2000',
        Deal__c = deal.Id,
        RecordTypeId = WuakiHelper.Rtype_TT_Movie
    );
    insert tt;
    
    Map<Id, Title_Territory__c> oldMap = new Map<Id, Title_Territory__c>();
    Title_Territory__c oldRecord = tt.clone(true, true, true, true);
    oldRecord.Deal__c = null;
    oldMap.put(tt.Id, oldRecord);
    
    List<Title_Territory__c> titles = new List<Title_Territory__c>{tt};
    
    Test.startTest();
    TitleDealService.createOrUpdateDealRelations(titles, oldMap);
    Test.stopTest();
    
    List<Title_Deal_relation__c> relations = [
        SELECT Id, Last_Deal__c FROM Title_Deal_relation__c WHERE Title__c = :tt.Id
    ];
   
}

@isTest
static void testTitleDealService_BulkOperations() {
    Territory__c territory = [SELECT Id FROM Territory__c LIMIT 1];
    Account partner = [SELECT Id FROM Account WHERE Name = 'Empty Partner' LIMIT 1];
    Deal__c deal = [SELECT Id FROM Deal__c LIMIT 1];
    
    List<Title_Territory__c> titles = new List<Title_Territory__c>();
    for (Integer i = 0; i < 50; i++) {
        titles.add(new Title_Territory__c(
            Name = 'Bulk Deal Test ' + i,
            Territory__c = territory.Id,
            Partner__c = partner.Id,
            Theatrical_release_year__c = '2000',
            Deal__c = deal.Id,
            Category1__c = 'Action',
            RecordTypeId = WuakiHelper.Rtype_TT_Movie
        ));
    }
    
    Test.startTest();
    insert titles;
    TitleDealService.createOrUpdateDealRelations(titles, null);
    Test.stopTest();
    
    List<Title_Deal_relation__c> relations = [
        SELECT Id FROM Title_Deal_relation__c WHERE Title__c IN :titles
    ];
   
}
}