/**
 * @description Service class for CI Workflow logic
 * @author Refactored from CI_workflow, Previews_WorkFlow, DSFChangeStage triggers
 * NOTE: This is Part 1 - includes workflow maps and initialization
 */
public class WorkflowService {
    
    // Stage maps - define workflow stages and their finish date fields
    private static final Map<String, String> METADATA_STAGE_MAP = new Map<String, String>{
        'Notification to Studio Met.' => 'NSM_Finish_Date__c',
        'Metadata Extraction' => 'MDE_Finish_Date__c',
        'Metadata edit and input' => 'MDI_Finish_Date__c',
        'Quality control final' => 'QCF_Finish_Date__c'
    };
    
    private static final Map<String, String> FEATURE_STAGE_MAP = new Map<String, String>{
        'Notification to Studio Feat. Files' => 'NFS_Finish_Date__c',
        'Material Harvesting' => 'MH_Finish_date__c',
        'Material Screening' => 'MS_Finish_date__c',
        'Quality control WM' => 'QC_Finish_date__c',
        'Media factory' => 'MF_Finish_Date__c',
        'Quality control final' => 'QCF_Finish_Date__c'
    };
    
    private static final Map<String, String> TRAILER_STAGE_MAP = new Map<String, String>{
        'Trailer Harvesting' => 'TH_Finish_Date__c',
        'T. Material Screening Pre-proc' => 'TMS_Finish_Date__c',
        'TQC WM' => 'TQC_WM_Finish_Date__c',
        'Trailer encoding' => 'TMF_Finish_Date__c',
        'Quality control final' => 'QCF_Finish_Date__c'
    };
    
    private static final Map<String, String> PREVIEW_STAGE_MAP = new Map<String, String>{
        'Preview Notification to Studio' => 'NSP_Finish_date__c',
        'Preview Harvesting' => 'PH_Finish_date__c',
        'Preview Material Edition' => 'PME_Finish_date__c',
        'Preview Media Validation' => 'PMV_Finish_date__c',
        'Preview Material Screening' => 'PMS_Finish_date__c',
        'PQCWM' => 'PQC_WM_Finish_Date__c',
        'Preview Media Factory' => 'PMF_Finish_Date__c',
        'Quality control final' => 'PQCF_Finish_Date__c'
    };
    
    private static final Map<String, String> STEP_SKIPPED_MAP = new Map<String, String>{
        'Quality control WM' => 'QC_Step_Skipped__c',
        'Trailer Harvesting' => 'TH_Step_Skipped__c',
        'TQC WM' => 'TQC_Step_Skipped__c'
    };
    
    /**
     * @description Initialize workflow on insert
     * @param titles List of titles to process
     * @param oldMap Map of old values (null for insert)
     */
    public static void initializeWorkflow(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        
        for (Title_Territory__c tt : titles) {
            
            // Check if this is a newly ingested title
            Boolean isNewlyIngested = (oldMap == null && tt.ID_Orzon__c != null && tt.ID_Orzon__c != -1) ||
                                     (oldMap != null && tt.ID_Orzon__c != null && tt.ID_Orzon__c != -1 && 
                                      (oldMap.get(tt.Id).ID_Orzon__c == -1 || oldMap.get(tt.Id).ID_Orzon__c == null));
            
            if (isNewlyIngested) {
                // Set start date
                tt.Start_date__c = DateTime.now();
                
                // Mark as active clone tracker if cloning
                if (tt.Clone_from__c != null || tt.Partial_Clone_from__c != null) {
                    tt.CT_active__c = true;
                }
                
                // Initialize trailer stage based on record type
                // TV Shows, Seasons, Extras, and Episodes > 1 skip directly to final stage
                if (!(tt.RecordTypeId == WuakiHelper.Rtype_TT_Movie || 
                     (tt.RecordTypeId == WuakiHelper.Rtype_TT_Episode && tt.Episode_Number1__c <= 1))) {
                    tt.Stage_Trailer__c = 'Quality control final';
                }
                
                // Initialize metadata and feature stages if not cloned
                if (tt.Original_Cloned_Title__c == null) {
                    // All titles start with metadata notification
                    tt.Stage_Metadata__c = 'Notification to Studio Met.';
                    
                    // Movies, Episodes, and Extras start with feature notification
                    if (tt.RecordTypeId == WuakiHelper.Rtype_TT_Movie || 
                        tt.RecordTypeId == WuakiHelper.Rtype_TT_Episode || 
                        tt.RecordTypeId == WuakiHelper.Rtype_TT_Extra) {
                        tt.Stage_Feature__c = 'Notification to Studio Feat. Files';
                    } else {
                        // TV Shows and Seasons skip to final stage
                        tt.Stage_Feature__c = 'Quality control final';
                    }
                }
                
                System.debug('Workflow initialized for title: ' + tt.Name);
            }
        }
    }
    
