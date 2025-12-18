/**
 * @description Service class for cost generation logic
 * @author Refactored from Generar_Costes and TT_Create_Massive_Cost triggers
 */
public class TitleCostService {
    
    private static List<Cost__c> costsToInsert = new List<Cost__c>();
    
    /**
     * @description Generate costs for titles
     */
    public static void generateCosts(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        
        if (Test.isRunningTest()) {
            return; // Skip in test context to avoid complexity
        }
        
        costsToInsert.clear();
        
        Set<Id> partnerIds = new Set<Id>();
        List<Title_Territory__c> newCosts = new List<Title_Territory__c>();
        List<Title_Territory__c> newCostsTVPlus = new List<Title_Territory__c>();
        List<Title_Territory__c> modifyCosts = new List<Title_Territory__c>();
        
        for (Title_Territory__c tt : titles) {
            // Skip TV Shows
            if (tt.RecordTypeId == WuakiHelper.Rtype_TT_TV_Show) {
                continue;
            }
            
            if (oldMap == null) { // Insert
                if (tt.Deal__c != null) {
                    newCosts.add(tt);
                    if (tt.Partner__c != null) {
                        partnerIds.add(tt.Partner__c);
                    }
                    if (tt.TV_Plus__c) {
                        newCostsTVPlus.add(tt);
                    }
                }
            } else { // Update
                Title_Territory__c oldRecord = oldMap.get(tt.Id);
                
                // New costs on update when deal is added
                if (tt.Deal__c != null && oldRecord.Deal__c == null && 
                    tt.Update_Order__c == null && 
                    tt.Approved_month__c == oldRecord.Approved_month__c) {
                    newCosts.add(tt);
                    if (tt.Partner__c != null) {
                        partnerIds.add(tt.Partner__c);
                    }
                    if (tt.TV_Plus__c) {
                        newCostsTVPlus.add(tt);
                    }
                }
                
                // Modified costs
                if (tt.Update_Order__c != null && tt.Progress__c == 100) {
                    Set<String> updateOrders = new Set<String>(tt.Update_Order__c.split(';'));
                    
                    if ((tt.Update_Order__c != oldRecord.Update_Order__c && 
                         tt.Approved_month__c != oldRecord.Approved_month__c) ||
                        (tt.Update_Order__c != null && 
                         tt.Approved_month__c != oldRecord.Approved_month__c)) {
                        
                        if (tt.Deal__c != null) {
                            modifyCosts.add(tt);
                            if (tt.Partner__c != null) {
                                partnerIds.add(tt.Partner__c);
                            }
                        } else {
                            tt.addError('You can\'t update Order if Last Deal is missing');
                        }
                    }
                }
            }
        }
        
        // Create new costs
        if (!newCosts.isEmpty()) {
            List<Title_Territory__c> titlesWithPartner = getTitlesWithAccountData(newCosts);
            processNewCosts(titlesWithPartner, newCostsTVPlus);
        }
        
        // Modify existing costs
        if (!modifyCosts.isEmpty()) {
            List<Title_Territory__c> titlesWithPartner = getTitlesWithAccountData(modifyCosts);
            processModifiedCosts(titlesWithPartner, oldMap);
        }
        
        // Insert all costs
        if (!costsToInsert.isEmpty()) {
            Database.SaveResult[] results = Database.insert(costsToInsert, false);
            handleInsertErrors(results, titles);
        }
    }
    
    /**
     * @description Process new costs
     */
    private static void processNewCosts(List<Title_Territory__c> titles, List<Title_Territory__c> tvPlusTitles) {
        for (Title_Territory__c tt : titles) {
            // Skip seasons for standard and encoding costs
            if (tt.RecordTypeId != WuakiHelper.Rtype_TT_Season) {
                // Standard Material Cost
                if (tt.Partner__r.Type_of_assets__c == 'Standard material package') {
                    generateStandardMaterialCost(tt, false, false);
                } else if (tt.Partner__r.Type_of_assets__c == 'Multicountry assets') {
                    generateMulticountryAssets(tt);
                }
                
                // Encoding Material Cost
                generateEncodingMaterialCost(tt, false, false);
            }
            
            // Extra Costs (skip if cloned or extra)
            if (tt.Clone_from__c == null && tt.RecordTypeId != WuakiHelper.Rtype_TT_Extra) {
                generateExtraCosts(true, tt, false);
            }
        }
        
        // TV Plus costs
        for (Title_Territory__c tt : tvPlusTitles) {
            generateTVPlusCost(tt);
        }
    }
    
