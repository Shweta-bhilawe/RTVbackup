/**
 * @description Service for external system synchronization
 * @author Refactored from Title_Territory_AfterUpdate_AfterInsert
 */
public class TitleSyncService {
    
    public static void syncExternalSystems(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        List<Title_Territory__c> syncOrzon = new List<Title_Territory__c>();
        List<Title_Territory__c> syncAvails = new List<Title_Territory__c>();
        List<Title_Territory__c> updateAvailsId = new List<Title_Territory__c>();
        
        for (Title_Territory__c tt : titles) {
            if (oldMap == null) { // Insert
                if (tt.ID_Orzon__c != null) {
                    syncOrzon.add(tt);
                    if (tt.Avails_ID__c != null) {
                        syncAvails.add(tt);
                    }
                }
            } else { // Update
                Title_Territory__c oldRecord = oldMap.get(tt.Id);
                
                if ((tt.Orzon_ID__c != oldRecord.Orzon_ID__c && tt.Orzon_ID__c != null) ||
                    (tt.ID_Orzon__c != oldRecord.ID_Orzon__c && tt.ID_Orzon__c != null)) {
                    syncOrzon.add(tt);
                }
                
                if (tt.ID_Orzon__c != null && tt.Avails_ID__c != null && 
                    (oldRecord.Avails_ID__c == null || tt.ID_Orzon__c != oldRecord.ID_Orzon__c)) {
                    syncAvails.add(tt);
                }
                
                if (tt.ID_Orzon__c != null && tt.Avails_ID__c != oldRecord.Avails_ID__c && 
                    oldRecord.Avails_ID__c != null) {
                    updateAvailsId.add(tt);
                }
            }
        }
        
        if (!syncOrzon.isEmpty() || !syncAvails.isEmpty()) {
            TitleWSSync.insertExternalkeys(syncAvails, syncOrzon);
        }
        
        if (!updateAvailsId.isEmpty()) {
            Database.executeBatch(new BatchWSSyncOrzon(10, updateAvailsId));
        }
    }
}