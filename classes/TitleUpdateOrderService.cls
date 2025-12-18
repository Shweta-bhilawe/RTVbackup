/**
 * @description Service for update order handling
 * @author Refactored from Title_Territory_BeforeUpdateInsert
 */
public class TitleUpdateOrderService {
    
    private static final Map<String, List<String>> FIELDS_TO_DELETE = new Map<String, List<String>>{
        'Other_States' => new List<String>{
            'QCF_Finish_Date__c', 'DSF_Finish_Date__c', 'MH_Localization__c', 
            'MH_Owner__c', 'MS_Owner__c', 'QC_WM_Owner__c', 'DSF_Owner__c', 
            'MF_Owner__c', 'NSF_Owner__c', 'Update_order_published__c', 
            'Update_order_new_stage__c', 'NFS_Finish_Date__c', 'MH_Finish_date__c', 
            'MS_Finish_date__c', 'MF_Finish_Date__c', 'QC_Finish_date__c', 
            'NSM_Finish_Date__c', 'MDE_Finish_Date__c', 'MDI_Finish_Date__c', 
            'Scores_finish_date__c'
        },
        'TVPlus' => new List<String>{
            'NSP_Finish_date__c', 'PH_Finish_date__c', 'PME_Finish_date__c', 
            'PMV_Finish_date__c', 'PMS_Finish_date__c', 'PQC_WM_Finish_Date__c', 
            'DPF_Finish_Date__c', 'PMF_Finish_Date__c', 'PQCF_Finish_Date__c'
        },
        'Metadata' => new List<String>{
            'NSM_Finish_Date__c', 'MDE_Finish_Date__c', 'MDI_Finish_Date__c',
            'NSM_Owner__c', 'MDE_Owner__c', 'MDI_Owner__c'
        },
        'Trailer' => new List<String>{
            'TH_Finish_Date__c', 'TMS_Finish_Date__c', 'TQC_WM_Finish_Date__c', 
            'TMF_Finish_Date__c', 'TH_Owner__c', 'TMS_Owner__c', 
            'TQC_WM_Owner__c', 'TMF_Owner__c'
        }
    };
    
    public static void handleUpdateOrders(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        if (oldMap == null) return;
        
        for (Title_Territory__c tt : titles) {
            Title_Territory__c oldRecord = oldMap.get(tt.Id);
            
            // Handle update order field clearing and stage resets
            if (tt.Progress__c == 100 && 
                tt.Approved_month__c != oldRecord.Approved_month__c && 
                tt.Update_Order__c != null) {
                
                Set<String> updateOrders = new Set<String>(tt.Update_Order__c.split(';'));
                
                for (String order : updateOrders) {
                    List<String> fieldsToClear;
                    
                    if (order == 'TVPlus') {
                        fieldsToClear = FIELDS_TO_DELETE.get(order);
                        tt.TV_Plus__c = true;
                    } else if (order == 'Metadata') {
                        fieldsToClear = FIELDS_TO_DELETE.get(order);
                        tt.Stage_Metadata__c = 'Notification to Studio Met.';
                    } else if (order == 'Trailer') {
                        fieldsToClear = FIELDS_TO_DELETE.get(order);
                        tt.Stage_Trailer__c = 'Trailer Harvesting';
                    } else {
                        fieldsToClear = FIELDS_TO_DELETE.get('Other_States');
                        tt.Stage_Feature__c = 'Notification to Studio Feat. Files';
                    }
                    
                    if (fieldsToClear != null) {
                        for (String field : fieldsToClear) {
                            tt.put(field, null);
                        }
                    }
                }
            }
            
            // Handle update order new stage
            if (tt.Update_order_new_stage__c != null && 
                tt.Approved_month__c != oldRecord.Approved_month__c && 
                tt.Approved_month__c != null && 
                oldRecord.Approved_month__c == null) {
                tt.Stage_Feature__c = tt.Update_order_new_stage__c;
            }
        }
    }
}