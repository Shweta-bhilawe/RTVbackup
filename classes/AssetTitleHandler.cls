/** 
* File Name:   AssetTitleHandler.cls
* Description: Esta clase controla el orden de ejecución de los automatizmos desencadenados por los registros del objeto Asset_Title__c
* Copyright:   Konozca 
* @author:     Alejandra Rocha Ronderos
* Modification Log 
* =============================================================== 
*Version    Date        Author           Modification 
* 01                                   
* =============================================================== 
**/ 
public with sharing class AssetTitleHandler {

    // Recursion control flags
    private static Boolean isExecutingBeforeInsert = false;
    private static Boolean isExecutingAfterInsert = false;
    private static Boolean isExecutingBeforeUpdate = false;
    private static Boolean isExecutingAfterUpdate = false;
    private static Boolean isExecutingBeforeDelete = false;
    private static Boolean isExecutingAfterDelete = false;
    private static Boolean isExecutingUndelete = false;

    // Cached record type information
    private static Map<Id, Schema.RecordTypeInfo> recordTypeInfosById;
    private static Map<String, Id> recordTypeIdsByDeveloperName;
    
    // Static variable for titles to delete
    public static Set<Id> idTitlesBeforeDelete = new Set<Id>();
    
    // Debug mode control (can be moved to Custom Settings)
    private static final Boolean DEBUG_MODE = false;

    /**
     * Static initializer to cache record type information
     */
    static {
        initializeRecordTypeCache();
    }

    /**
     * Initialize record type cache to avoid repeated SOQL
     */
    private static void initializeRecordTypeCache() {
        recordTypeInfosById = Schema.SObjectType.Asset_Title__c.getRecordTypeInfosById();
        recordTypeIdsByDeveloperName = new Map<String, Id>();
        
        for (RecordTypeInfo rti : Schema.SObjectType.Asset_Title__c.getRecordTypeInfosByDeveloperName().values()) {
            recordTypeIdsByDeveloperName.put(rti.getDeveloperName(), rti.getRecordTypeId());
        }
    }

    /**
     * Constructor
     */
    public AssetTitleHandler(Boolean isExecuting, Integer size) {
        logDebug('AssetTitleHandler initialized with size: ' + size);
    }

    /**
     * Centralized debug logging
     */
    private static void logDebug(String message) {
        if (DEBUG_MODE) {
            System.debug(LoggingLevel.DEBUG, message);
        }
    }

    /**
     * OnBeforeInsert - Handles before insert logic
     */
    public void OnBeforeInsert(List<Asset_Title__c> newAsset, Map<ID, Asset_Title__c> newAssetMap) {
        // Recursion control
        if (isExecutingBeforeInsert) {
            logDebug('Recursion detected in OnBeforeInsert, exiting');
            return;
        }
        
        isExecutingBeforeInsert = true;
        
        try {
            logDebug('Start: OnBeforeInsert');
            
            executeBeforeInsertLogic(newAsset, newAssetMap);
            
            logDebug('End: OnBeforeInsert');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in OnBeforeInsert: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            throw e;
        } finally {
            isExecutingBeforeInsert = false;
        }
    }

    /**
     * Extracted logic for before insert
     */
    private void executeBeforeInsertLogic(List<Asset_Title__c> newAsset, Map<ID, Asset_Title__c> newAssetMap) {
        List<Asset_Title__c> assetsToSetPackages = new List<Asset_Title__c>();
        Map<String, String> minorQualityAssetVideoWithParent = new Map<String, String>();
        Map<String, Quality__mdt> qualitiesMap = new Map<String, Quality__mdt>();
        Map<ID, Partner_Cost__c> partnerCostInfoById = new Map<ID, Partner_Cost__c>();

        Set<Asset_Title__c> toAssignLanguages = new Set<Asset_Title__c>();
        Set<String> territoryName = new Set<String>();
        Set<ID> partnerCostIds = new Set<ID>();
        Set<String> formulasToCalculateLast = new Set<String>();
        Set<ID> assetPartnersToCalculateCost = new Set<ID>();
        Set<ID> assetGlobalTitleIds = new Set<ID>();

        // Collect partner cost IDs
        for (Asset_Title__c at : newAsset) {
            if (at.Partner_Cost__c != null) {
                partnerCostIds.add(at.Partner_Cost__c);
            }
        }

        // Query all required data upfront
        queryQualityMetadata(qualitiesMap);
        queryPartnerCosts(partnerCostIds, partnerCostInfoById);

        // Process assets
        for (Asset_Title__c at : newAsset) {
            try {
                processAssetBeforeInsert(at,  assetsToSetPackages, minorQualityAssetVideoWithParent,qualitiesMap,partnerCostInfoById,toAssignLanguages,territoryName,formulasToCalculateLast,assetPartnersToCalculateCost,assetGlobalTitleIds);
            } catch (Exception e) {
                at.addError('Error processing asset: ' + e.getMessage());
                logDebug('Error processing asset ID: ' + at.Id + ' - ' + e.getMessage());
            }
        }

        // Execute batch operations
        if (!assetsToSetPackages.isEmpty()) {
            logDebug('Setting partner packages for ' + assetsToSetPackages.size() + ' assets');
            AssetTitleHelper.setPartnerPackage(assetsToSetPackages);
        }

        if (!assetPartnersToCalculateCost.isEmpty()) {
            calculateAssetCosts(newAsset, assetPartnersToCalculateCost, assetGlobalTitleIds);
        }

        if (!formulasToCalculateLast.isEmpty()) {
            updateLastAssetFlags(formulasToCalculateLast, minorQualityAssetVideoWithParent);
        }
    }

    /**
     * Query quality metadata
     */
    private void queryQualityMetadata(Map<String, Quality__mdt> qualitiesMap) {
        for (Quality__mdt quality : [SELECT Order__c, API_Name__c, Improve_quality_of__c FROM Quality__mdt]) {
            qualitiesMap.put(quality.API_Name__c, quality);
        }
    }

    /**
     * Query partner costs
     */
    private void queryPartnerCosts(Set<ID> partnerCostIds, Map<ID, Partner_Cost__c> partnerCostInfoById) {
        if (!partnerCostIds.isEmpty()) {partnerCostInfoById.putAll([SELECT ID, Type_of_assets__c FROM Partner_Cost__c WHERE ID IN :partnerCostIds]);
        }
    }

     // Process individual asset before insert
    private void processAssetBeforeInsert(Asset_Title__c at,List<Asset_Title__c> assetsToSetPackages,Map<String, String> minorQualityAssetVideoWithParent,Map<String, Quality__mdt> qualitiesMap,Map<ID, Partner_Cost__c> partnerCostInfoById,Set<Asset_Title__c> toAssignLanguages,Set<String> territoryName,
        Set<String> formulasToCalculateLast,
        Set<ID> assetPartnersToCalculateCost,
        Set<ID> assetGlobalTitleIds
    ) {
        logDebug('Processing asset: ' + at);

        Boolean isAudio = (at.RecordtypeId == recordTypeIdsByDeveloperName.get('Audio'));
        Boolean isSubtitle = (at.RecordtypeId == recordTypeIdsByDeveloperName.get('Subtitle'));

        // Set formula and last asset flag
        at.Formula_to_Calculate_Last__c = String.valueOf(at.Global_Title__c) + at.Partner_Package__c +  at.Content_type__c + at.RecordtypeId + at.Language__c + at.Quality__c;
        at.Last_asset__c = true;

        // Handle territories
        Set<String> territories = new Set<String>();
        if (at.Territory__c != null) {
            territories.addAll(at.Territory__c.split(';'));
        }

        // Validate territory for standard material package
        if (at.Partner_Cost__c != null && at.RecordTypeID != AssetTitleHelper.PARTNER_PACKAGE_TYPE && partnerCostInfoById.containsKey(at.Partner_Cost__c) &&partnerCostInfoById.get(at.Partner_Cost__c).Type_of_assets__c == 'Standard material package' &&  territories.size() > 1) {
            at.Territory__c.addError('Asset\'s Partner Cost is Standard material package, can\'t be setting to more than one territory.');
            return;
        }

        // Set first territory
        if (at.first_territory__c == null && at.Territory__c != null) {
            if (at.Territory__c.contains('United Kingdom') && at.Approved_month__c == null) {
                at.first_territory__c = 'United Kingdom';
            } else {
                at.first_territory__c = at.Territory__c.split(';').get(0);
            }
        }

        // Add to package setting list if needed
        if (at.RecordTypeID != AssetTitleHelper.PARTNER_PACKAGE_TYPE && 
            at.RecordTypeID != AssetTitleHelper.COST_PACKAGE_TYPE && 
            at.Partner_Package__c == null) {
            assetsToSetPackages.add(at);
        }

        // Collect data for cost calculation
        if (at.Cost_Package__c == null && at.RecordTypeID != AssetTitleHelper.PARTNER_PACKAGE_TYPE) {
            assetPartnersToCalculateCost.add(at.Partner__c);
            if (at.First_Partner_Territory__c != null) {
                assetPartnersToCalculateCost.add(at.First_Partner_Territory__c);
            }
            assetGlobalTitleIds.add(at.Global_Title__c);
        }

        // Language assignment for audio/subtitle
        if (at.Territory__c != null && (isAudio || isSubtitle)) {
            toAssignLanguages.add(at);
            territoryName.addAll(at.Territory__c.split(';'));
        }

        // Handle quality improvements
        if (qualitiesMap.containsKey(at.Quality__c) && 
            qualitiesMap.get(at.Quality__c).Improve_quality_of__c != null) {
            processQualityImprovements(at, qualitiesMap, minorQualityAssetVideoWithParent, formulasToCalculateLast);
        }

        // CI Workflow
        if (at.RecordTypeId != AssetTitleHelper.PARTNER_PACKAGE_TYPE && 
            at.RecordTypeId != AssetTitleHelper.COST_PACKAGE_TYPE) {
            AssetTitleHelper.CIWorkflow(at, null);
        }

        formulasToCalculateLast.add(at.Formula_to_Calculate_Last__c);
    }

     //Process quality improvements
    private void processQualityImprovements(
        Asset_Title__c at,
        Map<String, Quality__mdt> qualitiesMap,
        Map<String, String> minorQualityAssetVideoWithParent,
        Set<String> formulasToCalculateLast
    ) {
        List<String> qualitiesToImprove = qualitiesMap.get(at.Quality__c).Improve_quality_of__c.split(';');
        
        for (String minorQuality : qualitiesToImprove) {
            String formulaMinorQuality = String.valueOf(at.Global_Title__c) + at.Partner_Package__c + at.Content_type__c + at.RecordtypeId + at.Language__c + minorQuality;
            
            if (!minorQualityAssetVideoWithParent.containsKey(formulaMinorQuality)) {
                minorQualityAssetVideoWithParent.put(formulaMinorQuality, at.Formula_to_Calculate_Last__c);
            }
            logDebug('formulaMinorQuality: ' + formulaMinorQuality);
            formulasToCalculateLast.add(formulaMinorQuality);
        }
    }

     //Calculate asset costs
    private void calculateAssetCosts(
        List<Asset_Title__c> assets,
        Set<ID> partnerIds,
        Set<ID> globalTitleIds
    ) {
        Map<ID, List<Partner_Cost__c>> partnersCostInfosByPartnerId = 
            AssetTitleHelper.getPartnerCostInfosByPartnerID(partnerIds);
        
        List<String> fieldsNeeded = new List<String>{'ID', 'RecordType.DeveloperName'};
        Map<ID, International_Title__c> globalTitlesInfosById = 
            new Map<ID, International_Title__c>(
                AssetTitleHelper.getInternationalTitle(globalTitleIds, fieldsNeeded)
            );
        
        AssetTitleHelper.setCostNumber(assets, partnersCostInfosByPartnerId, globalTitlesInfosById);
    }
     //Update last asset flags
    private void updateLastAssetFlags(
        Set<String> formulasToCalculateLast,
        Map<String, String> minorQualityAssetVideoWithParent
    ) {
        List<Asset_Title__c> assetsToUnmark = AssetTitleHelper.getLastAssetMatchesUnmarked(Trigger.new, new List<String>(formulasToCalculateLast), minorQualityAssetVideoWithParent);
        if (!assetsToUnmark.isEmpty()) {
            Database.SaveResult[] results = Database.update(assetsToUnmark, false);
            logDatabaseResults(results, 'Update Last Asset Flags');
        }
    }

//OnAfterInsert - Handles after insert logic
    public void OnAfterInsert(List<Asset_Title__c> newAsset, Map<ID, Asset_Title__c> newAssetMap) {
        // Recursion control
        if (isExecutingAfterInsert) {
            logDebug('Recursion detected in OnAfterInsert, exiting');
            return;
        }
        
        isExecutingAfterInsert = true;
        
        try {
            logDebug('Start: OnAfterInsert');
            
            executeAfterInsertLogic(newAsset, newAssetMap);
            
            logDebug('End: OnAfterInsert');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in OnAfterInsert: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            throw e;
        } finally {
            isExecutingAfterInsert = false;
        }
    }
//Extracted logic for after insert

    private void executeAfterInsertLogic(List<Asset_Title__c> newAsset, Map<ID, Asset_Title__c> newAssetMap) {
        List<Asset_Title__c> assetsToUpdate = new List<Asset_Title__c>();
        Set<Asset_Title__c> costPackages = new Set<Asset_Title__c>();
        Set<Asset_Title__c> partnerPackages = new Set<Asset_Title__c>();
        Set<Asset_Title__c> assetToLinkWithTitle = new Set<Asset_Title__c>();
        Set<ID> idsPartnersFromAssetsToLinkWithTitle = new Set<ID>();
        List<Asset_Title__c> videoAssets = new List<Asset_Title__c>();

        for (Asset_Title__c at : newAsset) {
            logDebug('Processing asset after insert: ' + at.ID);
            
            if (at.Cost_Package__c != null) {
                Asset_Title__c costPackage = new Asset_Title__c(Id = at.Cost_Package__c,updateAssetsNumbers__c = true);
                costPackages.add(costPackage);
            }
            
            if (at.Partner_Package__c != null) {
                Asset_Title__c partnerPackage = new Asset_Title__c(Id = at.Partner_Package__c,update_summary__c = true);
                partnerPackages.add(partnerPackage);
            }
            
            if (at.Territory__c != null) {
                idsPartnersFromAssetsToLinkWithTitle.add(at.Partner__c);
                assetToLinkWithTitle.add(at);
            }
            
            if (at.RecordTypeID == AssetTitleHelper.VIDEO_TYPE) {
                videoAssets.add(at);
            }
        }

        // Link assets with titles
        if (!assetToLinkWithTitle.isEmpty()) {
            linkAssetsWithTitles(new List<Asset_Title__c>(assetToLinkWithTitle), idsPartnersFromAssetsToLinkWithTitle);
        }

        // Update packages
        assetsToUpdate.addAll(costPackages);
        assetsToUpdate.addAll(partnerPackages);
        
        if (!assetsToUpdate.isEmpty()) {
            Database.SaveResult[] results = Database.update(assetsToUpdate, false);
            logDatabaseResults(results, 'After Insert Package Updates');
        }

        // Create additional qualities for video assets
        if (!videoAssets.isEmpty()) {
            AssetTitleHelper.createAdditionalQualities(videoAssets);
        }
    }
//Link assets with titles
    private void linkAssetsWithTitles(List<Asset_Title__c> assets, Set<ID> partnerIds) {
        Map<ID, List<Relationship_Asset_Title__c>> existingRelationships = 
            AssetTitleHelper.getMapAssetIdListRelationshipAssetTitle(assets);
        
        Map<ID, Account> partnersInfosById = 
            new Map<ID, Account>(AssetTitleHelper.getPartnersInfosByID(partnerIds));
        
        Map<ID, List<Title_Territory__c>> titlesCandidateInfosByAsset = 
            AssetTitleHelper.getMapListTitleCandidateInfosByAsset(assets);
        
        AssetTitleHelper.insertRelationshipsAssetTitle(
            assets, 
            existingRelationships, 
            titlesCandidateInfosByAsset, 
            partnersInfosById
        );
    }

     // OnBeforeUpdate - Handles before update logic
    public void OnBeforeUpdate(List<Asset_Title__c> oldAsset, List<Asset_Title__c> newAsset,  Map<ID, Asset_Title__c> oldAssetMap, Map<ID, Asset_Title__c> newAssetMap) {
        // Recursion control
        if (isExecutingBeforeUpdate) {
            logDebug('Recursion detected in OnBeforeUpdate, exiting');
            return;
        }
        
        isExecutingBeforeUpdate = true;
        
        try {
            logDebug('Start: OnBeforeUpdate');
            executeBeforeUpdateLogic(oldAsset, newAsset, oldAssetMap, newAssetMap);
            logDebug('End: OnBeforeUpdate');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in OnBeforeUpdate: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            throw e;
        } finally {
            isExecutingBeforeUpdate = false;
        }
    }

   //  * Extracted logic for before update
    private void executeBeforeUpdateLogic( List<Asset_Title__c> oldAsset,List<Asset_Title__c> newAsset,Map<ID, Asset_Title__c> oldAssetMap,Map<ID, Asset_Title__c> newAssetMap) {
        List<Asset_Title__c> assetToCreateAsset = new List<Asset_Title__c>();
        List<Asset_Title__c> assetToEditAsset = new List<Asset_Title__c>();
        List<Asset_Title__c> assetToSetCostPackage = new List<Asset_Title__c>();
        List<Asset_Title__c> assetToValidateFinishDate = new List<Asset_Title__c>();
        List<Asset_finish_date_setting__mdt> fieldsSettings = AssetTitleHelper.fieldsSettings;

        Map<ID, Partner_Cost__c> partnerCostInfoById = new Map<ID, Partner_Cost__c>();
        Set<Asset_Title__c> costPackagesUpdateAssetsNumbers = new Set<Asset_Title__c>();
        Set<Asset_Title__c> partnerPackageUpdateSummary = new Set<Asset_Title__c>();
        Set<ID> assetPartnersToCalculateCost = new Set<ID>();
        Set<ID> assetGlobalTitleIds = new Set<ID>();
        Set<ID> partnerCostIds = new Set<ID>();

        // Collect partner cost IDs
        for (Asset_Title__c at : newAsset) {
            if (at.Partner_Cost__c != null) {
                partnerCostIds.add(at.Partner_Cost__c);
            }
        }

        // Query partner costs
        if (!partnerCostIds.isEmpty()) {
            partnerCostInfoById.putAll([SELECT ID, Type_of_assets__c  FROM Partner_Cost__c WHERE ID IN :partnerCostIds]);
        }

        // Process each asset
        for (Asset_Title__c at : newAsset) {
            Asset_Title__c oldAt = oldAssetMap.get(at.ID);
            
            processAssetBeforeUpdate(at, oldAt,  partnerCostInfoById,fieldsSettings, assetToCreateAsset, assetToEditAsset, assetToSetCostPackage,assetToValidateFinishDate,costPackagesUpdateAssetsNumbers,partnerPackageUpdateSummary,assetPartnersToCalculateCost,assetGlobalTitleIds );
        }

        // Execute batch operations
        AssetTitleHelper.updateAssetsOnSaleTerritories(newAssetMap);
        
        if (!assetToValidateFinishDate.isEmpty()) {
            AssetTitleHelper.assetValidationStage(assetToValidateFinishDate);
        }
        
        if (!partnerPackageUpdateSummary.isEmpty()) {
            AssetTitleHelper.updateSummaryOfPartnerPackage(partnerPackageUpdateSummary);
        }
        
        if (!costPackagesUpdateAssetsNumbers.isEmpty()) {
            AssetTitleHelper.updateAssetsNumbersCostPackage(costPackagesUpdateAssetsNumbers);
        }
        
        if (!assetToCreateAsset.isEmpty()) {
            createAssetsFromPartnerPackageBatch(assetToCreateAsset);
        }
        
        if (!assetToEditAsset.isEmpty()) {
            editAssetsFromPartnerPackageBatch(assetToEditAsset);
        }
        
        if (!assetPartnersToCalculateCost.isEmpty()) {
            calculateAssetCosts(newAsset, assetPartnersToCalculateCost, assetGlobalTitleIds);
        }
        
        if (!assetToSetCostPackage.isEmpty()) {
            AssetTitleHelper.setCostPackage(assetToSetCostPackage);
        }
    }

    /**
     * Process individual asset before update
     */
    private void processAssetBeforeUpdate(
        Asset_Title__c at,
        Asset_Title__c oldAt,
        Map<ID, Partner_Cost__c> partnerCostInfoById,
        List<Asset_finish_date_setting__mdt> fieldsSettings,
        List<Asset_Title__c> assetToCreateAsset,
        List<Asset_Title__c> assetToEditAsset,
        List<Asset_Title__c> assetToSetCostPackage,
        List<Asset_Title__c> assetToValidateFinishDate,
        Set<Asset_Title__c> costPackagesUpdateAssetsNumbers,
        Set<Asset_Title__c> partnerPackageUpdateSummary,
        Set<ID> assetPartnersToCalculateCost,
        Set<ID> assetGlobalTitleIds
    ) {
        String recordTypeName = recordTypeInfosById.get(at.RecordTypeid).getName();
        Set<String> territories = new Set<String>();
        
        if (at.Territory__c != null) {
            territories.addAll(at.Territory__c.split(';'));
        }

        // Validate territory for standard material package
        if (at.RecordTypeID != AssetTitleHelper.PARTNER_PACKAGE_TYPE && 
            !partnerCostInfoById.isEmpty() &&
            partnerCostInfoById.containsKey(at.Partner_Cost__c) &&
            partnerCostInfoById.get(at.Partner_Cost__c).Type_of_assets__c == 'Standard material package' && 
            territories.size() > 1) {
            at.Territory__c.addError('Asset\'s Partner Cost is Standard material package, can\'t be setting to more than one territory.');
            return;
        }

        // Update first territory
        if (at.Territory__c != oldAt.Territory__c && at.Territory__c != null && (at.first_territory__c == null || (at.first_territory__c != 'United Kingdom' && at.Approved_month__c == null))) {
            if (at.Territory__c.contains('United Kingdom') && at.Approved_month__c == null) {
                at.first_territory__c = 'United Kingdom';
            } else if (at.first_territory__c == null) {
                at.first_territory__c = at.Territory__c.split(';').get(0);
            }
        }

        // Handle Partner Package updates
        if (recordTypeName == 'Partner Package') {
            if (at.update_summary__c == true) {
                partnerPackageUpdateSummary.add(at);
            }
        }

        // Handle cost calculation
        if (at.Cost_Package__c == null && at.RecordTypeID != AssetTitleHelper.PARTNER_PACKAGE_TYPE &&  at.First_Partner_Territory__c != oldAt.First_Partner_Territory__c) {
            assetPartnersToCalculateCost.add(at.Partner__c);
            if (at.First_Partner_Territory__c != null) {
                assetPartnersToCalculateCost.add(at.First_Partner_Territory__c);
            }
            assetGlobalTitleIds.add(at.Global_Title__c);
        }

        // Handle cost package setting
        if (at.Cost_Package__c == null && at.RecordTypeID != AssetTitleHelper.PARTNER_PACKAGE_TYPE && at.RecordTypeID != AssetTitleHelper.COST_PACKAGE_TYPE && at.First_Partner_Territory__c != oldAt.First_Partner_Territory__c) {
            assetToSetCostPackage.add(at);
        }

        // Handle Cost Package updates
        if (recordTypeName == 'Cost Package') {
            if (at.updateAssetsNumbers__c == true) {
                costPackagesUpdateAssetsNumbers.add(at);
            }
        }

        // Handle asset creation/editing
        if (at.RecordTypeid == recordTypeIdsByDeveloperName.get('Partner_Package')) {
            if (at.Create__c == true) {
                assetToCreateAsset.add(at);
            }
            if (at.Edit__c == true) {
                assetToEditAsset.add(at);
                at.Edit__c = false;
            }
        }

        // Check finish date changes
        Boolean finishDateIsChanged = false;
        for (Asset_finish_date_setting__mdt afdmdt : fieldsSettings) {
            if (at.get(afdmdt.Finish_Date_Field__c) != oldAt.get(afdmdt.Finish_Date_Field__c)) {
                finishDateIsChanged = true;
                break;
            }
        }

        // Validate finish date for audio/subtitle
        if ((at.Stage__c != oldAt.Stage__c || finishDateIsChanged) && (at.RecordTypeId == AssetTitleHelper.AUDIO_TYPE || at.RecordTypeId == AssetTitleHelper.SUBTITLE_TYPE)) {
            assetToValidateFinishDate.add(at);
        }

        // Handle QCF stage transitions
        if (at.Stage__c == 'Quality control final' && at.QCF_Stream_err__c != null && at.RWD_Finish_Date__c == null) {
            at.QCF_Finish_Date__c = null;at.Stage__c = 'Re-work diagnosis';
        }

        if (at.Stage__c == 'Quality control final' && at.QCF_Metadata_err__c != null && at.RWD_Finish_Date__c == null) {
            at.QCF_Finish_Date__c = null;at.Stage__c = 'Re-work diagnosis';
        }

        // CI Workflow
        if (at.RecordTypeId != AssetTitleHelper.PARTNER_PACKAGE_TYPE && 
            at.RecordTypeId != AssetTitleHelper.COST_PACKAGE_TYPE) {
            AssetTitleHelper.CIWorkflow(at, oldAt);
        }
    }

    /**
     * Create assets from partner package batch
     */
    private void createAssetsFromPartnerPackageBatch(List<Asset_Title__c> assets) {
        List<Asset_Title__c> assetsToInsert = AssetTitleHelper.createAssetsFromPartnerPackage(assets);
        if (!assetsToInsert.isEmpty()) {
            GeneralBatch gb = new GeneralBatch(assetsToInsert, 0);
            Database.executeBatch(gb, 50);
        }
    }

    /**
     * Edit assets from partner package batch
     */
    private void editAssetsFromPartnerPackageBatch(List<Asset_Title__c> assets) {
        List<Asset_Title__c> assetsToUpdate = AssetTitleHelper.editAssetsFromPartnerPackage(assets);
        if (!assetsToUpdate.isEmpty()) {
            GeneralBatch gb = new GeneralBatch(assetsToUpdate, 2);
            Database.executeBatch(gb, 50);
        }
    }

    /**
     * Log database results
     */
    private static void logDatabaseResults(Database.SaveResult[] results, String operation) {
        for (Integer i = 0; i < results.size(); i++) {
            if (!results[i].isSuccess()) {
                System.debug(LoggingLevel.ERROR, operation + ' - Error: ' + results[i]);
                System.debug(LoggingLevel.ERROR, 'Errors: ' + results[i].getErrors());
                for (Database.Error e : results[i].getErrors()) {
                    System.debug(LoggingLevel.ERROR, 'Fields: ' + e.getFields());
                    System.debug(LoggingLevel.ERROR, 'Message: ' + e.getMessage());
                    System.debug(LoggingLevel.ERROR, 'StatusCode: ' + e.getStatusCode());
                }
                System.debug(LoggingLevel.ERROR, 'ID: ' + results[i].getId());
            }
        }
    }

    /**
     * OnAfterUpdate - Handles after update logic
     */
    public void OnAfterUpdate(
        List<Asset_Title__c> oldAsset, 
        List<Asset_Title__c> newAsset, 
        Map<ID, Asset_Title__c> newAssetMap, 
        Map<ID, Asset_Title__c> oldAssetMap
    ) {
        // Recursion control
        if (isExecutingAfterUpdate) {
            logDebug('Recursion detected in OnAfterUpdate, exiting');
            return;
        }
        
        isExecutingAfterUpdate = true;
        
        try {
            logDebug('Start: OnAfterUpdate');
            
            executeAfterUpdateLogic(oldAsset, newAsset, newAssetMap, oldAssetMap);
            
            logDebug('End: OnAfterUpdate');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in OnAfterUpdate: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            throw e;
        } finally {
            isExecutingAfterUpdate = false;
        }
    }

    /**
     * Extracted logic for after update
     */
    private void executeAfterUpdateLogic(
        List<Asset_Title__c> oldAsset,
        List<Asset_Title__c> newAsset,
        Map<ID, Asset_Title__c> newAssetMap,
        Map<ID, Asset_Title__c> oldAssetMap
    ) {
        List<Asset_Title__c> assetToLinkWithTitle = new List<Asset_Title__c>();
        List<Asset_Title__c> assetToRecalculateCostFilters = new List<Asset_Title__c>();
        List<Asset_Title__c> assetToUpdateTitlesFinishDate = new List<Asset_Title__c>();
        List<Asset_finish_date_setting__mdt> fieldsSettings = AssetTitleHelper.fieldsSettings;

        Set<Asset_Title__c> assetsToUpdate = new Set<Asset_Title__c>();
        Set<Asset_Title__c> costPackages = new Set<Asset_Title__c>();
        Set<Asset_Title__c> partnerPackages = new Set<Asset_Title__c>();
        Set<ID> idsPartnersFromAssetsToLinkWithTitle = new Set<ID>();
        Set<ID> assetsIdsToDeleteRelationshipsWithTitles = new Set<ID>();
        Set<ID> assetsToUpdateFormulasOnTitles = new Set<ID>();

        for (Asset_Title__c at : newAsset) {
            Asset_Title__c oldAt = oldAssetMap.get(at.id);
            logDebug('Processing asset after update: ' + at.ID);
            
            String recordTypeName = recordTypeInfosById.get(at.RecordTypeid).getName();

            // Handle Cost Package changes
            if (oldAt.Cost_Package__c != at.Cost_Package__c) {
                if (at.Cost_Package__c != null) {
                    Asset_Title__c costPackage = new Asset_Title__c(
                        Id = at.Cost_Package__c,
                        updateAssetsNumbers__c = true
                    );
                    costPackages.add(costPackage);
                }
                if (oldAt.Cost_Package__c != null) {
                    Asset_Title__c costPackage = new Asset_Title__c(
                        Id = oldAt.Cost_Package__c,
                        updateAssetsNumbers__c = true
                    );
                    costPackages.add(costPackage);
                }
            }

            // Handle Partner Package changes
            if (oldAt.Partner_Package__c != at.Partner_Package__c) {
                if (at.Partner_Package__c != null) {
                    Asset_Title__c partnerPackage = new Asset_Title__c(
                        Id = at.Partner_Package__c,
                        update_summary__c = true
                    );
                    partnerPackages.add(partnerPackage);
                }
                if (oldAt.Partner_Package__c != null) {
                    Asset_Title__c partnerPackage = new Asset_Title__c(
                        Id = oldAt.Partner_Package__c,
                        update_summary__c = true
                    );
                    partnerPackages.add(partnerPackage);
                }
            }

            // Handle asset linking with titles
            if ((at.Update__c == true || at.Territory__c != oldAt.Territory__c) && at.Last_Asset__c == true) {
                assetToLinkWithTitle.add(at);
                idsPartnersFromAssetsToLinkWithTitle.add(at.Partner__c);
                Asset_Title__c auxAsset = new Asset_Title__c(
                    ID = at.ID,
                    Update__c = false
                );
                assetsToUpdate.add(auxAsset);
            }

            // Handle relationship deletion
            if (at.Last_Asset__c == false && 
                (at.MS_Finish_Date__c == null || at.RecordTypeID != AssetTitleHelper.VIDEO_TYPE)) {
                assetsIdsToDeleteRelationshipsWithTitles.add(at.ID);
                assetsToUpdateFormulasOnTitles.add(at.ID);
            }

            // Handle formula updates on titles
            if ((at.RecordTypeId != AssetTitleHelper.COST_PACKAGE_TYPE && 
                 at.RecordTypeID != AssetTitleHelper.PARTNER_PACKAGE_TYPE) &&
                ((at.Stage__c != oldAt.Stage__c && 
                  (at.Stage__c == 'Quality control final' || oldAt.Stage__c == 'Quality control final')) ||
                 (at.QCF_Finish_Date__c != oldAt.QCF_Finish_Date__c))) {
                assetsToUpdateFormulasOnTitles.add(at.ID);
            }

            // Handle cost filter recalculation
            if (at.first_territory__c != oldAt.first_territory__c ||
                at.Cost_number__c != oldAt.Cost_number__c ||
                at.Type_of_Cost__c != oldAt.Type_of_Cost__c ||
                at.Last_asset__c != oldAt.Last_asset__c ||
                at.Burnt_audio__c != oldAt.Burnt_audio__c ||
                at.Quality__c != oldAt.Quality__c ||
                at.Territory__c != oldAt.Territory__c) {
                assetToRecalculateCostFilters.add(at);
            }

            // Handle finish date updates
            Boolean finishDateIsChanged = false;
            for (Asset_finish_date_setting__mdt afdmdt : fieldsSettings) {
                if (at.get(afdmdt.Finish_Date_Field__c) != oldAt.get(afdmdt.Finish_Date_Field__c)) {
                    finishDateIsChanged = true;
                    break;
                }
            }

            if (finishDateIsChanged) {
                assetToUpdateTitlesFinishDate.add(at);
            }
        }

        // Link assets with titles
        if (!assetToLinkWithTitle.isEmpty()) {
            logDebug('Linking assets with titles');
            linkAssetsWithTitles(assetToLinkWithTitle, idsPartnersFromAssetsToLinkWithTitle);
        }

        // Update packages
        assetsToUpdate.addAll(costPackages);
        assetsToUpdate.addAll(partnerPackages);
        
        if (!assetsToUpdate.isEmpty()) {
            Database.SaveResult[] results = Database.update(new List<Asset_Title__c>(assetsToUpdate), true);
            logDatabaseResults(results, 'After Update Package Updates');
        }

        // Delete relationships
        if (!assetsIdsToDeleteRelationshipsWithTitles.isEmpty()) {
            List<Relationship_Asset_Title__c> relationshipsToDelete = [
                SELECT ID 
                FROM Relationship_Asset_Title__c 
                WHERE Asset_Title__c IN :assetsIdsToDeleteRelationshipsWithTitles
            ];
            if (!relationshipsToDelete.isEmpty()) {
                Database.DeleteResult[] deleteResults = Database.delete(relationshipsToDelete, false);
                logDeleteResults(deleteResults, 'Delete Relationships');
            }
        }

        // Recalculate cost filters
        if (!assetToRecalculateCostFilters.isEmpty()) {
            AssetTitleHelper.recalculateCostOfFilterTile(assetToRecalculateCostFilters, null);
        }

        // Update formulas on titles
        if (!assetsToUpdateFormulasOnTitles.isEmpty()) {
            AssetTitleHelper.sendTitleToRecalculateFormulasFromAssets(assetsToUpdateFormulasOnTitles);
        }

        // Update end dates on titles
        if (!assetToUpdateTitlesFinishDate.isEmpty()) {
            List<Title_Territory__c> titlesToUpdate = AssetTitleHelper.updateEndDatesOnTitles(assetToUpdateTitlesFinishDate);
            if (!titlesToUpdate.isEmpty()) {
                Database.SaveResult[] results = Database.update(titlesToUpdate, false);
                logDatabaseResults(results, 'Update End Dates on Titles');
            }
        }
    }

    /**
     * Log delete results
     */
    private static void logDeleteResults(Database.DeleteResult[] results, String operation) {
        for (Database.DeleteResult result : results) {
            if (!result.isSuccess()) {
                System.debug(LoggingLevel.ERROR, operation + ' - Error: ' + result);
                for (Database.Error e : result.getErrors()) {
                    System.debug(LoggingLevel.ERROR, 'Message: ' + e.getMessage());
                    System.debug(LoggingLevel.ERROR, 'StatusCode: ' + e.getStatusCode());
                }
            }
        }
    }

    /**
     * OnBeforeDelete - Handles before delete logic
     */
    public void onBeforeDelete(List<Asset_Title__c> oldAsset, Map<ID, Asset_Title__c> oldAssetMap) {
        // Recursion control
        if (isExecutingBeforeDelete) {
            logDebug('Recursion detected in onBeforeDelete, exiting');
            return;
        }
        
        isExecutingBeforeDelete = true;
        
        try {
            logDebug('Start: onBeforeDelete');
            
            for (Relationship_Asset_Title__c r : [SELECT Title__c FROM Relationship_Asset_Title__c  WHERE Asset_Title__c IN :oldAsset]) {
                idTitlesBeforeDelete.add(r.Title__c);
            }
            
            logDebug('End: onBeforeDelete');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in onBeforeDelete: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            throw e;
        } finally {
            isExecutingBeforeDelete = false;
        }
    }

     // OnAfterDelete - Handles after delete logic
    public void OnAfterDelete(List<Asset_Title__c> oldAsset, Map<ID, Asset_Title__c> oldAssetMap) {
        // Recursion control
        if (isExecutingAfterDelete) {
            logDebug('Recursion detected in OnAfterDelete, exiting');
            return;
        }
        
        isExecutingAfterDelete = true;
        
        try {
            logDebug('Start: OnAfterDelete');
            
            executeAfterDeleteLogic(oldAsset, oldAssetMap);
            
            logDebug('End: OnAfterDelete');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in OnAfterDelete: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            throw e;
        } finally {
            isExecutingAfterDelete = false;
        }
    }

     // Extracted logic for after delete

    private void executeAfterDeleteLogic(List<Asset_Title__c> oldAsset, Map<ID, Asset_Title__c> oldAssetMap) {
        List<Asset_Title__c> assetsToUpdate = new List<Asset_Title__c>();
        Set<Asset_Title__c> costPackages = new Set<Asset_Title__c>();
        Set<Asset_Title__c> partnerPackages = new Set<Asset_Title__c>();

        for (Asset_Title__c at : oldAsset) {
            logDebug('Processing deleted asset: ' + at.ID);
            
            if (at.Cost_Package__c != null) {
                Asset_Title__c costPackage = new Asset_Title__c(
                    Id = at.Cost_Package__c,
                    updateAssetsNumbers__c = true
                );
                costPackages.add(costPackage);
            }

            if (at.Partner_Package__c != null) {
                Asset_Title__c partnerPackage = new Asset_Title__c(Id = at.Partner_Package__c,update_summary__c = true);
                partnerPackages.add(partnerPackage);
            }
        }

        assetsToUpdate.addAll(costPackages);
        assetsToUpdate.addAll(partnerPackages);

        if (!assetsToUpdate.isEmpty()) {
            Database.SaveResult[] results = Database.update(assetsToUpdate, false);
            logDatabaseResults(results, 'After Delete Package Updates');
        }

        AssetTitleHelper.recalculateCostOfFilterTile(new List<Asset_Title__c>(), idTitlesBeforeDelete);
    }
  
     // OnUndelete - Handles undelete logic

    public void OnUndelete(List<Asset_Title__c> newAsset, Map<ID, Asset_Title__c> newAssetMap) {
        // Recursion control
        if (isExecutingUndelete) {
            logDebug('Recursion detected in OnUndelete, exiting');
            return;
        }
        
        isExecutingUndelete = true;
        
        try {
            logDebug('Start: OnUndelete');
            
            executeUndeleteLogic(newAsset, newAssetMap);
            
            logDebug('End: OnUndelete');
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in OnUndelete: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            throw e;
        } finally {
            isExecutingUndelete = false;
        }
    }

// Extracted logic for undelete
    private void executeUndeleteLogic(List<Asset_Title__c> newAsset, Map<ID, Asset_Title__c> newAssetMap) {
        List<Asset_Title__c> assetsToUpdate = new List<Asset_Title__c>();
        Set<Asset_Title__c> costPackages = new Set<Asset_Title__c>();
        Set<Asset_Title__c> partnerPackages = new Set<Asset_Title__c>();
        List<Asset_Title__c> assetToRecalculateCostFilters = new List<Asset_Title__c>();

        for (Asset_Title__c at : newAsset) {
            logDebug('Processing undeleted asset: ' + at.ID);
            
            if (at.Cost_Package__c != null) {
                Asset_Title__c costPackage = new Asset_Title__c(
                    Id = at.Cost_Package__c,
                    updateAssetsNumbers__c = true
                );
                costPackages.add(costPackage);
            }

            if (at.Partner_Package__c != null) {
                Asset_Title__c partnerPackage = new Asset_Title__c(Id = at.Partner_Package__c,update_summary__c = true);
                partnerPackages.add(partnerPackage);
            }

            if (at.first_territory__c != null && at.Cost_number__c != null && at.Type_of_Cost__c != null) {
                assetToRecalculateCostFilters.add(at);
            }
        }

        assetsToUpdate.addAll(costPackages);
        assetsToUpdate.addAll(partnerPackages);

        if (!assetsToUpdate.isEmpty()) {
            Database.SaveResult[] results = Database.update(assetsToUpdate, false);
            logDatabaseResults(results, 'After Undelete Package Updates');
        }

        if (!assetToRecalculateCostFilters.isEmpty()) {
            AssetTitleHelper.recalculateCostOfFilterTile(assetToRecalculateCostFilters, null);
        }
    }
}