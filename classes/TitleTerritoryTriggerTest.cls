/**
 * @description       : 
 * @author            : -
 * @group             : 
 * @last modified on  : 10-06-2023
 * @last modified by  : alejandra.rocha@konozca.com
 * Modifications Log 
 * Ver   Date         Author                        Modification
 * 1.0   10-15-2020   alejandra.rocha@konozca.com   Initial Version
* Modification Log 
* =============================================================== 
*Version    Date        Author           Modification 
* 01        01/09/2023                    fix                           
* =============================================================== 
**/ 
@isTest
public with sharing class TitleTerritoryTriggerTest {

    @TestSetup
    static void setup(){
        insert TestDataFactory.createOrzonConnection();
        insert new create_assets_automatically__c (Create_depending_on_title__c  = true);
        Territory__c territory = new Territory__c(
            Country_language__c = 'Spanish',
            Market_id__c = 2,
            Market_Code__c = 'es',
            Name = 'Spain'
        );
        insert territory;

		Account globalPartner = new Account(
            Name = 'Test Partner',
            Category__c = 'Global Partner',
            Territory1__c = territory.Id,
            HD_Material_Cost__c = 0,
            SD_Material_Cost__c = 0,
            UHD_Material_Cost__c = 0,
            Integration_type__c = 'ingestion',
            Taxes__c = 0,
            Deductions__c = 0
        );
		insert globalPartner;

		Account partner = new Account(
            Name = 'Test Partner',
            ParentId = globalPartner.Id,
            Territory1__c = territory.Id,
            HD_Material_Cost__c = 0,
            SD_Material_Cost__c = 0,
            UHD_Material_Cost__c = 0,
            Integration_type__c = 'ingestion',
            Taxes__c = 0,
            Deductions__c = 0
        );
		insert partner;

        Partner_Cost__c partnerCost = new Partner_Cost__c (
            Assets__c = 'Audio;Metadata;Subtitle;Preview;Video;Cost Package;Partner Package',
            Content_types__c = 'Apply all',
            Cost__c = 666,
            Partner__c = partner.ID,
            Quality__c = 'SD;HD;FHD;UHD-SDR;UHD-HDR;UHD-DV',
            System_key__c = 'Apply all',
            Territories__c = 'Serbia;Austria;Italy;Germany',
            Title_Type__c = 'Movie;Extra;TvShow;Season;Episode',
            Type_of_assets__c = 'Multicountry assets',
            Type_of_Cost__c = 'Assets cost'
        );

        insert partnerCost;

        International_Title__c globalTitle = new International_Title__c(
            Year__c = '2019',
            Version__c = 'Normal edition'
        );
        insert globalTitle;

        Title_Territory__c territoryTitle = new Title_Territory__c(
            Partner__c = partner.Id,
            Territory__c = territory.Id,
            International_title__c = globalTitle.Id,
            Audio__c = 'Spanish',
            Quality1__c = 'HD',
            Approved_month__c = System.today(),
            Theatrical_release_year__c = '1993'
        );
		insert territoryTitle;
    }

    @IsTest
    static void deleteTitles (){
        List<Title_Territory__c> titles_to_delete = new List<Title_Territory__c> ([
            SELECT ID, RecordTypeID, Orzon_ID__c, Market_Code_1__c 
            FROM Title_Territory__c
        ]); 

        delete titles_to_delete;
    }
    @IsTest
    static void testMetadataWithTerritoryAssignment() {
        Title_Territory__c territoryTitle = [SELECT Id, Approved_month__c,Partner__r.ParentId,ID_Orzon__c, Territory__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Partner__c FROM Title_Territory__c];
        Partner_Cost__c partnerCost = [Select id FROM Partner_Cost__c limit 1];
        Asset_Title__c metadata = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.METADATA_TYPE,
            Language__c = territoryTitle.Territory__r.Country_language__c,
            Territory__c = 'Serbia',
            Global_Title__c = territoryTitle.International_Title__c,
            Partner__c = territoryTitle.Partner__r.ParentId,
            Partner_Cost__c = partnerCost.id
        );
        insert metadata;

        Test.startTest();

        territoryTitle.ID_Orzon__c = 0;
        update territoryTitle;
        Test.stopTest();

        String territory = [SELECT Territory__c
            FROM Asset_Title__c 
            WHERE RecordTypeID = :AssetTitleHelper.METADATA_TYPE
            AND Global_Title__c = :territoryTitle.International_Title__c
            AND Language__c = :territoryTitle.Territory__r.Country_language__c
            AND Partner__c = :territoryTitle.Partner__r.ParentId].Territory__c;
    }
    @IsTest
    static void testMetadataWithoutTerritoryAssignment() {
        Title_Territory__c territoryTitle = [SELECT Id, Approved_month__c,Partner__r.ParentId,ID_Orzon__c, Territory__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Partner__c FROM Title_Territory__c];
        Asset_Title__c metadata = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.METADATA_TYPE,
            Language__c = territoryTitle.Territory__r.Country_language__c,
            Global_Title__c = territoryTitle.International_Title__c,
            Partner__c = territoryTitle.Partner__r.ParentId
        );
        insert metadata;

        Test.startTest();
        territoryTitle.ID_Orzon__c = 0;
        update territoryTitle;
        Test.stopTest();

        String territory = [SELECT Territory__c
            FROM Asset_Title__c 
            WHERE RecordTypeID = :AssetTitleHelper.METADATA_TYPE
            AND Global_Title__c = :territoryTitle.International_Title__c
            AND Language__c = :territoryTitle.Territory__r.Country_language__c
            AND Partner__c = :territoryTitle.Partner__r.ParentId].Territory__c;

        System.assert(territory == null);
    }
    @IsTest
    static void testMetadataTerritoryAssigned() {
        Title_Territory__c territoryTitle = [SELECT Id, Approved_month__c,Partner__r.ParentId,ID_Orzon__c, Territory__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Partner__c FROM Title_Territory__c];
        Partner_Cost__c partnerCost = [Select id FROM Partner_Cost__c limit 1];
        Asset_Title__c metadata = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.METADATA_TYPE,
            Language__c = territoryTitle.Territory__r.Country_language__c,
            Territory__c = territoryTitle.Territory__r.Name,
            Global_Title__c = territoryTitle.International_Title__c,
            Partner__c = territoryTitle.Partner__r.ParentId,
            Partner_Cost__c = partnerCost.id
        );
        insert metadata;

        Test.startTest();
        territoryTitle.ID_Orzon__c = 0;
        territoryTitle.create_assets__c = true;
        update territoryTitle;
        Test.stopTest();
    }
    @IsTest
    static void testMetadataTerritoryCreation() {
        Title_Territory__c territoryTitle = [SELECT Id, ID_Orzon__c,Approved_month__c,Partner__r.ParentId, Territory__c, Territory__r.Name, Territory__r.Country_language__c, Preview_Category__c, International_Title__c, Partner__c, Instructins_Preview__c, Comments_Preview__c, Transition_only__c, Promotional_video_end_date__c, Promotional_video_start_date__c FROM Title_Territory__c];
        
        Integer metadataCount = [SELECT count()
            FROM Asset_Title__c 
            WHERE RecordTypeID = :AssetTitleHelper.METADATA_TYPE
            AND Global_Title__c = :territoryTitle.International_Title__c
            AND Language__c = :territoryTitle.Territory__r.Country_language__c
            AND Partner__c = :territoryTitle.Partner__r.ParentId];
        System.assertEquals(metadataCount, 0);

        Test.startTest();
        territoryTitle.ID_Orzon__c = 0;
        update territoryTitle;
        Test.stopTest();        
    }
    @IsTest
    static void testMetadataTerritoryCreationAndModification() {
        Title_Territory__c territoryTitle = [SELECT Id, ID_Orzon__c,Approved_month__c, Partner__r.ParentId,Territory__c, Partner__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Preview_Category__c, Instructins_Preview__c, Comments_Preview__c, Transition_only__c, Promotional_video_end_date__c, Promotional_video_start_date__c FROM Title_Territory__c];

        Territory__c modificationTerritory = new Territory__c(
            Country_language__c = 'Spanish',
            Market_id__c = 1,
            Market_Code__c = 'it',
            Name = 'Italy'
        );
        insert modificationTerritory;
        Title_Territory__c modificationTitle = new Title_Territory__c (
            Partner__c = territoryTitle.Partner__c,
            Territory__c = modificationTerritory.Id,
            International_title__c = territoryTitle.International_title__c,
            Approved_month__c = System.today(),
            Theatrical_release_year__c = '1993'
        );
        insert modificationTitle;

        Integer metadataCount = [SELECT count()
            FROM Asset_Title__c 
            WHERE RecordTypeID = :AssetTitleHelper.METADATA_TYPE
            AND Global_Title__c = :territoryTitle.International_Title__c
            AND Language__c = :territoryTitle.Territory__r.Country_language__c
            AND Partner__c = :territoryTitle.Partner__c];
        System.assertEquals(metadataCount, 0);

        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        titles.add(territoryTitle);
        titles.add(modificationTitle);

        Test.startTest();
        for (Integer i = 0; i < titles.size(); i++) {
            titles[i].ID_Orzon__c = i;
        }
        update titles;
        Test.stopTest();
    }
    @IsTest
    static void testAudioCreation() {
        Title_Territory__c territoryTitle = [SELECT Id, Audio__c, Partner__r.ParentId, ID_Orzon__c, Territory__c, Partner__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Preview_Category__c, Instructins_Preview__c, Comments_Preview__c, Transition_only__c, Promotional_video_end_date__c, Promotional_video_start_date__c FROM Title_Territory__c];
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        titles.add(territoryTitle);
        System.assertEquals(0, [SELECT count()
            FROM Asset_Title__c 
            WHERE RecordTypeID = :AssetTitleHelper.AUDIO_TYPE
            AND Global_Title__c = :territoryTitle.International_Title__c
            AND Language__c = 'Italian'
            AND Partner__c = :territoryTitle.Partner__r.ParentId]);

        Test.startTest();
        for (Integer i = 0; i < titles.size(); i++) {
            titles[i].Audio__c = 'Italian';
        }
        update titles;
        Test.stopTest();     
    }
    @IsTest
    static void testSubtitleCreation() {
        Title_Territory__c territoryTitle = [SELECT Id, Audio__c, Partner__r.ParentId, Subtitles__c, ID_Orzon__c, Territory__c, Partner__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Preview_Category__c, Instructins_Preview__c, Comments_Preview__c, Transition_only__c, Promotional_video_end_date__c, Promotional_video_start_date__c FROM Title_Territory__c];
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        titles.add(territoryTitle);
        System.assertEquals(0, [SELECT count()
            FROM Asset_Title__c 
            WHERE RecordTypeID = :AssetTitleHelper.SUBTITLE_TYPE
            AND Global_Title__c = :territoryTitle.International_Title__c
            AND Language__c = 'Italian'
            AND Partner__c = :territoryTitle.Partner__r.ParentId]);

        Test.startTest();
        for (Integer i = 0; i < titles.size(); i++) {
            titles[i].Subtitles__c = 'Italian';
        }
        update titles;
        Test.stopTest();
    }
    @IsTest
    static void testSubtitleExists() {
        Title_Territory__c territoryTitle = [SELECT Id, Audio__c,Partner__r.ParentId, Subtitles__c, ID_Orzon__c, Territory__c, Partner__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Preview_Category__c, Instructins_Preview__c, Comments_Preview__c, Transition_only__c, Promotional_video_end_date__c, Promotional_video_start_date__c FROM Title_Territory__c];
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        Partner_Cost__c partnerCost = [Select id FROM Partner_Cost__c limit 1];
        titles.add(territoryTitle);

        Territory__c territory = new Territory__c(
            Country_language__c = 'German',
            Market_id__c = 3,
            Market_Code__c = 'de',
            Name = 'Germany'
        );
        insert territory;
        Title_Territory__c newTitle = new Title_Territory__c(
            Partner__c = territoryTitle.Partner__c,
            Territory__c = territory.Id,
            International_title__c = territoryTitle.International_title__c,
            Theatrical_release_year__c = '1993'
        );
		insert newTitle;
        newTitle.Subtitles__c = 'German';
        titles.add(newTitle);

        List<Asset_Title__c> subtitles = new List<Asset_Title__c>();
        subtitles.add(new Asset_Title__c(
            RecordTypeID = AssetTitleHelper.SUBTITLE_TYPE,
            Global_Title__c = territoryTitle.International_Title__c,
            Language__c = 'Italian',
            Partner__c = territoryTitle.Partner__r.ParentId,
            Partner_Cost__c = partnerCost.id
        ));
        subtitles.add(new Asset_Title__c(
            RecordTypeID = AssetTitleHelper.SUBTITLE_TYPE,
            Global_Title__c = territoryTitle.International_Title__c,
            Language__c = 'German',
            Partner__c = territoryTitle.Partner__r.ParentId,
            Territory__c = 'Austria',
            Partner_Cost__c = partnerCost.id
        ));
        insert subtitles;
        System.assertEquals(1, [SELECT count()
            FROM Asset_Title__c 
            WHERE RecordTypeID = :AssetTitleHelper.SUBTITLE_TYPE
            AND Global_Title__c = :territoryTitle.International_Title__c
            AND Language__c = 'Italian'
            AND Partner__c = :territoryTitle.Partner__r.ParentId]);

        Test.startTest();
        for (Integer i = 0; i < titles.size(); i++) {
            titles[i].Subtitles__c = (titles[i].Subtitles__c != null ? titles[i].Subtitles__c + ';': '') + 'Italian';
        }
        update titles;
        Test.stopTest();
    }
    @isTest
    static void testVideoAssetAssignmentToNewMaxQuality() {
        Title_Territory__c territoryTitle = [SELECT Id, Audio__c,Partner__r.ParentId, Subtitles__c, ID_Orzon__c, Territory__c, Partner__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Preview_Category__c, Instructins_Preview__c, Comments_Preview__c, Transition_only__c, Promotional_video_end_date__c, Promotional_video_start_date__c FROM Title_Territory__c];

        Territory__c territory = new Territory__c(
            Country_language__c = 'German',
            Market_id__c = 3,
            Market_Code__c = 'de',
            Name = 'Germany'
        );
        insert territory;

        Title_Territory__c newTerritoryTitle = new Title_Territory__c(
            Partner__c = territoryTitle.Partner__c,
            Territory__c = territory.Id,
            International_title__c = territoryTitle.International_title__c,
            Audio__c = 'Spanish',
            Quality1__c = 'FHD',
            Theatrical_release_year__c = '1993'
        );
        
        System.assertEquals(0, [SELECT count() 
                                FROM Relationship_Asset_Title__c
                                WHERE Asset_Title__c in (SELECT Id
                                                        FROM Asset_Title__c
                                                        WHERE Quality__c = 'FHD' AND
                                                            Global_Title__c = :territoryTitle.International_Title__c AND
                                                            Partner__c = :territoryTitle.Partner__r.ParentId)]);

        Test.startTest();
        insert newTerritoryTitle;
        Test.stopTest();
    }
    @isTest
    static void testVideoAssetAssignmentToUpdatedQuality() {
        Title_Territory__c territoryTitle = [SELECT Id, Audio__c, Partner__r.ParentId,Subtitles__c, ID_Orzon__c, Territory__c, Partner__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Preview_Category__c, Instructins_Preview__c, Comments_Preview__c, Transition_only__c, Promotional_video_end_date__c, Promotional_video_start_date__c FROM Title_Territory__c];

        Territory__c territory = new Territory__c(
            Country_language__c = 'German',
            Market_id__c = 3,
            Market_Code__c = 'de',
            Name = 'Germany'
        );
        insert territory;

        Title_Territory__c newTerritoryTitle = new Title_Territory__c(
            Partner__c = territoryTitle.Partner__c,
            Territory__c = territory.Id,
            International_title__c = territoryTitle.International_title__c,
            Audio__c = 'Spanish',
            Quality1__c = 'SD',
            Theatrical_release_year__c = '1993'
        );
        insert newTerritoryTitle;
        
        System.assertEquals(0, [SELECT count() 
                                FROM Relationship_Asset_Title__c
                                WHERE Asset_Title__c in (SELECT Id
                                                        FROM Asset_Title__c
                                                        WHERE Quality__c = 'UHD-SDR' AND
                                                            Global_Title__c = :territoryTitle.International_Title__c AND
                                                            Partner__c = :territoryTitle.Partner__r.ParentId)]);

        Test.startTest();
        newTerritoryTitle.Quality1__c = 'UHD-SDR';
        update newTerritoryTitle;
        Test.stopTest();

    }
    @isTest
    static void testVideoAssetAssignmentToExistingMaxQuality() {
        Title_Territory__c territoryTitle = [SELECT Id, Audio__c, Partner__r.ParentId,Subtitles__c, ID_Orzon__c, Territory__c, Partner__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Preview_Category__c, Instructins_Preview__c, Comments_Preview__c, Transition_only__c, Promotional_video_end_date__c, Promotional_video_start_date__c FROM Title_Territory__c];

        Territory__c territory = new Territory__c(
            Country_language__c = 'German',
            Market_id__c = 3,
            Market_Code__c = 'de',
            Name = 'Germany'
        );
        insert territory;

        Title_Territory__c newTerritoryTitle = new Title_Territory__c(
            Partner__c = territoryTitle.Partner__c,
            Territory__c = territory.Id,
            International_title__c = territoryTitle.International_title__c,
            Audio__c = 'Spanish',
            Quality1__c = 'SD',
            Theatrical_release_year__c = '1993'
        );
        
        
        Test.startTest();
        insert newTerritoryTitle;
        Test.stopTest();

    }
    @isTest
    static void testPreviewCreation() {
        Title_Territory__c territoryTitle = [SELECT Id, Audio__c,Partner__r.ParentId, Subtitles__c, ID_Orzon__c, Territory__c, Partner__c, Territory__r.Name, Territory__r.Country_language__c, International_Title__c, Preview_Category__c, Instructins_Preview__c, Comments_Preview__c, Transition_only__c, Promotional_video_end_date__c, Promotional_video_start_date__c FROM Title_Territory__c];

        System.assertEquals(0, [SELECT count()
            FROM Asset_Title__c 
            WHERE RecordTypeID = :AssetTitleHelper.PREVIEW_TYPE
            AND Global_Title__c = :territoryTitle.International_Title__c
            AND Partner__c = :territoryTitle.Partner__r.ParentId]);

        Test.startTest();
        territoryTitle.TV_Plus__c = true;
        update territoryTitle;
        Test.stopTest();
        
    }
    @isTest
    static void testPartnerPackageCreationFromVideoAsset() {
        Title_Territory__c territoryTitle = [SELECT Id, Partner__r.ParentId,Partner__c, International_Title__c FROM Title_Territory__c];

        Test.startTest();
        territoryTitle.Quality1__c = 'FHD';
        update territoryTitle;
        Test.stopTest();
    }
    @isTest 
    static void partner2subtitlesEnglish(){
        Account partner = new Account();
        partner.Name = 'Test Partner Local';
        partner.Territory1__c =[Select ID, market_code__c  From Territory__c Where Name='Spain'].ID;        
        partner.Category__c ='Content Major';
        partner.Coverage__c ='Local';
        partner.ParentId = TestDataFactory.createPartner().ID;
        partner.Number_of_subtitles__c = '2 Subtitles';
        partner.Number_of_audios__c = '2 Audios';
        partner.Integration_type__c = 'ingestion';
        partner.Taxes__c = 0;
        partner.Deductions__c = 0;
        insert partner;

        Title_Territory__c movie = TestDataFactory.createTitles(1, partner.ID, 'Movie').get(0);      

        insert movie;

    }
    @istest static void partnerNumberOfSubtitlesAll(){
        Account partner = new Account();
        partner.Name = 'Test Partner Local';
        partner.Territory1__c =[Select ID, market_code__c  From Territory__c Where Name='Spain'].ID;   
        partner.Category__c ='Content Major';
        partner.Coverage__c ='Local';
        partner.ParentId = TestDataFactory.createPartner().ID;
        partner.Number_of_subtitles__c = 'All Subtitles';
        partner.Number_of_audios__c = 'All Audios';
        partner.Integration_type__c = 'ingestion';
        partner.Taxes__c = 0;
        partner.Deductions__c = 0;
        insert partner;

        Title_Territory__c movie = TestDataFactory.createTitles(1, partner.ID, 'Movie').get(0);      

        insert movie;
    }
    @istest static void AVODStartDate(){
        Account partner = new Account();
        partner.Name = 'Test Partner Local';
        partner.Territory1__c =[Select ID, market_code__c  From Territory__c Where Name='Spain'].ID;        
        partner.Category__c ='Content Major';
        partner.Coverage__c ='Local';
        partner.ParentId = TestDataFactory.createPartner().ID;
        partner.Number_of_subtitles__c = 'All Subtitles';
        partner.Number_of_audios__c = 'All Audios';
        partner.All_Audios_on_titles__c = 'Spanish';
        partner.All_Subtitles_on_titles__c = 'Spanish';
        partner.Integration_type__c = 'ingestion';
        partner.Taxes__c = 0;
        partner.Deductions__c = 0;
        insert partner;

        Title_Territory__c movie = TestDataFactory.createTitles(1, partner.ID, 'Movie').get(0);      
        movie.AVOD_start_date__c = Date.today();
        movie.Licence_category__c = 'VOD';
        insert movie;

        movie.Update_Asset_Formulas__c = true;
        update movie;
    }
    @isTest static void setAssetFormulas (){
        Partner_Cost__c partnerCost = [Select id FROM Partner_Cost__c limit 1];

        Account partner = new Account();
            partner.Name = 'Test Partner Local';
            partner.Territory1__c =[Select ID, market_code__c  From Territory__c Where Name='Spain'].ID;        
            partner.Category__c ='Content Major';
            partner.Coverage__c ='Local';
            partner.ParentId = TestDataFactory.createPartner().ID;     
            partner.Integration_type__c = 'ingestion';
            partner.Taxes__c = 0;
            partner.Deductions__c = 0;   
        insert partner;
        partnerCost.partner__c = partner.id;
        update partnerCost;

        International_title__c globalTitle = new International_title__c();
            globalTitle.Year__c='1993';
            globalTitle.RecordTypeId = InternationalTitleHelper.MOVIE_RECORD_TYPE_ID;
            globalTitle.Name =  'test assetFirstTerritoryUnitedKingdom';
        insert globalTitle;

        Asset_Title__c partnerpackage = new Asset_Title__c();
            partnerpackage.RecordTypeId = AssetTitleHelper.PARTNER_PACKAGE_TYPE;        
            partnerpackage.Partner__c = TestDataFactory.createPartner().ID;
            partnerpackage.Global_Title__c = globalTitle.ID;
        insert partnerpackage;


        Asset_Title__c video = new Asset_Title__c();
            video.RecordTypeId = AssetTitleHelper.VIDEO_TYPE;        
            video.Partner__c = TestDataFactory.createPartner().ID;
            video.Global_Title__c = globalTitle.ID;
            video.Partner_Package__c = partnerpackage.ID;
            video.Quality__c = 'SD';            
            video.Content_Type__c = 'Feature';
            video.Partner_Cost__c = partnerCost.id; 
            video.Last_Asset__c = true;
        insert video;

        Asset_Title__c Audio = new Asset_Title__c();
            Audio.RecordTypeId = AssetTitleHelper.AUDIO_TYPE;        
            Audio.Partner__c = TestDataFactory.createPartner().ID;
            Audio.Global_Title__c = globalTitle.ID;
            Audio.Partner_Package__c = partnerpackage.ID;         
            Audio.Content_Type__c = 'Feature';
            Audio.Partner_Cost__c = partnerCost.id; 
            Audio.language__c = 'English'; 
            Audio.Last_Asset__c = true;
        insert Audio;

        Asset_Title__c subtitle = new Asset_Title__c();
            subtitle.RecordTypeId = AssetTitleHelper.SUBTITLE_TYPE;        
            subtitle.Partner__c = TestDataFactory.createPartner().ID;
            subtitle.Global_Title__c = globalTitle.ID;
            subtitle.Partner_Package__c = partnerpackage.ID;         
            subtitle.Content_Type__c = 'Feature';
            subtitle.Partner_Cost__c = partnerCost.id; 
            subtitle.language__c = 'English'; 
            subtitle.Last_Asset__c = true;
        insert subtitle;

        Asset_Title__c metadata = new Asset_Title__c(
            RecordTypeId = AssetTitleHelper.METADATA_TYPE,
            Language__c = 'English',
            Territory__c = 'Spain',
            Global_Title__c = globalTitle.ID,
            Partner__c = TestDataFactory.createPartner().ID,
            Partner_Cost__c = partnerCost.id
        );
        insert metadata;

        Title_Territory__c movie = TestDataFactory.createTitles(1, partner.ID, 'Movie').get(0);   
        movie.International_Title__c = globalTitle.ID;
      
        insert movie;

        movie.Approved_month__c = Date.today();  
        movie.NFS_Finish_Date__c = Date.newInstance(2018, 4, 24);        
        movie.MH_Finish_date__c  = Date.newInstance(2018, 4, 24);
      
        update movie;
        test.startTest();
        Relationship_Asset_Title__c rel = new Relationship_Asset_Title__c();
            rel.Title__c = movie.ID;
            rel.Asset_Title__c = video.ID;            
        insert rel;

        rel.Approved_month__c = Date.today();
        
        update rel;        
       
        video.MH_Finish_date__c  = Date.newInstance(2018, 4, 24);       
        video.Stage__c = 'Quality control final';   
        update video;
        
        movie.Update_Asset_Formulas__c=true;
  
        update movie;
        test.stopTest();
    }
    @istest static void lastFilter(){
        Filter__c filter = new Filter__c();
		filter.Name = 'Test Filter';

		insert filter;

        Account partner = new Account();
        partner.Name = 'Test Partner Local';
        partner.Territory1__c =[Select ID, market_code__c  From Territory__c Where Name='Spain'].ID;    
        partner.Category__c ='Content Major';
        partner.Coverage__c ='Local';
        partner.ParentId = TestDataFactory.createPartner().ID;  
        partner.Integration_type__c = 'ingestion';
        partner.Taxes__c = 0;
        partner.Deductions__c = 0;      
        insert partner;

        Title_Territory__c movie = TestDataFactory.createTitles(1, partner.ID, 'Movie').get(0);  
        movie.Last_Filter__c = filter.ID;
        insert movie;
    }

    @isTest static void getAssetsToUpdateQCFFinishDate(){
        Account partner = new Account();
            partner.Name = 'Test Partner Local';
            partner.Territory1__c =[Select ID, market_code__c  From Territory__c Where Name='Spain'].ID;        
            partner.Category__c ='Content Major';
            partner.Coverage__c ='Local';
            partner.ParentId = TestDataFactory.createPartner().ID;  
            partner.Integration_type__c = 'ingestion';
            partner.Taxes__c = 0;
            partner.Deductions__c = 0;      
        insert partner;


        International_title__c globalTitle = new International_title__c();
            globalTitle.Year__c='1993';
            globalTitle.RecordTypeId = InternationalTitleHelper.MOVIE_RECORD_TYPE_ID;
            globalTitle.Name =  'test assetFirstTerritoryUnitedKingdom';
        insert globalTitle;

        Asset_Title__c partnerpackage = new Asset_Title__c();
            partnerpackage.RecordTypeId = AssetTitleHelper.PARTNER_PACKAGE_TYPE;        
            partnerpackage.Partner__c = TestDataFactory.createPartner().ID;
            partnerpackage.Global_Title__c = globalTitle.ID;
        insert partnerpackage;


        Asset_Title__c video = new Asset_Title__c();
            video.RecordTypeId = AssetTitleHelper.VIDEO_TYPE;        
            video.Partner__c = TestDataFactory.createPartner().ID;
            video.Global_Title__c = globalTitle.ID;
            video.Partner_Package__c = partnerpackage.ID;
            video.Quality__c = 'SD';
        insert video;

        List<Title_Territory__c> titles = TestDataFactory.createTitles(1, partner.ID, 'Movie');
        Title_Territory__c movie = titles.get(0);          
        insert movie;

        Relationship_Asset_Title__c rel = new Relationship_Asset_Title__c();
            rel.Title__c = movie.ID;
            rel.Asset_Title__c = video.ID;

        insert rel;

        TitleTerritoryHelper.getAssetsToUpdateQCFFinishDate(titles);
    }

    @isTest static void generarExtras(){
        Account partner = new Account();
        partner.Name = 'Test Partner Local';
        partner.Territory1__c =[Select ID, market_code__c  From Territory__c Where Name='Spain'].ID;      
        partner.Category__c ='Content Major';
        partner.Coverage__c ='Local';
        partner.ParentId = TestDataFactory.createPartner().ID;
        partner.Number_of_subtitles__c = 'All Subtitles';
        partner.Number_of_audios__c = 'All Audios';
        partner.All_Audios_on_titles__c = 'Spanish';
        partner.All_Subtitles_on_titles__c = 'Spanish';
        partner.Integration_type__c = 'ingestion';
        partner.Taxes__c = 0;
        partner.Deductions__c = 0;
        insert partner;

        Title_Territory__c movie = TestDataFactory.createTitles(1, partner.ID, 'Movie').get(0);      
        movie.AVOD_start_date__c = Date.today();
        movie.Number_of_extras__c = 1;
        insert movie;
    }

    @isTest static void TitleUpdateChilds(){
        Account partner = new Account();
        partner.Name = 'Test Partner Local';
        partner.Territory1__c =[Select ID, market_code__c  From Territory__c Where Name='Spain'].ID;        
        partner.Category__c ='Content Major';
        partner.Coverage__c ='Local';
        partner.ParentId = TestDataFactory.createPartner().ID;
        partner.Number_of_subtitles__c = 'All Subtitles';
        partner.Number_of_audios__c = 'All Audios';
        partner.All_Audios_on_titles__c = 'Spanish';
        partner.All_Subtitles_on_titles__c = 'Spanish';
        partner.Integration_type__c = 'ingestion';
        partner.Taxes__c = 0;
        partner.Deductions__c = 0;
        insert partner;

        Title_Territory__c tvshow = TestDataFactory.createTitles(1, partner.ID, 'TVShow').get(0);      
        tvshow.ID_Orzon__c = null;
        tvshow.Orzon_ID__c = null;
        insert tvshow;

        Title_Territory__c season = TestDataFactory.createTitles(1, partner.ID, 'Season').get(0);      
        season.ID_Orzon__c = null;
        season.Orzon_ID__c = null;
        insert season;

        Title_Territory__c episode = TestDataFactory.createTitles(1, partner.ID, 'Episode').get(0);      
        episode.ID_Orzon__c = null;
        episode.Orzon_ID__c = null;
        insert episode;
        test.startTest();
        tvshow.Proposed_clone_to__c = 'Austria';
        update tvshow;
        test.stopTest();

    }
    private static boolean correctDataOnCreation(Asset_Title__c metadata, Title_Territory__c title) {
        return metadata.RecordTypeId == AssetTitleHelper.METADATA_TYPE &&
        metadata.Language__c == title.Territory__r.Country_Language__c &&
        metadata.Global_Title__c == title.International_title__c &&
        metadata.Partner__c == title.Partner__c &&
        metadata.Preview_Category__c == title.Preview_Category__c &&
        metadata.Instructions_Preview__c == title.Instructins_Preview__c &&
        metadata.Preview_Content_Description__c == title.Comments_Preview__c &&
        metadata.Transition_only__c == title.Transition_only__c &&
        metadata.Promotional_video_end_date__c == title.Promotional_video_end_date__c &&
        metadata.Promotional_video_start_date__c == title.Promotional_video_start_date__c;
    }

    @isTest static void TitleUpdateParents(){
        Account partner = new Account();
        partner.Name = 'Test Partner Local';
        partner.Territory1__c =[Select ID, market_code__c  From Territory__c Where Name='Spain'].ID;       
        partner.Category__c ='Content Major';
        partner.Coverage__c ='Local';
        partner.ParentId = TestDataFactory.createPartner().ID;
        partner.Number_of_subtitles__c = 'All Subtitles';
        partner.Number_of_audios__c = 'All Audios';
        partner.All_Audios_on_titles__c = 'Spanish';
        partner.All_Subtitles_on_titles__c = 'Spanish';
        partner.Integration_type__c = 'ingestion';
        partner.Taxes__c = 0;
        partner.Deductions__c = 0;
        insert partner;

        Title_Territory__c tvshow = TestDataFactory.createTitles(1, partner.ID, 'TVShow').get(0);      
        tvshow.ID_Orzon__c = null;
        tvshow.Orzon_ID__c = null;
        insert tvshow;

        Title_Territory__c season = TestDataFactory.createTitles(1, partner.ID, 'Season').get(0);      
        season.ID_Orzon__c = null;
        season.Orzon_ID__c = null;
        insert season;

        Title_Territory__c episode = TestDataFactory.createTitles(1, partner.ID, 'Episode').get(0);      
        episode.ID_Orzon__c = null;
        episode.Orzon_ID__c = null;
        
        episode.Stage_Feature__c = 'Quality control final';
        episode.Stage_Metadata__c = 'Quality control final';
        episode.Stage_Trailer__c = 'Quality control final';
        episode.Progress_Feature1__c = 1;
        episode.Progress_Metadata1__c = 1;
        episode.Progress_Trailer1__c = 1;
        episode.Approved_month__c = Date.today();
        episode.NFS_Finish_Date__c = Date.newInstance(2018, 4, 24);
        episode.NSM_Finish_Date__c = Date.newInstance(2018, 4, 24);
        episode.MH_Finish_date__c  = Date.newInstance(2018, 4, 24);
        episode.MS_Finish_date__c = Date.newInstance(2018, 4, 24);
        episode.QC_Finish_date__c = Date.newInstance(2018, 4, 24);
        episode.MF_Finish_Date__c = Date.newInstance(2018, 4, 24);
        episode.TH_Finish_Date__c = Date.newInstance(2018, 4, 24);
        episode.TMS_Finish_Date__c = Date.newInstance(2018, 4, 24);
        episode.TQC_WM_Finish_Date__c = Date.newInstance(2018, 4, 24);
        episode.TMF_Finish_Date__c = Date.newInstance(2018, 4, 24);
        episode.MDE_Finish_Date__c = Date.newInstance(2018, 4, 24);
        episode.MDI_Finish_Date__c = Date.newInstance(2018, 4, 24);
        episode.QCF_Finish_Date__c = Date.newInstance(2018, 4, 24);
        insert episode;
        test.startTest();      

        episode.State__c = 'accepted';

        update episode;
        test.stopTest();

    }
}