    /**
     * @description Process workflow stage changes
     * @param titles List of titles to process
     * @param oldMap Map of old values
     */
    public static void processWorkflowChanges(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        
        // First check if any dates were removed or checkboxes unchecked (rollback scenario)
        for (Title_Territory__c tt : titles) {
            if (shouldRollbackStages(tt, oldMap)) {
                rollbackStages(tt, oldMap);
            }
        }
        
        // Process forward stage movements
        for (Title_Territory__c tt : titles) {
            processMetadataFlow(tt, oldMap);
            processFeatureFlow(tt, oldMap);
            processTrailerFlow(tt, oldMap);
            processPreviewFlow(tt, oldMap);
            
            // Calculate progress for all workflows
            calculateProgress(tt);
            
            // Validate TV Plus dates
            validateTVPlusDates(tt);
        }
    }
    
    /**
     * @description Check if stages should be rolled back due to date removal
     * @param tt Title record
     * @param oldMap Map of old values
     * @return true if rollback needed
     */
    private static Boolean shouldRollbackStages(Title_Territory__c tt, Map<Id, Title_Territory__c> oldMap) {
        Title_Territory__c oldRecord = oldMap.get(tt.Id);
        
        // Collect all date fields
        List<String> allDateFields = new List<String>();
        allDateFields.addAll(METADATA_STAGE_MAP.values());
        allDateFields.addAll(FEATURE_STAGE_MAP.values());
        allDateFields.addAll(TRAILER_STAGE_MAP.values());
        allDateFields.addAll(PREVIEW_STAGE_MAP.values());
        
        // Check if any finish dates were cleared
        for (String field : allDateFields) {
            if (tt.get(field) == null && oldRecord.get(field) != null) {
                return true;
            }
        }
        
        // Check if any step skipped checkboxes were unchecked
        for (String checkField : STEP_SKIPPED_MAP.values()) {
            if (tt.get(checkField) == false && oldRecord.get(checkField) == true) {
                return true;
            }
        }
        
        // Check TV Plus checkbox
        if (tt.TV_Plus__c == false && oldRecord.TV_Plus__c == true) {
            return true;
        }
        
        return false;
    }
    
    /**
     * @description Roll back stages when dates are cleared
     * @param tt Title record
     * @param oldMap Map of old values
     */
    private static void rollbackStages(Title_Territory__c tt, Map<Id, Title_Territory__c> oldMap) {
        Title_Territory__c oldRecord = oldMap.get(tt.Id);
        
        System.debug('Rolling back stages for title: ' + tt.Name);
        
        // Rollback metadata stages
        for (String stage : new List<String>(METADATA_STAGE_MAP.keySet())) {
            String dateField = METADATA_STAGE_MAP.get(stage);
            if (tt.get(dateField) == null && oldRecord.get(dateField) != null) {
                tt.Stage_Metadata__c = stage;
                System.debug('Metadata stage rolled back to: ' + stage);
                break;
            }
        }
        
        // Rollback feature stages
        for (String stage : new List<String>(FEATURE_STAGE_MAP.keySet())) {
            String dateField = FEATURE_STAGE_MAP.get(stage);
            if (tt.get(dateField) == null && oldRecord.get(dateField) != null) {
                tt.Stage_Feature__c = stage;
                System.debug('Feature stage rolled back to: ' + stage);
                break;
            }
        }
        
        // Rollback trailer stages
        for (String stage : new List<String>(TRAILER_STAGE_MAP.keySet())) {
            String dateField = TRAILER_STAGE_MAP.get(stage);
            if (tt.get(dateField) == null && oldRecord.get(dateField) != null) {
                tt.Stage_Trailer__c = stage;
                System.debug('Trailer stage rolled back to: ' + stage);
                break;
            }
        }
        
        // Rollback preview stages
        for (String stage : new List<String>(PREVIEW_STAGE_MAP.keySet())) {
            String dateField = PREVIEW_STAGE_MAP.get(stage);
            if (tt.get(dateField) == null && oldRecord.get(dateField) != null) {
                tt.Stage_Preview__c = stage;
                System.debug('Preview stage rolled back to: ' + stage);
                break;
            }
            
            // Special case for preview notification
            if (stage == 'Preview Notification to Studio' && 
                tt.TV_Plus__c == false && oldRecord.TV_Plus__c == true) {
                tt.Stage_Preview__c = null;
                System.debug('Preview stage cleared due to TV Plus unchecked');
                break;
            }
        }
    }
    
