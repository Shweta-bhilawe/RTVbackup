/**
 * @description Main handler for Title_Territory__c trigger
 *              COMPLETE VERSION - Calls ALL services
 * @author Refactored from 14 legacy triggers
 */
public class TitleTerritoryTriggerHandler extends TriggerHandler {
    
    private List<Title_Territory__c> newRecords;
    private List<Title_Territory__c> oldRecords;
    private Map<Id, Title_Territory__c> newMap;
    private Map<Id, Title_Territory__c> oldMap;
    
    /**
     * @description Constructor - initializes trigger context variables
     */
    public TitleTerritoryTriggerHandler() {
        super();
        this.newRecords = (List<Title_Territory__c>) Trigger.new;
        this.oldRecords = (List<Title_Territory__c>) Trigger.old;
        this.newMap = (Map<Id, Title_Territory__c>) Trigger.newMap;
        this.oldMap = (Map<Id, Title_Territory__c>) Trigger.oldMap;
    }
    
    /**
     * @description BEFORE INSERT logic
     */
    protected override void beforeInsert() {
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.beforeInsert START ===');
        
        try {
            // 1. Set names from Orzon_Title__c (Orzon_title trigger)
            TitleNameService.setTitleNames(newRecords);
            
            // 2. Set external IDs (Title_Territory_BeforeUpdateInsert trigger)
            TitleExternalIdService.setExternalIds(newRecords, null);
            
            // 3. Calculate Target Publication Date (ActualizarTPD trigger)
            TitleDateService.calculateTargetPublicationDate(newRecords);
            
            // 4. Set territory fields (Title_Territory_BeforeUpdateInsert trigger)
            TitleFieldService.setTerritoryFields(newRecords, null);
            
            // 5. Calculate number of audios (Title_Territory_BeforeUpdateInsert trigger)
            TitleFieldService.calculateNumberOfAudios(newRecords);
            
            // 6. Handle partner assignments (Title_Territory_BeforeUpdateInsert trigger)
            TitlePartnerService.handlePartnerAssignments(newRecords, null);
            
            // 7. Initialize CI Workflow (CI_workflow trigger)
            WorkflowService.initializeWorkflow(newRecords, null);
            
            // 8. Handle cloning logic (Title_Territory_BeforeUpdateInsert trigger)
            TitleCloneService.handleCloneLogic(newRecords, null);
            
            // 9. Handle update orders (Title_Territory_BeforeUpdateInsert trigger)
            TitleUpdateOrderService.handleUpdateOrders(newRecords, null);
            
            // 10. Assign last deal if needed (Title_Territory_BeforeUpdateInsert trigger)
            TitleDealService.assignLastDeal(newRecords, null);
            
            // 11. Validate TV Plus dates (Previews_WorkFlow trigger)
            WorkflowService.validateTVPlusDates(newRecords);
            
            System.debug('Successfully processed ' + newRecords.size() + ' records');
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in beforeInsert: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack Trace: ' + e.getStackTraceString());
            throw e;
        }
        
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.beforeInsert END ===');
    }
    
    /**
     * @description BEFORE UPDATE logic
     */
    protected override void beforeUpdate() {
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.beforeUpdate START ===');
        
        try {
            // 1. Update names if Orzon title changed (Orzon_title trigger)
            TitleNameService.setTitleNames(newRecords);
            
            // 2. Update external IDs (Title_Territory_BeforeUpdateInsert trigger)
            TitleExternalIdService.setExternalIds(newRecords, oldMap);
            
            // 3. Recalculate Target Publication Date (ActualizarTPD trigger)
            TitleDateService.calculateTargetPublicationDate(newRecords);
            TitleDateService.handleStartDateCalculations(newRecords, oldMap);
            
            // 4. Update territory fields (Title_Territory_BeforeUpdateInsert trigger)
            TitleFieldService.setTerritoryFields(newRecords, oldMap);
            
            // 5. Calculate number of audios (Title_Territory_BeforeUpdateInsert trigger)
            TitleFieldService.calculateNumberOfAudios(newRecords);
            
            // 6. Handle partner changes (Title_Territory_BeforeUpdateInsert trigger)
            TitlePartnerService.handlePartnerAssignments(newRecords, oldMap);
            
            // 7. Process CI Workflow changes (CI_workflow trigger)
            WorkflowService.processWorkflowChanges(newRecords, oldMap);
            
            // 8. Update owners (Update_Owner trigger)
            TitleOwnerService.updateOwners(newRecords, oldMap);
            
            // 9. Handle DSF stage changes (DSFChangeStage trigger)
            WorkflowService.handleDSFStageChanges(newRecords, oldMap);
            
            // 10. Handle cloning updates (Title_Territory_BeforeUpdateInsert trigger)
            TitleCloneService.handleCloneLogic(newRecords, oldMap);
            
            // 11. Handle update orders (Title_Territory_BeforeUpdateInsert trigger)
            TitleUpdateOrderService.handleUpdateOrders(newRecords, oldMap);
            
            // 12. Assign last deal if needed (Title_Territory_BeforeUpdateInsert trigger)
            TitleDealService.assignLastDeal(newRecords, oldMap);
            
            // 13. Validate TV Plus dates (Previews_WorkFlow trigger)
            WorkflowService.validateTVPlusDates(newRecords);
            
            // 14. Handle massive cost creation (TT_Create_Massive_Cost trigger)
            if (!System.isFuture() && !System.isBatch()) {
                TitleCostService.handleMassiveCosts(newRecords);
            }
            
            System.debug('Successfully processed ' + newRecords.size() + ' records');
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in beforeUpdate: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack Trace: ' + e.getStackTraceString());
            throw e;
        }
        
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.beforeUpdate END ===');
    }
    