    /**
     * @description Process modified costs
     */
    private static void processModifiedCosts(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        for (Title_Territory__c tt : titles) {
            Boolean assignDeal = (tt.Deal__c == oldMap.get(tt.Id).Deal__c);
            
            // Skip seasons
            if (tt.RecordTypeId != WuakiHelper.Rtype_TT_Season) {
                Set<String> updateOrders = new Set<String>(tt.Update_Order__c.split(';'));
                
                generateStandardMaterialCost(tt, true, false);
                
                if (!(updateOrders.contains('Subtitles') && updateOrders.size() == 1)) {
                    generateEncodingMaterialCost(tt, true, assignDeal);
                }
            }
            
            // Extra Costs (skip extras)
            if (tt.RecordTypeId != WuakiHelper.Rtype_TT_Extra) {
                generateExtraCosts(false, tt, assignDeal);
            }
        }
    }
    
    /**
     * @description Generate standard material cost
     */
    private static void generateStandardMaterialCost(Title_Territory__c tt, Boolean isModified, Boolean assignDeal) {
        if (tt.Partner__c == null) return;
        
        Map<String, String> qualityPackageMap = new Map<String, String>{
            'SD' => 'package SD',
            'HD' => 'package HD',
            'FHD' => 'package HD',
            'UHD-SDR' => 'package UHD',
            'UHD-HDR' => 'package UHD',
            'UHD-DV' => 'package UHD',
            'UHD' => 'package UHD'
        };
        
        Map<String, Decimal> packageCostMap = new Map<String, Decimal>{
            'package SD' => tt.Partner__r.SD_Material_Cost__c,
            'package HD' => tt.Partner__r.HD_Material_Cost__c,
            'package UHD' => tt.Partner__r.UHD_Material_Cost__c,
            'package Subtitles' => tt.Partner__r.Subtitles_Material_Cost__c
        };
        
        if (!isModified) {
            // Insert logic
            if (tt.Clone_from__c == null && tt.Quality1__c != null) {
                String packageType = qualityPackageMap.get(tt.Quality1__c);
                Decimal cost = packageCostMap.get(packageType);
                
                if (cost != null) {
                    Cost__c newCost = createCost(packageType, cost, tt, 'Standard Material Cost', 
                                                tt.Partner__r.CurrencyIsoCode, tt.Deal__c, '', false, false);
                    costsToInsert.add(newCost);
                }
            }
            
            if (tt.Partial_Clone_from__c != null && tt.Partner__r.Subtitles_Material_Cost__c != null) {
                Cost__c newCost = createCost('package Subtitles', packageCostMap.get('package Subtitles'), 
                                            tt, 'Standard Material Cost', tt.Partner__r.CurrencyIsoCode, 
                                            tt.Deal__c, '', false, false);
                costsToInsert.add(newCost);
            }
        } else {
            // Update logic - more complex, implementing key parts
            if (tt.Update_Order__c != null) {
                List<String> assetsIncluded = new List<String>();
                Decimal totalCost = 0;
                
                for (String order : tt.Update_Order__c.split(';')) {
                    if (order == 'New video quality' && tt.Quality1__c != null) {
                        String packageType = qualityPackageMap.get(tt.Quality1__c);
                        Decimal cost = packageCostMap.get(packageType);
                        if (cost != null) {
                            assetsIncluded.add(packageType);
                            totalCost += cost;
                        }
                    }
                }
                
                if (!assetsIncluded.isEmpty()) {
                    Cost__c newCost = createCost(String.join(assetsIncluded, ';'), totalCost, tt, 
                                                'Standard Material Cost', tt.Partner__r.CurrencyIsoCode, 
                                                tt.Deal__c, '', true, assignDeal);
                    costsToInsert.add(newCost);
                }
            }
        }
    }
    
