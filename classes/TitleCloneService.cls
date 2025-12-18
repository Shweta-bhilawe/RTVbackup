/**
 * @description Service for cloning operations
 * @author Refactored from Title_Territory_BeforeUpdateInsert
 */
public class TitleCloneService {
    
    public static void handleCloneLogic(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        Map<Id, Title_Territory__c> titlesWithCloneChanges = new Map<Id, Title_Territory__c>();
        
        for (Title_Territory__c tt : titles) {
            if (oldMap != null) {
                Title_Territory__c oldRecord = oldMap.get(tt.Id);
                
                // Check if Clone_to has changed
                if (tt.Clone_to__c != oldRecord.Clone_to__c) {
                    Set<String> currentTerritories = new Set<String>();
                    Set<String> oldTerritories = new Set<String>();
                    
                    if (tt.Clone_to__c != null) {
                        currentTerritories.addAll(tt.Clone_to__c.split(';'));
                    }
                    
                    if (oldRecord.Clone_to__c != null) {
                        oldTerritories.addAll(oldRecord.Clone_to__c.split(';'));
                    }
                    
                    // If territories were added, clear CT_Finish_Date
                    if (currentTerritories != oldTerritories && currentTerritories.size() > 0) {
                        tt.CT_Finish_Date__c = null;
                    }
                }
                
                // Track changes for later processing
                if (tt.CT_Finish_Date__c != oldRecord.CT_Finish_Date__c || 
                    tt.Cloned_to__c != oldRecord.Cloned_to__c || 
                    tt.Clone_to__c != oldRecord.Clone_to__c) {
                    tt.Cloned_to__c = null;
                    titlesWithCloneChanges.put(tt.Id, tt);
                }
            }
        }
        
        // Process cloned title confirmations
        if (!titlesWithCloneChanges.isEmpty() && oldMap != null) {
            processClonedTitleConfirmations(titlesWithCloneChanges);
        }
    }
    
    private static void processClonedTitleConfirmations(Map<Id, Title_Territory__c> titleMap) {
        List<Title_Territory__c> clones = [
            SELECT Id, Territory_Name__c, Original_Cloned_Title__c, ID_Orzon__c
            FROM Title_Territory__c
            WHERE Original_Cloned_Title__c IN :titleMap.keySet()
        ];
        
        for (Title_Territory__c clone : clones) {
            Title_Territory__c originalTitle = titleMap.get(clone.Original_Cloned_Title__c);
            
            Set<String> clonedTo = new Set<String>();
            Set<String> cloneTo = new Set<String>();
            Set<String> clonedOrzon = new Set<String>();
            
            if (originalTitle.Cloned_to__c != null) {
                clonedTo.addAll(originalTitle.Cloned_to__c.split(';'));
            }
            
            if (originalTitle.Clone_to__c != null) {
                cloneTo.addAll(originalTitle.Clone_to__c.split(';'));
            }
            
            if (originalTitle.Cloned_in_Orzon__c != null) {
                clonedOrzon.addAll(originalTitle.Cloned_in_Orzon__c.split(';'));
            }
            
            // Add clone territory
            if (clone.ID_Orzon__c != null) {
                clonedOrzon.add(clone.Territory_Name__c);
                originalTitle.Cloned_in_Orzon__c = String.join(new List<String>(clonedOrzon), ';');
            }
            
            cloneTo.add(clone.Territory_Name__c);
            clonedTo.add(clone.Territory_Name__c);
            
            originalTitle.Clone_to__c = String.join(new List<String>(cloneTo), ';');
            originalTitle.Cloned_to__c = String.join(new List<String>(clonedTo), ';');
        }
        
        // Check if Clone_to and Cloned_to are equal
        for (Title_Territory__c tt : titleMap.values()) {
            Set<String> clonedToSet = new Set<String>();
            Set<String> cloneToSet = new Set<String>();
            
            if (tt.Cloned_to__c != null) {
                clonedToSet.addAll(tt.Cloned_to__c.split(';'));
            }
            
            if (tt.Clone_to__c != null) {
                cloneToSet.addAll(tt.Clone_to__c.split(';'));
            }
            
            tt.Clone_to_and_Cloned_to_are_equals__c = clonedToSet.equals(cloneToSet);
        }
    }
}