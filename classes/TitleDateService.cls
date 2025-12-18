/**
 * @description Service for date calculations
 * @author Refactored from ActualizarTPD and Title_Territory_BeforeUpdateInsert triggers
 */
public class TitleDateService {
    
    /**
     * @description Calculate Target Publication Date from various start dates
     * @param titles List of titles to process
     */
    public static void calculateTargetPublicationDate(List<Title_Territory__c> titles) {
        for (Title_Territory__c tt : titles) {
            Date targetDate = null;
            
            // Collect all possible start dates
            Map<String, Date> dates = new Map<String, Date>{
                'VOD_start_date__c' => tt.VOD_start_date__c,
                'SVOD_start_date__c' => tt.SVOD_start_date__c,
                'EST_start_date__c' => tt.EST_start_date__c,
                'PVOD_start_date__c' => tt.PVOD_start_date__c,
                'PREORDER_start_date__c' => tt.PREORDER_start_date__c
            };
            
            // Find the earliest date
            for (Date d : dates.values()) {
                if (d != null) {
                    if (targetDate == null || d < targetDate) {
                        targetDate = d;
                    }
                }
            }
            
            // Set target publication date if we found a date
            if (targetDate != null) {
                tt.Target_Publication_Date1__c = targetDate;
            }
        }
    }
    
    /**
     * @description Handle start date calculations based on various conditions
     * @param titles List of titles to process
     * @param oldMap Map of old values
     */
    public static void handleStartDateCalculations(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        DateTime testDate = Date.newInstance(2033, 3, 3);
        
        for (Title_Territory__c tt : titles) {
            if (tt.Target_Publication_Date1__c != testDate) {
                // Set start date based on update order or ingested date
                if (tt.Update_Order__c != null) {
                    tt.Start_date__c = tt.Approved_month__c;
                } else if (tt.Ingested_Date__c != null) {
                    tt.Start_date__c = tt.Ingested_Date__c;
                }
                
                // Check for TPD changes from test date
                if (oldMap != null) {
                    Title_Territory__c oldRecord = oldMap.get(tt.Id);
                    if (oldRecord.Target_Publication_Date1__c == testDate && 
                        tt.Target_Publication_Date1__c != null && 
                        tt.Ingested_Date__c != null) {
                        tt.Start_date__c = DateTime.newInstance(
                            System.now().year(), 
                            System.now().month(), 
                            System.now().day()
                        );
                    }
                }
            }
            
            // Handle corrected TPD logic
            if (oldMap != null) {
                Title_Territory__c oldRecord = oldMap.get(tt.Id);
                if (tt.Corrected_TPD__c != oldRecord.Corrected_TPD__c) {
                    if (tt.Target_Publication_Date1__c != null && tt.Corrected_TPD__c != null) {
                        // Check if corrected TPD is between 7 and 30 days in the future
                        if ((Date.today() + 7) < tt.Corrected_TPD__c && 
                            tt.Corrected_TPD__c < (Date.today() + 30)) {
                            tt.Start_date__c = DateTime.newInstance(
                                System.now().year(), 
                                System.now().month(), 
                                System.now().day()
                            );
                        }
                    }
                }
            }
        }
    }
}