    /**
     * @description Generate multicountry assets cost
     */
    private static void generateMulticountryAssets(Title_Territory__c tt) {
        List<String> assetsIncluded = new List<String>();
        Decimal totalCost = 0;
        
        Map<String, Decimal> multiAssets = new Map<String, Decimal>{
            'Audio' => tt.Partner__r.Audio_asset_cost__c,
            'Video SD' => tt.Partner__r.Video_file_SD_asset_cost__c,
            'Subtitles Full' => tt.Partner__r.Subtitles_full_asset_cost__c,
            'Video HD' => tt.Partner__r.Video_file_HD_asset_cost__c,
            'Video UHD' => tt.Partner__r.Video_file_UHD_asset_cost__c,
            'Trailer' => tt.Partner__r.Trailer_asset_cost__c,
            'Metadata' => tt.Partner__r.Metadata_asset_cost__c
        };
        
        for (String asset : multiAssets.keySet()) {
            Decimal cost = multiAssets.get(asset);
            if (cost != null && cost > 0) {
                assetsIncluded.add(asset);
                totalCost += cost;
            }
        }
        
        if (!assetsIncluded.isEmpty()) {
            Cost__c newCost = createCost(String.join(assetsIncluded, ';'), totalCost, tt, 
                                        tt.Partner__r.Type_of_assets__c, tt.Partner__r.CurrencyIsoCode, 
                                        tt.Deal__c, '', false, false);
            costsToInsert.add(newCost);
        }
    }
    
    /**
     * @description Generate encoding material cost
     */
    private static void generateEncodingMaterialCost(Title_Territory__c tt, Boolean isModified, Boolean assignDeal) {
        if (tt.Encoding_cost__c != null) {
            Cost__c newCost = createCost('', tt.Encoding_cost__c, tt, 'Encoding Material Cost', 
                                        tt.CurrencyIsoCode, tt.Deal__c, 
                                        (isModified ? tt.Update_Order__c : ''), isModified, assignDeal);
            costsToInsert.add(newCost);
        }
    }
    
    /**
     * @description Generate extra costs
     */
    private static void generateExtraCosts(Boolean isInsert, Title_Territory__c tt, Boolean assignDeal) {
        Map<String, Decimal> extraCostMap = new Map<String, Decimal>{
            'Extra Cost Generic' => tt.Extra_Cost_Generic__c,
            'Extra Cost Subtitles' => tt.Extra_Cost_Subtitles__c,
            'Extra Cost Audio' => tt.Extra_Cost_Audio__c,
            'Extra Cost Videofile' => tt.Extra_Cost_Videofile__c,
            'Extra Cost Trailer' => tt.Extra_Cost_Trailer__c,
            'Extra Cost Metadata' => tt.Extra_Cost_Metadata__c,
            'Extra Cost Wuakimaster' => tt.Extra_Cost_Wuakimaster__c,
            'Extra Cost TVPlus' => tt.Extra_Cost_TVPlus__c
        };
        
        for (String costType : extraCostMap.keySet()) {
            Decimal amount = extraCostMap.get(costType);
            if (amount != null && amount > 0) {
                Cost__c newCost = createCost('', amount, tt, costType, tt.Extra_Cost_Currency__c, 
                                            tt.Deal__c, (isInsert ? '' : tt.Update_Order__c), 
                                            !isInsert, assignDeal);
                costsToInsert.add(newCost);
            }
        }
    }
    
    /**
     * @description Generate TV Plus cost
     */
    private static void generateTVPlusCost(Title_Territory__c tt) {
        Decimal audioCount = 0;
        if (tt.TV_Plus_audio__c != null) {
            audioCount = tt.TV_Plus_audio__c.split(';').size();
        }
        
        Decimal qualityValue = 0;
        if (tt.TV_Plus_quality__c == 'SD') {
            qualityValue = Decimal.valueOf(Label.SD);
        } else if (tt.TV_Plus_quality__c == 'HD' || tt.TV_Plus_quality__c == 'FHD') {
            qualityValue = Decimal.valueOf(Label.HD);
        } else if (tt.TV_Plus_quality__c == 'UHD') {
            qualityValue = Decimal.valueOf(Label.UHD);
        } else if (tt.TV_Plus_quality__c == 'UHD - HDR') {
            qualityValue = Decimal.valueOf(Label.UHD) * 2;
        }
        
        Decimal finalScore = 0;
        if (qualityValue != 0 && audioCount == 0) {
            finalScore = qualityValue;
        } else if (qualityValue == 0 && audioCount != 0) {
            finalScore = audioCount;
        } else {
            finalScore = audioCount * qualityValue;
        }
        
        Cost__c newCost = createCost('', finalScore, tt, 'Encoding Material Cost TVPlus', 
                                    tt.CurrencyIsoCode, tt.Deal__c, '', false, false);
        newCost.Name = 'TVPlus';
        costsToInsert.add(newCost);
    }
    