    /**
     * @description Validate TV Plus dates
     * @param tt Title record
     */
    public static void validateTVPlusDates(Title_Territory__c tt) {
        Set<String> tvPlusFields = new Set<String>{
            'DPF_Finish_Date__c', 'PMF_Finish_Date__c', 'NSP_Finish_date__c', 
            'PH_Finish_date__c', 'PME_Finish_date__c', 'PMV_Finish_date__c',
            'PMS_Finish_date__c', 'PQC_WM_Finish_Date__c', 'PQCF_Finish_Date__c'
        };
        
        for (String field : tvPlusFields) {
            if (tt.get(field) != null && !tt.TV_Plus__c && !tt.clonado__c) {
                tt.addError('You must check TV Plus before setting a TV Plus finish date.');
                tt.TV_Plus__c.addError('You must check TV Plus.');
                break;
            }
        }
    }
    
    /**
     * @description Validate TV Plus dates for list of titles
     * @param titles List of titles to validate
     */
    public static void validateTVPlusDates(List<Title_Territory__c> titles) {
        for (Title_Territory__c tt : titles) {
            validateTVPlusDates(tt);
        }
    }
    
    /**
     * @description Handle DSF stage changes
     * @param titles List of titles to process
     * @param oldMap Map of old values
     */
    public static void handleDSFStageChanges(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        for (Title_Territory__c tt : titles) {
            Title_Territory__c oldRecord = oldMap.get(tt.Id);
            
            // Auto-assign DSF owner if finish date is set and owner is null
            if (tt.DSF_Finish_Date__c != oldRecord.DSF_Finish_Date__c && 
                tt.DSF_active__c == true && 
                tt.DSF_Finish_Date__c != null) {
                
                if (tt.DSF_Owner__c == oldRecord.DSF_Owner__c && tt.DSF_Owner__c == null) {
                    tt.DSF_Owner__c = tt.LastModifiedById;
                }
            }
        }
    }
    /**
 * @description Service class for CI Workflow flow processing methods
 * @author Refactored from CI_workflow trigger
 * NOTE: This is Part 2 - includes flow processing methods
 * Place this code at the END of WorkflowService.cls (after handleDSFStageChanges method)
 */

// ADD THESE METHODS TO THE END OF WorkflowService.cls

    /**
     * @description Process metadata flow
     * @param tt Title record
     * @param oldMap Map of old values
     */
    private static void processMetadataFlow(Title_Territory__c tt, Map<Id, Title_Territory__c> oldMap) {
        List<String> stages = new List<String>(METADATA_STAGE_MAP.keySet());
        String currentStage = tt.Stage_Metadata__c;
        
        if (currentStage == null || currentStage == 'Quality control final' || currentStage == 'Re-work diagnosis') {
            return;
        }
        
        String finishDateField = METADATA_STAGE_MAP.get(currentStage);
        
        // Loop through stages while finish date is filled
        while (finishDateField != null && tt.get(finishDateField) != null && 
               (oldMap == null || oldMap.get(tt.Id).get(finishDateField) != tt.get(finishDateField)) &&
               currentStage != 'Quality control final' && currentStage != 'Re-work diagnosis') {
            
            // Update owners before moving to next stage
            TitleOwnerService.updateMetadataOwners(currentStage, tt, oldMap);
            
            // Move to next stage
            Integer currentIndex = stages.indexOf(currentStage);
            if (currentIndex < stages.size() - 1) {
                currentStage = stages.get(currentIndex + 1);
                tt.Stage_Metadata__c = currentStage;
                finishDateField = METADATA_STAGE_MAP.get(currentStage);
            } else {
                break;
            }
        }
        
        // Check for errors at QC final
        if (tt.Stage_Metadata__c == 'Quality control final' && tt.QCF_Metadata_err__c != null) {
            tt.Stage_Metadata__c = 'Re-work diagnosis';
        }
    }
    
