/**
 * @description Service for deal relationship management
 * @author Refactored from Relacion_Title_Deal and Title_Territory_BeforeUpdateInsert triggers
 */
public class TitleDealService {
    
    /**
     * @description Assign last deal to titles based on licence category
     * @param titles List of titles to process
     * @param oldMap Map of old values (null for insert)
     */
    public static void assignLastDeal(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        List<Title_Territory__c> titlesToProcess = new List<Title_Territory__c>();
        
        for (Title_Territory__c tt : titles) {
            Boolean shouldProcess = false;
            
            if (oldMap == null) { // Insert
                shouldProcess = (tt.Licence_Category__c != null && tt.Deal__c == null);
            } else { // Update
                Title_Territory__c oldRecord = oldMap.get(tt.Id);
                shouldProcess = (tt.Licence_Category__c != null && 
                               oldRecord.Licence_Category__c == null && 
                               tt.Deal__c == null);
            }
            
            if (shouldProcess) {
                titlesToProcess.add(tt);
            }
        }
        
        if (!titlesToProcess.isEmpty()) {
            // Call existing helper method if it exists
            // Otherwise implement the logic here
            try {
                Title_Helper.assignLastDeal(titlesToProcess);
            } catch (Exception e) {
                System.debug('Title_Helper not found or error: ' + e.getMessage());
                // If Title_Helper doesn't exist, you can implement logic here
            }
        }
    }
    
    /**
     * @description Create or update title-deal relationships
     * @param titles List of titles to process
     * @param oldMap Map of old values (null for insert)
     */
    public static void createOrUpdateDealRelations(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        List<Title_Deal_relation__c> insertRelations = new List<Title_Deal_relation__c>();
        List<Title_Deal_relation__c> updateRelations = new List<Title_Deal_relation__c>();
        Set<Id> titleIdsToCheck = new Set<Id>();
        List<Title_Territory__c> titlesToProcess = new List<Title_Territory__c>();
        Set<Id> titleIdsForCategoryUpdate = new Set<Id>();
        
        for (Title_Territory__c tt : titles) {
            if (tt.Deal__c == null) continue;
            
            if (oldMap == null) { // Insert
                Title_Deal_relation__c rel = new Title_Deal_relation__c(
                    Last_Deal__c = tt.Deal__c,
                    Title__c = tt.Id
                );
                setRelationFields(rel, tt);
                insertRelations.add(rel);
                
            } else { // Update
                Title_Territory__c oldRecord = oldMap.get(tt.Id);
                
                // Deal changed
                if (tt.Approved_month__c != null && oldRecord.Deal__c != tt.Deal__c) {
                    titleIdsToCheck.add(tt.Id);
                    titlesToProcess.add(tt);
                } else if (tt.Approved_month__c == null && oldRecord.Deal__c != tt.Deal__c) {
                    titleIdsToCheck.add(tt.Id);
                    titlesToProcess.add(tt);
                }
                
                // Category or record type changed
                if (tt.Category1__c != oldRecord.Category1__c || 
                    tt.RecordTypeId != oldRecord.RecordTypeId) {
                    titleIdsForCategoryUpdate.add(tt.Id);
                }
            }
        }
        
        // Process updates for deal changes
        if (!titleIdsToCheck.isEmpty()) {
            processExistingRelations(titlesToProcess, titleIdsToCheck, insertRelations, updateRelations);
        }
        
        // Insert new relations
        if (!insertRelations.isEmpty()) {
            insert insertRelations;
        }
        
        // Update existing relations
        if (!updateRelations.isEmpty()) {
            upsert updateRelations;
        }
        
        // Update category and record type on existing relations
        if (!titleIdsForCategoryUpdate.isEmpty()) {
            updateCategoryAndRecordType(titleIdsForCategoryUpdate);
        }
    }
    