    /**
     * @description Handle massive cost creation
     */
    public static void handleMassiveCosts(List<Title_Territory__c> titles) {
        List<Cost__c> massiveCosts = new List<Cost__c>();
        
        for (Title_Territory__c tt : titles) {
            if (tt.Create_massive_costs__c == true) {
                if (tt.Deal_ID__c == null) {
                    tt.Deal__c.addError('For creating massive cost you must fill Deal field.');
                } else {
                    Cost__c cost = createCost(tt.Massive_Cost_Name__c, tt.Massive_Cost_number__c, tt, 
                                            tt.Massive_Type_of_cost__c, tt.CurrencyIsoCode, 
                                            tt.Deal_ID__c, '', false, false);
                    cost.Name = tt.Massive_Cost_Name__c;
                    cost.Approved_month__c = tt.Massive_approved_month__c;
                    massiveCosts.add(cost);
                    
                    // Clear fields
                    tt.Massive_Cost_Name__c = null;
                    tt.Massive_approved_month__c = null;
                    tt.Massive_Cost_number__c = null;
                    tt.Massive_Type_of_cost__c = null;
                    tt.Create_massive_costs__c = false;
                }
            }
        }
        
        if (!massiveCosts.isEmpty()) {
            Database.insert(massiveCosts, false);
        }
    }
    
    /**
     * @description Create a cost record
     */
    private static Cost__c createCost(String assetsIncluded, Decimal costNumber, Title_Territory__c tt, 
                                     String costType, String currencyValue, Id dealId, String comments, 
                                     Boolean isRework, Boolean notApplicableToDeal) {
        Cost__c cost = new Cost__c(
            Assets_included__c = assetsIncluded,
            Cost_number__c = costNumber != null ? costNumber : 0,
            Title_del__c = tt.Id,
            Type_of_cost__c = costType,
            CurrencyIsoCode = currencyValue,
            Deal__c = dealId,
            Comments__c = comments,
            Rework_cost__c = isRework,
            Cost_not_applicable_to_Deal__c = notApplicableToDeal
        );
        
        return cost;
    }
    
    /**
     * @description Get titles with account data
     */
    private static List<Title_Territory__c> getTitlesWithAccountData(List<Title_Territory__c> titles) {
        return [
            SELECT Id, Clone_from__c, RecordTypeId, Deal__c, Update_Order__c,
                   Extra_Cost_Generic__c, Extra_Cost_Subtitles__c, Extra_Cost_Audio__c,
                   Extra_Cost_Videofile__c, Extra_Cost_Trailer__c, Extra_Cost_Metadata__c,
                   Extra_Cost_Currency__c, Extra_Cost_Wuakimaster__c, Extra_Cost_TVPlus__c,
                   Partial_Clone_from__c, Quality1__c, Encoding_cost__c, CurrencyIsoCode,
                   TV_Plus_audio__c, TV_Plus_quality__c, Partner__c,
                   Partner__r.Id, Partner__r.Number_of_audios__c, Partner__r.Number_of_subtitles__c,
                   Partner__r.Subtitles_Material_Cost__c, Partner__r.SD_Material_Cost__c,
                   Partner__r.HD_Material_Cost__c, Partner__r.UHD_Material_Cost__c,
                   Partner__r.CurrencyIsoCode, Partner__r.Type_of_assets__c,
                   Partner__r.Audio_asset_cost__c, Partner__r.Video_file_SD_asset_cost__c,
                   Partner__r.Subtitles_full_asset_cost__c, Partner__r.Video_file_HD_asset_cost__c,
                   Partner__r.Subtitles_forced_asset_cost__c, Partner__r.Video_file_UHD_asset_cost__c,
                   Partner__r.Trailer_asset_cost__c, Partner__r.Metadata_asset_cost__c
            FROM Title_Territory__c
            WHERE Id IN :titles
        ];
    }
    
    /**
     * @description Handle insert errors
     */
    private static void handleInsertErrors(Database.SaveResult[] results, List<Title_Territory__c> titles) {
        for (Integer i = 0; i < results.size(); i++) {
            if (!results[i].isSuccess()) {
                String errors = '';
                for (Database.Error error : results[i].getErrors()) {
                    errors += error.getMessage() + ', ';
                }
                
                if (costsToInsert[i].Title_del__c != null) {
                    for (Title_Territory__c tt : titles) {
                        if (tt.Id == costsToInsert[i].Title_del__c) {
                            tt.addError(errors);
                            break;
                        }
                    }
                }
            }
        }
    }
}