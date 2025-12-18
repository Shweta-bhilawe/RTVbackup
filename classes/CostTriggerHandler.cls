public class CostTriggerHandler {
    
    // BEFORE TRIGGER LOGIC
    public static void handleBefore(List<Cost__c> newCosts) {
        System.debug('Cost_BeforeUpdate');
        
        // BUG FIX #1: Changed from Map<Cost__c, ID> to Map<Id, Id>
        // Using sObject as key is unreliable - uses object identity, not equality
        Map<Id, Id> mapCostTitleID = new Map<Id, Id>();
        Map<ID, Title_Territory__C> mapTitles = new Map<ID, Title_Territory__c>();
        
        for (Cost__c cost : newCosts) {
            if(cost.Assets_included__c != null){
                mapCostTitleID.put(cost.Id, cost.Title_del__c);
            }
        }
        
        if(!mapCostTitleID.isEmpty()) {
            mapTitles.putAll([SELECT ID, Partner__c, 
                            Partner__r.SD_Material_Cost__c,     
                            Partner__r.HD_Material_Cost__c, 
                            Partner__r.UHD_Material_Cost__c, 
                            Partner__r.Subtitles_Material_Cost__c,
                            Partner__r.Audio_asset_cost__c, 
                            Partner__r.Subtitles_full_asset_cost__c, 
                            Partner__r.Subtitles_forced_asset_cost__c,
                            Partner__r.Video_file_SD_asset_cost__c,     
                            Partner__r.Video_file_HD_asset_cost__c,     
                            Partner__r.Video_file_UHD_asset_cost__c, 
                            Partner__r.Trailer_asset_cost__c,     
                            Partner__r.Metadata_asset_cost__c
                            FROM Title_Territory__c
                            WHERE ID IN :mapCostTitleID.values()]);
        }
        
        // BUG FIX #1: Loop through newCosts and use Id to lookup
        for (Cost__c cost : newCosts){
            if(!mapCostTitleID.containsKey(cost.Id)) {
                continue; // Skip if this cost wasn't added to map
            }
            
            List<String> errores = new List<String>();
            cost.Cost_number__c = 0;
            System.debug('Assets_included__c ' + cost.Assets_included__c);
            
            if(cost.Assets_included__c != null){
                List<String> assets = cost.Assets_included__c.split(';');
                Title_Territory__c title = mapTitles.get(mapCostTitleID.get(cost.Id));
                
                if(title != null) {
                    Map<String, Decimal> mapAssets = new Map<String, Decimal>();
                    mapAssets.put('package SD', title.Partner__r.SD_Material_Cost__c != null ? title.Partner__r.SD_Material_Cost__c : -1);
                    mapAssets.put('package HD', title.Partner__r.HD_Material_Cost__c != null ? title.Partner__r.HD_Material_Cost__c : -1);
                    mapAssets.put('package UHD', title.Partner__r.UHD_Material_Cost__c != null ? title.Partner__r.UHD_Material_Cost__c : -1);
                    mapAssets.put('package Subtitles', title.Partner__r.Subtitles_Material_Cost__c != null ? title.Partner__r.Subtitles_Material_Cost__c : -1);
                    mapAssets.put('Audio x1', title.Partner__r.Audio_asset_cost__c != null ? title.Partner__r.Audio_asset_cost__c : -1);
                    mapAssets.put('Audio x2', title.Partner__r.Audio_asset_cost__c != null ? title.Partner__r.Audio_asset_cost__c * 2 : -1);
                    mapAssets.put('Audio x3', title.Partner__r.Audio_asset_cost__c != null ? title.Partner__r.Audio_asset_cost__c * 3 : -1);
                    mapAssets.put('Subtitles Full x1', title.Partner__r.Subtitles_full_asset_cost__c != null ? title.Partner__r.Subtitles_full_asset_cost__c : -1);
                    mapAssets.put('Subtitles Forced', title.Partner__r.Subtitles_forced_asset_cost__c != null ? title.Partner__r.Subtitles_forced_asset_cost__c : -1);
                    mapAssets.put('Subtitles Full x2', title.Partner__r.Subtitles_full_asset_cost__c != null ? title.Partner__r.Subtitles_full_asset_cost__c * 2 : -1);
                    mapAssets.put('Video SD', title.Partner__r.Video_file_SD_asset_cost__c != null ? title.Partner__r.Video_file_SD_asset_cost__c : -1);
                    mapAssets.put('Video HD', title.Partner__r.Video_file_HD_asset_cost__c != null ? title.Partner__r.Video_file_HD_asset_cost__c : -1);
                    mapAssets.put('Video UHD', title.Partner__r.Video_file_UHD_asset_cost__c != null ? title.Partner__r.Video_file_UHD_asset_cost__c : -1);
                    mapAssets.put('Trailer', title.Partner__r.Trailer_asset_cost__c != null ? title.Partner__r.Trailer_asset_cost__c : -1);
                    mapAssets.put('Metadata', title.Partner__r.Metadata_asset_cost__c != null ? title.Partner__r.Metadata_asset_cost__c : -1);
                    
                    for (String asset : assets){
                        if(mapAssets.containsKey(asset) && mapAssets.get(asset) != -1){
                            cost.Cost_number__c += mapAssets.get(asset);
                        } else {
                            errores.add(asset);
                        }
                    }
                    
                    if(errores.size() > 0){
                        cost.addError('This partner has no costs to assign the assets: ' + String.join(errores, ', ') + '.');
                    }
                }
            }
        }
    }
    
    // AFTER TRIGGER LOGIC
    // BUG FIX #4: Added isInsert and isUpdate parameters
    // Cannot access Trigger context variables directly in handler class
    public static void handleAfter(List<Cost__c> newCosts, Map<Id, Cost__c> oldMap, Boolean isInsert, Boolean isUpdate) {
        List<Cost__c> notifyInvoice = new List<Cost__c>();
        
        for (Cost__c cost : newCosts) {
            if(isInsert && cost.Invoice_code__c != null){
                notifyInvoice.add(cost);
            }
            if(isUpdate && cost.Invoice_code__c != oldMap.get(cost.Id).Invoice_code__c){
                notifyInvoice.add(cost);
            }
        }
        
        if(!notifyInvoice.isEmpty()){
            sendNotifyToUpdateInvoices(notifyInvoice, oldMap);
        }
    }
    
    // HELPER METHOD
    private static void sendNotifyToUpdateInvoices(List<Cost__c> costes, Map<Id, Cost__c> oldMap){
        Map<ID, List<Cost__c>> invoiceCost = new Map<ID, List<Cost__c>>();    
        Set<Invoice__c> invoicesToUp = new Set<Invoice__c>();
        
        for (Cost__c c : costes){    
            if(c.Invoice_code__c != null){
                invoicesToUp.add(new Invoice__c(ID = c.Invoice_code__c, Update__c = TRUE));
                if (!invoiceCost.containsKey(c.Invoice_code__c)){
                    invoiceCost.put(c.Invoice_code__c, new List<Cost__c>());
                }
                invoiceCost.get(c.Invoice_code__c).add(c);
            }
            if(oldMap != null && oldMap.get(c.ID).Invoice_code__c != null){
                invoicesToUp.add(new Invoice__c(ID = oldMap.get(c.ID).Invoice_code__c, Update__c = TRUE));
                if (!invoiceCost.containsKey(oldMap.get(c.ID).Invoice_code__c)){
                    invoiceCost.put(oldMap.get(c.ID).Invoice_code__c, new List<Cost__c>());
                }
                invoiceCost.get(oldMap.get(c.ID).Invoice_code__c).add(c);
            }
        }    
            
        if(!invoicesToUp.isEmpty()) {
            Database.SaveResult[] rs = Database.update(new List<Invoice__c>(invoicesToUp), false);
            
            for (Database.SaveResult r : rs){
                if (!r.isSuccess()){
                    // BUG FIX #5: Extract error messages properly
                    // r.getErrors() returns Database.Error objects, not strings
                    List<String> errorMessages = new List<String>();
                    for(Database.Error err : r.getErrors()){
                        errorMessages.add(err.getMessage());
                    }
                    
                    for (Cost__c ec : invoiceCost.get(r.getId())){
                        ec.addError('Error in Invoice id: ' + r.getId() + ' ' + String.join(errorMessages, '; '));
                    }
                }
            }
        }
    }
}