    /**
     * @description AFTER INSERT logic
     */
    protected override void afterInsert() {
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.afterInsert START ===');
        
        try {
            // 1. Generate child titles - episodes and extras (Generar_Titles trigger)
            if (!Test.isRunningTest()) {
                TitleGenerationService.generateChildTitles(newRecords);
            }
            
            // 2. Generate costs (Generar_Costes trigger)
            TitleCostService.generateCosts(newRecords, null);
            
            // 3. Create title-deal relations (Relacion_Title_Deal trigger)
            TitleDealService.createOrUpdateDealRelations(newRecords, null);
            
            // 4. Handle international title relationships (Title_Territory_InfoToInternacional trigger)
            TitleInternationalService.handleInternationalRelations(newRecords, null);
            
            // 5. Sync with external systems (Title_Territory_AfterUpdate_AfterInsert trigger)
            if (!Test.isRunningTest() && !System.isFuture() && !System.isBatch()) {
                TitleSyncService.syncExternalSystems(newRecords, null);
            }
            
            System.debug('After insert completed for ' + newRecords.size() + ' records');
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in afterInsert: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack Trace: ' + e.getStackTraceString());
            // Don't throw - allow record to be created
        }
        
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.afterInsert END ===');
    }
    
    /**
     * @description AFTER UPDATE logic
     */
    protected override void afterUpdate() {
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.afterUpdate START ===');
        
        try {
            // 1. Generate costs if needed (Generar_Costes trigger)
            TitleCostService.generateCosts(newRecords, oldMap);
            
            // 2. Update title-deal relations (Relacion_Title_Deal trigger)
            TitleDealService.createOrUpdateDealRelations(newRecords, oldMap);
            
            // 3. Handle international title updates (Title_Territory_InfoToInternacional trigger)
            TitleInternationalService.handleInternationalRelations(newRecords, oldMap);
            
            // 4. Update child records - seasons, episodes (Title_Territory_AfterUpdate_AfterInsert trigger)
            TitleGenerationService.updateChildRecords(newRecords, oldMap);
            
            // 5. Sync with external systems (Title_Territory_AfterUpdate_AfterInsert trigger)
            if (!Test.isRunningTest() && !System.isFuture() && !System.isBatch()) {
                TitleSyncService.syncExternalSystems(newRecords, oldMap);
            }
            
            System.debug('After update completed for ' + newRecords.size() + ' records');
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in afterUpdate: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack Trace: ' + e.getStackTraceString());
            // Don't throw - allow record to be updated
        }
        
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.afterUpdate END ===');
    }
    
    /**
     * @description AFTER DELETE logic
     */
    protected override void afterDelete() {
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.afterDelete START ===');
        
        try {
            // Handle international title cleanup (Title_Territory_InfoToInternacional trigger)
            TitleInternationalService.handleInternationalRelations(oldRecords, oldMap);
            
            System.debug('After delete completed for ' + oldRecords.size() + ' records');
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in afterDelete: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack Trace: ' + e.getStackTraceString());
            // Don't throw - allow record to be deleted
        }
        
        System.debug(LoggingLevel.INFO, '=== TitleTerritoryTriggerHandler.afterDelete END ===');
    }
}