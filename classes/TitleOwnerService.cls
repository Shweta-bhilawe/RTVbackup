/**
 * @description Service for owner field updates
 * @author Refactored from Update_Owner and CI_workflow triggers
 */
public class TitleOwnerService {
    
    /**
     * @description Update all owners based on field changes
     * @param titles List of titles to process
     * @param oldMap Map of old values
     */
    public static void updateOwners(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        for (Title_Territory__c tt : titles) {
            Title_Territory__c oldRecord = oldMap.get(tt.Id);
            
            // Feature owners cascade
            if (tt.MS_Owner__c != oldRecord.MS_Owner__c && tt.MS_Owner__c != null &&
                tt.MS_Finish_date__c == oldRecord.MS_Finish_date__c) {
                tt.DSF_Owner__c = tt.MS_Owner__c;
                tt.MF_Owner__c = tt.MS_Owner__c;
            } else if (tt.MH_Owner__c != oldRecord.MH_Owner__c && tt.MH_Owner__c != null &&
                      tt.MH_Finish_date__c == oldRecord.MH_Finish_date__c) {
                tt.DSF_Owner__c = tt.MH_Owner__c;
                tt.MF_Owner__c = tt.MH_Owner__c;
                tt.MS_Owner__c = tt.MH_Owner__c;
            }
            
            // Trailer owners cascade
            if (tt.TH_Owner__c != oldRecord.TH_Owner__c && tt.TH_Owner__c != null &&
                tt.TH_Finish_Date__c == oldRecord.TH_Finish_Date__c &&
                tt.TH_Step_Skipped__c == true) {
                tt.TMS_Owner__c = tt.TH_Owner__c;
                tt.TMF_Owner__c = tt.TH_Owner__c;
            }
            
            if (tt.TMS_Owner__c != oldRecord.TMS_Owner__c && tt.TMS_Owner__c != null &&
                tt.TMS_Finish_Date__c == oldRecord.TMS_Finish_Date__c) {
                tt.TMF_Owner__c = tt.TMS_Owner__c;
            }
            
            // Metadata owners cascade
            if (tt.MDE_Owner__c != oldRecord.MDE_Owner__c && tt.MDE_Owner__c != null &&
                tt.MDE_Finish_Date__c == oldRecord.MDE_Finish_Date__c) {
                tt.MDI_Owner__c = tt.MDE_Owner__c;
            }
            
            if (tt.NSM_Owner__c != oldRecord.NSM_Owner__c && tt.NSM_Owner__c != null &&
                tt.NSM_Finish_Date__c == oldRecord.NSM_Finish_Date__c) {
                tt.MDI_Owner__c = tt.NSM_Owner__c;
                tt.MDE_Owner__c = tt.NSM_Owner__c;
            }
        }
    }
    
    /**
     * @description Update metadata owners when stage completes
     * @param stage Current stage name
     * @param tt Title record
     * @param oldMap Map of old values
     */
    public static void updateMetadataOwners(String stage, Title_Territory__c tt, Map<Id, Title_Territory__c> oldMap) {
        Boolean isInsert = (oldMap == null);
        
        if (stage == 'Notification to Studio Met.') {
            if (tt.NSM_Owner__c == null) {
                tt.NSM_Owner__c = UserInfo.getUserId();
            }
            
            if (tt.MDI_Owner__c == null || isInsert || 
                (oldMap != null && tt.MDI_Owner__c == oldMap.get(tt.Id).MDI_Owner__c)) {
                tt.MDI_Owner__c = tt.NSM_Owner__c;
            }
            
            if (tt.MDE_Owner__c == null || isInsert || 
                (oldMap != null && tt.MDE_Owner__c == oldMap.get(tt.Id).MDE_Owner__c)) {
                tt.MDE_Owner__c = tt.NSM_Owner__c;
            }
        }
        
        if (stage == 'Metadata Extraction') {
            if (tt.MDE_Owner__c == null) {
                tt.MDE_Owner__c = UserInfo.getUserId();
            }
            
            if (tt.MDI_Owner__c == null || isInsert || 
                (oldMap != null && tt.MDI_Owner__c == oldMap.get(tt.Id).MDI_Owner__c)) {
                if (isInsert || (oldMap != null && tt.MDE_Owner__c == oldMap.get(tt.Id).MDE_Owner__c)) {
                    tt.MDI_Owner__c = tt.MDE_Owner__c;
                } else {
                    tt.MDI_Owner__c = UserInfo.getUserId();
                }
            }
        }
        
        if (stage == 'Metadata edit and input') {
            if (tt.MDI_Owner__c == null) {
                tt.MDI_Owner__c = UserInfo.getUserId();
            }
        }
    }
    