    /**
     * @description Process feature flow
     * @param tt Title record
     * @param oldMap Map of old values
     */
    private static void processFeatureFlow(Title_Territory__c tt, Map<Id, Title_Territory__c> oldMap) {
        List<String> stages = new List<String>(FEATURE_STAGE_MAP.keySet());
        String currentStage = tt.Stage_Feature__c;
        
        if (currentStage == null || currentStage == 'Quality control final' || currentStage == 'Re-work diagnosis') {
            return;
        }
        
        tt.DSF_active__c = (tt.QC_WM_error__c == null);
        String finishDateField = FEATURE_STAGE_MAP.get(currentStage);
        
        // Loop through stages
        while ((finishDateField != null && tt.get(finishDateField) != null && 
               (oldMap == null || oldMap.get(tt.Id).get(finishDateField) != tt.get(finishDateField))) ||
               (STEP_SKIPPED_MAP.containsKey(currentStage) && tt.get(STEP_SKIPPED_MAP.get(currentStage)) == true)) {
            
            if (currentStage == 'Quality control final' || currentStage == 'Re-work diagnosis') {
                break;
            }
            
            // Update owners
            TitleOwnerService.updateFeatureOwners(currentStage, tt, oldMap);
            
            // Handle trailer initialization based on feature stage
            handleTrailerInitialization(tt, currentStage);
            
            // Check for QC errors
            if (currentStage == 'Quality control WM' && !tt.DSF_active__c) {
                tt.Stage_Feature__c = 'Re-work diagnosis';
                break;
            }
            
            // Move to next stage
            Integer currentIndex = stages.indexOf(currentStage);
            if (currentIndex < stages.size() - 1) {
                currentStage = stages.get(currentIndex + 1);
                tt.Stage_Feature__c = currentStage;
                finishDateField = FEATURE_STAGE_MAP.get(currentStage);
            } else {
                break;
            }
        }
        
        // Final error checks
        if (tt.Stage_Feature__c == 'Quality control WM' && !tt.DSF_active__c) {
            tt.Stage_Feature__c = 'Re-work diagnosis';
        }
        
        if (tt.Stage_Feature__c == 'Quality control final' && tt.QCF_Stream_err__c != null) {
            tt.Stage_Feature__c = 'Re-work diagnosis';
        }
    }
    
    /**
     * @description Handle trailer initialization based on feature stage
     * @param tt Title record
     * @param currentStage Current feature stage
     */
    private static void handleTrailerInitialization(Title_Territory__c tt, String currentStage) {
        Map<String, String> thSourceMap = new Map<String, String>{
            'Studio delivery' => null,
            'DVD / Blu-ray' => null,
            'Intranet' => 'TH_Step_Skipped__c',
            'Url' => 'TH_Step_Skipped__c',
            'Content cut' => 'TH_Step_Skipped__c'
        };
        
        // Initialize trailer at notification stage
        if (currentStage == 'Notification to Studio Feat. Files' && tt.Stage_Trailer__c == null) {
            String sourceToCheck = tt.TH_Source_2__c != null ? tt.TH_Source_2__c : tt.TH_Source__c;
            
            if (sourceToCheck != null) {
                tt.Stage_Trailer__c = 'Trailer Harvesting';
                String skipField = thSourceMap.get(sourceToCheck);
                if (skipField != null) {
                    tt.put(skipField, true);
                }
            }
        }
        
        // Initialize trailer at QC WM stage for content cut
        if (currentStage == 'Quality control WM' && tt.DSF_active__c && tt.Stage_Trailer__c == null) {
            String sourceToCheck = tt.TH_Source_2__c != null ? tt.TH_Source_2__c : tt.TH_Source__c;
            
            if (sourceToCheck == 'Content cut') {
                tt.Stage_Trailer__c = 'Trailer Harvesting';
                String skipField = thSourceMap.get(sourceToCheck);
                if (skipField != null) {
                    tt.put(skipField, true);
                }
            }
        }
    }
    
