/**
 * @description Service for managing external IDs
 * @author Refactored from Title_Territory_BeforeUpdateInsert trigger
 */
public class TitleExternalIdService {
    
    /**
     * @description Set external IDs based on ID_Orzon__c and record type
     * @param titles List of titles to process
     * @param oldMap Map of old values (null for insert)
     */
    public static void setExternalIds(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        for (Title_Territory__c tt : titles) {
            Boolean shouldUpdate = false;
            
            if (oldMap == null) { // Insert context
                shouldUpdate = (tt.ID_Orzon__c != null && tt.ID_Orzon__c > 0);
            } else { // Update context
                Title_Territory__c oldRecord = oldMap.get(tt.Id);
                shouldUpdate = (tt.ID_Orzon__c != null && 
                              tt.ID_Orzon__c > -1 && 
                              tt.ID_Orzon__c != oldRecord.ID_Orzon__c);
                
                // Clear external ID if Orzon ID is cleared
                if ((tt.ID_Orzon__c == null || tt.ID_Orzon__c < 0) && 
                    oldRecord.External_ID__c != null) {
                    tt.External_ID__c = null;
                    continue;
                }
            }
            
            if (shouldUpdate) {
                String recordTypePrefix = getRecordTypePrefix(tt.RecordTypeId);
                String idOrzon = String.valueOf(tt.ID_Orzon__c.setScale(0));
                tt.External_ID__c = recordTypePrefix + idOrzon;
            }
        }
    }
    
    /**
     * @description Get record type prefix for external ID
     * @param recordTypeId Record type ID
     * @return Prefix string
     */
    private static String getRecordTypePrefix(Id recordTypeId) {
        if (recordTypeId == WuakiHelper.Rtype_TT_Movie) {
            return 'Movie_';
        } else if (recordTypeId == WuakiHelper.Rtype_TT_TV_Show) {
            return 'TV_Show_';
        } else if (recordTypeId == WuakiHelper.Rtype_TT_Season) {
            return 'Season_';
        } else if (recordTypeId == WuakiHelper.Rtype_TT_Episode) {
            return 'Episode_';
        } else if (recordTypeId == WuakiHelper.Rtype_TT_Extra) {
            return 'Extra_';
        }
        return '';
    }
}