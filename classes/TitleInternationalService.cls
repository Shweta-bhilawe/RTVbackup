/**
 * @description Service for international title management
 * @author Refactored from Title_Territory_InfoToInternacional
 */
public class TitleInternationalService {
    
    public static void handleInternationalRelations(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        Map<Id, International_title__c> internationalTitlesToUpdate = new Map<Id, International_title__c>();
        Set<Id> internationalTitleIds = new Set<Id>();
        
        for (Title_Territory__c tt : titles) {
            if (tt.International_title__c != null) {
                internationalTitleIds.add(tt.International_title__c);
            }
        }
        
        if (!internationalTitleIds.isEmpty()) {
            List<International_title__c> intTitles = [
                SELECT Id FROM International_title__c WHERE Id IN :internationalTitleIds
            ];
            
            for (International_title__c it : intTitles) {
                it.Update__c = true;
                internationalTitlesToUpdate.put(it.Id, it);
            }
            
            if (!internationalTitlesToUpdate.isEmpty()) {
                Database.update(internationalTitlesToUpdate.values(), false);
            }
        }
    }
}