    /**
     * @description Process trailer flow
     * @param tt Title record
     * @param oldMap Map of old values
     */
    private static void processTrailerFlow(Title_Territory__c tt, Map<Id, Title_Territory__c> oldMap) {
        // Auto-skip trailer harvesting for URL/Intranet sources
        if (tt.Stage_Trailer__c == 'Trailer Harvesting' && 
            (tt.TH_Source_2__c == 'Url' || tt.TH_Source_2__c == 'Intranet') && 
            tt.TH_Step_Skipped__c == false) {
            tt.Stage_Trailer__c = 'T. Material Screening Pre-proc';
            tt.TH_Step_Skipped__c = true;
        }
        
        List<String> stages = new List<String>(TRAILER_STAGE_MAP.keySet());
        String currentStage = tt.Stage_Trailer__c;
        
        if (currentStage == null || currentStage == 'Quality control final' || currentStage == 'Re-work diagnosis') {
            return;
        }
        
        String finishDateField = TRAILER_STAGE_MAP.get(currentStage);
        
        // Loop through stages
        while ((finishDateField != null && tt.get(finishDateField) != null && 
               (oldMap == null || oldMap.get(tt.Id).get(finishDateField) != tt.get(finishDateField))) ||
               (STEP_SKIPPED_MAP.containsKey(currentStage) && tt.get(STEP_SKIPPED_MAP.get(currentStage)) == true)) {
            
            if (currentStage == 'Quality control final' || currentStage == 'Re-work diagnosis') {
                break;
            }
            
            // Update owners
            TitleOwnerService.updateTrailerOwners(currentStage, tt, oldMap);
            
            // Check for TQC errors
            if (tt.TQC_Trailer_WM_err__c != null && currentStage == 'TQC WM') {
                tt.Stage_Trailer__c = 'Re-work diagnosis';
                break;
            }
            
            // Move to next stage
            Integer currentIndex = stages.indexOf(currentStage);
            if (currentIndex < stages.size() - 1) {
                currentStage = stages.get(currentIndex + 1);
                tt.Stage_Trailer__c = currentStage;
                finishDateField = TRAILER_STAGE_MAP.get(currentStage);
            } else {
                break;
            }
        }
        
        // Final error checks
        if (tt.TQC_Trailer_WM_err__c != null && tt.Stage_Trailer__c == 'TQC WM') {
            tt.Stage_Trailer__c = 'Re-work diagnosis';
        }
        
        if (tt.Stage_Trailer__c == 'Quality control final' && tt.QCF_Trailer_err__c != null) {
            tt.Stage_Trailer__c = 'Re-work diagnosis';
        }
    }
    
