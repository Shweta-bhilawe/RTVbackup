/**
 * @description Service for partner and lab management
 * @author Refactored from Title_Territory_BeforeUpdateInsert trigger
 */
public class TitlePartnerService {
    
    /**
     * @description Handle partner and lab partner assignments
     * @param titles List of titles to process
     * @param oldMap Map of old values (null for insert)
     */
    public static void handlePartnerAssignments(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        Set<Id> partnerIds = new Set<Id>();
        List<Title_Territory__c> titlesToProcess = new List<Title_Territory__c>();
        
        for (Title_Territory__c tt : titles) {
            Boolean shouldProcess = false;
            
            if (oldMap == null) { // Insert context
                if (tt.Partner__c != null) {
                    shouldProcess = true;
                }
            } else { // Update context
                Title_Territory__c oldRecord = oldMap.get(tt.Id);
                if ((tt.Partner__c != null && tt.Partner__c != oldRecord.Partner__c) || 
                    tt.Update_Lab_Partner_Candidates__c == true) {
                    // Clear lab partner fields when partner changes
                    tt.Lab_Partner1__c = null;
                    tt.Lab_Partner_Candidate__c = '';
                    tt.Update_Lab_Partner_Candidates__c = false;
                    shouldProcess = true;
                }
            }
            
            if (shouldProcess && tt.Partner__c != null) {
                partnerIds.add(tt.Partner__c);
                titlesToProcess.add(tt);
            }
        }
        
        if (!partnerIds.isEmpty()) {
            processLabPartnerAssignments(titlesToProcess, partnerIds);
        }
    }
    
    /**
     * @description Process lab partner assignments based on partner
     * @param titles List of titles to process
     * @param partnerIds Set of partner IDs
     */
    private static void processLabPartnerAssignments(List<Title_Territory__c> titles, Set<Id> partnerIds) {
        // Query all lab partners for the given partners
        List<Partner_Lab__c> labPartners = [
            SELECT Id, Name, Partner__c, Lab__c, Lab__r.Name 
            FROM Partner_Lab__c 
            WHERE Partner__c IN :partnerIds
        ];
        
        // Build map of partner to list of lab partners
        Map<Id, List<Partner_Lab__c>> partnerLabMap = new Map<Id, List<Partner_Lab__c>>();
        
        for (Partner_Lab__c pl : labPartners) {
            if (!partnerLabMap.containsKey(pl.Partner__c)) {
                partnerLabMap.put(pl.Partner__c, new List<Partner_Lab__c>());
            }
            partnerLabMap.get(pl.Partner__c).add(pl);
        }
        
        // Assign lab partners to titles
        for (Title_Territory__c tt : titles) {
            if (partnerLabMap.containsKey(tt.Partner__c)) {
                List<Partner_Lab__c> candidates = partnerLabMap.get(tt.Partner__c);
                
                if (candidates.size() == 1) {
                    // Only one lab partner - auto-assign
                    tt.Lab_Partner_Candidate__c = candidates[0].Lab__r.Name;
                    tt.Lab_Partner1__c = candidates[0].Lab__c;
                    System.debug('Lab partner auto-assigned: ' + candidates[0].Lab__r.Name);
                } else {
                    // Multiple lab partners - show candidates for manual selection
                    tt.Lab_Partner1__c = null;
                    tt.Lab_Partner_Candidate__c = '';
                    for (Partner_Lab__c candidate : candidates) {
                        tt.Lab_Partner_Candidate__c += candidate.Lab__r.Name + '; ';
                    }
                    System.debug('Multiple lab partner candidates: ' + tt.Lab_Partner_Candidate__c);
                }
            }
        }
    }
}