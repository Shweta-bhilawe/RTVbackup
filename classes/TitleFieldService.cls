/**
 * @description Service for field updates and calculations
 * @author Refactored from Title_Territory_BeforeUpdateInsert trigger
 */
public class TitleFieldService {
    
    /**
     * @description Set territory-related fields
     * @param titles List of titles to process
     * @param oldMap Map of old values (null for insert)
     */
    public static void setTerritoryFields(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        for (Title_Territory__c tt : titles) {
            // Set territory name
            tt.Territory1__c = tt.Territory_Name__c;
            
            // Set TV Show from Season for Episodes
            if (tt.RecordTypeId == WuakiHelper.Rtype_TT_Episode) {
                tt.TV_Show_from_Title__c = tt.TV_Show_ID_from_Season__c;
            }
        }
    }
    
    /**
     * @description Calculate number of audios from Audio__c field
     * @param titles List of titles to process
     */
    public static void calculateNumberOfAudios(List<Title_Territory__c> titles) {
        for (Title_Territory__c tt : titles) {
            if (tt.Audio__c != null) {
                // Count semicolon-separated values
                tt.Number_of_audios__c = tt.Audio__c.split(';').size();
            }
        }
    }
}