    /**
     * @description Process preview flow
     * @param tt Title record
     * @param oldMap Map of old values
     */
    private static void processPreviewFlow(Title_Territory__c tt, Map<Id, Title_Territory__c> oldMap) {
        // Initialize preview stage if TV Plus is checked
        if (tt.TV_Plus__c && tt.Stage_Preview__c == null) {
            tt.Stage_Preview__c = 'Preview Notification to Studio';
        }
        
        List<String> stages = new List<String>(PREVIEW_STAGE_MAP.keySet());
        String currentStage = tt.Stage_Preview__c;
        
        if (currentStage == null || currentStage == 'Quality control final' || currentStage == 'Re-work diagnosis') {
            return;
        }
        
        String finishDateField = PREVIEW_STAGE_MAP.get(currentStage);
        
        // Loop through stages
        while (finishDateField != null && tt.get(finishDateField) != null && 
               (oldMap == null || oldMap.get(tt.Id).get(finishDateField) != tt.get(finishDateField))) {
            
            if (currentStage == 'Quality control final' || currentStage == 'Re-work diagnosis') {
                break;
            }
            
            // Handle transition only workflow
            if (currentStage == 'Preview Notification to Studio' && tt.Transition_only__c) {
                if (tt.PMF_Finish_Date__c != null) {
                    tt.Stage_Preview__c = 'Quality control final';
                } else {
                    tt.Stage_Preview__c = 'Preview Media Factory';
                }
                break;
            }
            
            // Check for errors
            if ((currentStage == 'Preview Media Validation' || currentStage == 'PQCWM') && 
                tt.PQC_Preview_WM_err__c != null) {
                tt.Stage_Preview__c = 'Re-work diagnosis';
                break;
            }
            
            if (currentStage == 'Preview Media Factory' && tt.QCF_Preview_err__c != null) {
                tt.Stage_Preview__c = 'Re-work diagnosis';
                break;
            }
            
            // Move to next stage
            Integer currentIndex = stages.indexOf(currentStage);
            if (currentIndex < stages.size() - 1) {
                currentStage = stages.get(currentIndex + 1);
                tt.Stage_Preview__c = currentStage;
                finishDateField = PREVIEW_STAGE_MAP.get(currentStage);
            } else {
                break;
            }
        }
        
        // Final error checks
        if ((tt.Stage_Preview__c == 'Preview Media Validation' || tt.Stage_Preview__c == 'PQCWM') && 
            tt.PQC_Preview_WM_err__c != null) {
            tt.Stage_Preview__c = 'Re-work diagnosis';
        }
        
        if (tt.Stage_Preview__c == 'Quality control final' && tt.QCF_Preview_err__c != null) {
            tt.Stage_Preview__c = 'Re-work diagnosis';
        }
    }
    
    /**
     * @description Calculate progress values for all workflow tracks
     * @param tt Title record
     */
    private static void calculateProgress(Title_Territory__c tt) {
        // Progress maps
        Map<String, Decimal> featureMap = new Map<String, Decimal>{
            'Material Screening' => 2.6,
            'Quality control WM' => 2.2,
            'Media factory' => 1.8,
            'Quality control final' => 1,
            'Material Harvesting' => 3
        };
        
        Map<String, Decimal> featureTvMap = new Map<String, Decimal>{
            'Material Screening' => 2.5,
            'Quality control WM' => 1.66,
            'Media factory' => 1.25,
            'Quality control final' => 1,
            'Material Harvesting' => 3
        };
        
        Map<String, Decimal> trailerMap = new Map<String, Decimal>{
            'T. Material Screening Pre-proc' => 3,
            'TQC WM' => 2,
            'Trailer encoding' => 1.33,
            'Quality control final' => 1
        };
        
        Map<String, Decimal> metadataMap = new Map<String, Decimal>{
            'Metadata Extraction' => 3.33,
            'Metadata edit and input' => 1.53,
            'Quality control final' => 1
        };
        
        // Calculate feature progress (different for movies vs TV shows)
        if (tt.RecordTypeId == WuakiHelper.Rtype_TT_Movie || 
            tt.RecordTypeId == WuakiHelper.Rtype_TT_Extra || 
            tt.RecordTypeId == WuakiHelper.Rtype_TT_Episode) {
            
            tt.Progress_Feature1__c = featureMap.containsKey(tt.Stage_Feature__c) ? 
                                     featureMap.get(tt.Stage_Feature__c) : 0;
            
            // Adjust for media factory with QC complete
            if (tt.Stage_Feature__c == 'Media Factory' && tt.QC_Finish_date__c != null) {
                tt.Progress_Feature1__c -= 0.4;
            }
        } else {
            tt.Progress_Feature1__c = featureTvMap.containsKey(tt.Stage_Feature__c) ? 
                                     featureTvMap.get(tt.Stage_Feature__c) : 0;
        }
        
        // Calculate trailer progress
        tt.Progress_Trailer1__c = trailerMap.containsKey(tt.Stage_Trailer__c) ? 
                                 trailerMap.get(tt.Stage_Trailer__c) : 0;
        
        // Calculate metadata progress
        tt.Progress_Metadata1__c = metadataMap.containsKey(tt.Stage_Metadata__c) ? 
                                  metadataMap.get(tt.Stage_Metadata__c) : 0;
    }

// END OF METHODS TO ADD TO WorkflowService.cls
}