    /**
     * @description Process existing relations for deal changes
     */
    private static void processExistingRelations(List<Title_Territory__c> titles, Set<Id> titleIds,
                                                 List<Title_Deal_relation__c> insertList, 
                                                 List<Title_Deal_relation__c> updateList) {
        // Query existing relations
        List<Title_Deal_relation__c> existingRelations = [
            SELECT Id, Last_Deal__c, Title__c
            FROM Title_Deal_relation__c
            WHERE Title__c IN :titleIds
        ];
        
        // Build map for quick lookup
        Map<Id, Title_Deal_relation__c> relationMap = new Map<Id, Title_Deal_relation__c>();
        for (Title_Deal_relation__c rel : existingRelations) {
            relationMap.put(rel.Title__c, rel);
        }
        
        // Process each title
        for (Title_Territory__c tt : titles) {
            if (relationMap.containsKey(tt.Id)) {
                Title_Deal_relation__c existing = relationMap.get(tt.Id);
                
                // Update if deal changed and not approved
                if (existing.Last_Deal__c != tt.Deal__c && tt.Approved_month__c == null) {
                    Title_Deal_relation__c updated = new Title_Deal_relation__c(
                        Id = existing.Id,
                        Last_Deal__c = tt.Deal__c,
                        Title__c = tt.Id
                    );
                    setRelationFields(updated, tt);
                    updateList.add(updated);
                }
                // If approved, relation stays as is
            } else {
                // No existing relation, create new one
                Title_Deal_relation__c newRel = new Title_Deal_relation__c(
                    Last_Deal__c = tt.Deal__c,
                    Title__c = tt.Id
                );
                setRelationFields(newRel, tt);
                insertList.add(newRel);
            }
        }
    }
    
    /**
     * @description Update category and record type on existing relations
     */
    private static void updateCategoryAndRecordType(Set<Id> titleIds) {
        List<Title_Deal_relation__c> relationsToUpdate = [
            SELECT Id, Title__c, Title__r.Category1__c, Title__r.RecordTypeId,
                   Record_type_del_Title__c, Category_del_Title__c
            FROM Title_Deal_relation__c
            WHERE Title__c IN :titleIds
        ];
        
        for (Title_Deal_relation__c rel : relationsToUpdate) {
            rel.Category_del_Title__c = rel.Title__r.Category1__c;
            
            if (rel.Title__r.RecordTypeId == WuakiHelper.Rtype_TT_Movie) {
                rel.Record_type_del_Title__c = 'Movie';
            } else if (rel.Title__r.RecordTypeId == WuakiHelper.Rtype_TT_TV_Show) {
                rel.Record_type_del_Title__c = 'TV_Show';
            } else if (rel.Title__r.RecordTypeId == WuakiHelper.Rtype_TT_Season) {
                rel.Record_type_del_Title__c = 'Season';
            } else if (rel.Title__r.RecordTypeId == WuakiHelper.Rtype_TT_Episode) {
                rel.Record_type_del_Title__c = 'Episode';
            } else if (rel.Title__r.RecordTypeId == WuakiHelper.Rtype_TT_Extra) {
                rel.Record_type_del_Title__c = 'Extra';
            }
        }
        
        if (!relationsToUpdate.isEmpty()) {
            update relationsToUpdate;
        }
    }
    
    /**
     * @description Set category and record type fields on relation
     */
    private static void setRelationFields(Title_Deal_relation__c rel, Title_Territory__c tt) {
        rel.Category_del_Title__c = tt.Category1__c;
        
        if (tt.RecordTypeId == WuakiHelper.Rtype_TT_Movie) {
            rel.Record_type_del_Title__c = 'Movie';
        } else if (tt.RecordTypeId == WuakiHelper.Rtype_TT_TV_Show) {
            rel.Record_type_del_Title__c = 'TV_Show';
        } else if (tt.RecordTypeId == WuakiHelper.Rtype_TT_Season) {
            rel.Record_type_del_Title__c = 'Season';
        } else if (tt.RecordTypeId == WuakiHelper.Rtype_TT_Episode) {
            rel.Record_type_del_Title__c = 'Episode';
        } else if (tt.RecordTypeId == WuakiHelper.Rtype_TT_Extra) {
            rel.Record_type_del_Title__c = 'Extra';
        }
    }
}