    /**
     * @description Update feature owners when stage completes
     * @param stage Current stage name
     * @param tt Title record
     * @param oldMap Map of old values
     */
    public static void updateFeatureOwners(String stage, Title_Territory__c tt, Map<Id, Title_Territory__c> oldMap) {
        Boolean isInsert = (oldMap == null);
        
        if (stage == 'Notification to Studio Feat. Files') {
            if (tt.NSF_Owner__c == null) {
                tt.NSF_Owner__c = UserInfo.getUserId();
            }
        }
        
        if (stage == 'Material Harvesting') {
            if (tt.MH_Owner__c == null) {
                tt.MH_Owner__c = UserInfo.getUserId();
            }
            
            if (isInsert || tt.MS_Owner__c == null || 
                (oldMap != null && tt.MS_Owner__c == oldMap.get(tt.Id).MS_Owner__c)) {
                tt.MS_Owner__c = tt.MH_Owner__c;
            }
            
            if (isInsert || tt.MF_Owner__c == null || 
                (oldMap != null && tt.MF_Owner__c == oldMap.get(tt.Id).MF_Owner__c)) {
                tt.MF_Owner__c = tt.MH_Owner__c;
            }
            
            if (isInsert || tt.DSF_Owner__c == null || 
                (oldMap != null && tt.DSF_Owner__c == oldMap.get(tt.Id).DSF_Owner__c)) {
                tt.DSF_Owner__c = tt.MH_Owner__c;
            }
        }
        
        if (stage == 'Material Screening') {
            if (tt.MS_Owner__c == null) {
                tt.MS_Owner__c = UserInfo.getUserId();
            }
            
            if (isInsert || tt.MF_Owner__c == null || 
                (oldMap != null && tt.MF_Owner__c == oldMap.get(tt.Id).MF_Owner__c)) {
                tt.MF_Owner__c = tt.MS_Owner__c;
            }
            
            if (isInsert || tt.DSF_Owner__c == null || 
                (oldMap != null && tt.DSF_Owner__c == oldMap.get(tt.Id).DSF_Owner__c)) {
                tt.DSF_Owner__c = tt.MS_Owner__c;
            }
        }
        
        if (stage == 'Quality control WM') {
            if (tt.QC_WM_Owner__c == null) {
                tt.QC_WM_Owner__c = UserInfo.getUserId();
            }
            
            if (tt.QC_WM_error__c != null) {
                tt.DSF_Owner__c = tt.MH_Owner__c;
            }
            
            if (tt.QC_WM_error__c != null && tt.QCF_Metadata_err__c != null) {
                tt.RWD_Owner__c = tt.MDI_Owner__c;
            }
        }
        
        if (stage == 'Media factory') {
            if (tt.MF_Owner__c == null) {
                tt.MF_Owner__c = UserInfo.getUserId();
            }
        }
    }
    
    /**
     * @description Update trailer owners when stage completes
     * @param stage Current stage name
     * @param tt Title record
     * @param oldMap Map of old values
     */
    public static void updateTrailerOwners(String stage, Title_Territory__c tt, Map<Id, Title_Territory__c> oldMap) {
        Boolean isInsert = (oldMap == null);
        
        if (stage == 'Trailer Harvesting') {
            if (tt.TH_Owner__c == null && tt.TH_Step_Skipped__c != true) {
                tt.TH_Owner__c = UserInfo.getUserId();
            }
            
            if (isInsert || tt.TMF_Owner__c == null || 
                (oldMap != null && tt.TMF_Owner__c == oldMap.get(tt.Id).TMF_Owner__c)) {
                tt.TMF_Owner__c = tt.TH_Owner__c;
            }
            
            if (isInsert || tt.TMS_Owner__c == null || 
                (oldMap != null && tt.TMS_Owner__c == oldMap.get(tt.Id).TMS_Owner__c)) {
                tt.TMS_Owner__c = tt.TH_Owner__c;
            }
        }
        
        if (stage == 'T. Material Screening Pre-proc') {
            if (tt.TMF_Owner__c == null) {
                tt.TMF_Owner__c = UserInfo.getUserId();
            }
            
            if (isInsert || tt.TMS_Owner__c == null || 
                (oldMap != null && tt.TMS_Owner__c == oldMap.get(tt.Id).TMS_Owner__c)) {
                tt.TMS_Owner__c = tt.TMF_Owner__c;
            }
        }
        
        if (stage == 'TQC WM') {
            if (tt.TQC_WM_Owner__c == null) {
                tt.TQC_WM_Owner__c = UserInfo.getUserId();
            }
        }
        
        if (stage == 'Trailer encoding') {
            if (tt.TMF_Owner__c == null) {
                tt.TMF_Owner__c = UserInfo.getUserId();
            }
        }
    }
}