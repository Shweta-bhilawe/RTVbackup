public class AccountTriggerHandler {
    
    // Recursion control
    private static Boolean isExecuting = false;
    private static Set<Id> processedAccountIds = new Set<Id>();
    
    private static final Map<String, String> RIGHTS_TO_FIELDS = new Map<String, String> {
        'SVOD' => 'Last_deal_SVOD__c',
        'VOD' => 'Last_deal_VOD__c',
        'FVOD' => 'Last_deal_FVOD__c',
        'EST' => 'Last_deal_EST__c'
    };
    
    // ==================== PUBLIC METHODS (Called from Trigger) ====================
    
    public void handleBeforeInsert(List<Account> newAccounts) {
        copyCostsFromGlobalPartner(newAccounts, null);
    }
    
    public void handleBeforeUpdate(List<Account> newAccounts, Map<Id, Account> oldMap) {
        updateDealsOnAccount(newAccounts, oldMap);
    }
    
    public void handleAfterInsert(List<Account> newAccounts) {
        Map<Id, Account> newMap = new Map<Id, Account>(newAccounts);
        
        // From original AccountHandler - Create child accounts from Global Partner territories
        createChildAccountsFromGlobalPartner(newAccounts, newMap);
        
        // Sync partners with Orzon
        syncPartnersWithOrzon(newAccounts, null, true);
    }
    
    public void handleAfterUpdate(List<Account> newAccounts, Map<Id, Account> oldMap) {
        Map<Id, Account> newMap = new Map<Id, Account>(newAccounts);
        
        // From original AccountHandler - Handle subtitles, audios, and territories changes
        handleSubtitlesAudiosAndTerritories(newAccounts, newMap, oldMap);
        
        // Update costs from Global Partner to dependent partners
        updateCostsFromGlobalPartner(newAccounts, oldMap);
        
        // Process FBIP changes and deal changes
        processAccountUpdates(newAccounts, oldMap);
        
        // Update deals on dependent partners when Global Partner deals change
        updateDependentPartnerDeals(newAccounts, oldMap);
        
        // Sync partners with Orzon
        syncPartnersWithOrzon(newAccounts, oldMap, false);
    }
    
    // ==================== PRIVATE HELPER METHODS ====================
    
    // From original AccountHandler.handleAfterInsert
    private void createChildAccountsFromGlobalPartner(List<Account> newAccounts, Map<Id, Account> newMap) {
        List<Account> globalPartnerToCreateChilds = new List<Account>();
        List<Account> accountsToInsert = new List<Account>();
        
        for (Account a : newAccounts) {
            if (a.Category__c == 'Global Partner' && a.Territories__c != null) {
                globalPartnerToCreateChilds.add(a);
            }
        }
        
        if (!globalPartnerToCreateChilds.isEmpty()) {
            accountsToInsert.addAll(AccountHelper.getChildsToCreateFromGlobalParternTerritories(globalPartnerToCreateChilds));
        }
        
        if (!accountsToInsert.isEmpty()) {
            insert accountsToInsert;
        }
    }
    
    // From original AccountHandler.handleAfterUpdate
    private void handleSubtitlesAudiosAndTerritories(List<Account> newAccounts, Map<Id, Account> newMap, Map<Id, Account> oldMap) {
        List<Account> accountsWithSubtitlesChanged = new List<Account>();
        List<Account> accountsWithAudiosChanged = new List<Account>();
        List<Account> globalPartnerToCreateChilds = new List<Account>();
        List<Account> accountsToInsert = new List<Account>();
        
        for (Account a : newAccounts) {
            Account oldA = oldMap.get(a.Id);
            
            if (a.All_Subtitles_on_titles__c != oldA.All_Subtitles_on_titles__c && a.Number_of_Subtitles__c == 'All Subtitles') {
                accountsWithSubtitlesChanged.add(a);
            }
            
            if (a.All_Audios_on_titles__c != oldA.All_Audios_on_titles__c && a.Number_of_Audios__c == 'All Audios') {
                accountsWithAudiosChanged.add(a);
            }
            
            if (a.Category__c == 'Global Partner' && a.Territories__c != null && a.Territories__c != oldA.Territories__c) {
                globalPartnerToCreateChilds.add(a);
            }
        }
        
        if (!accountsWithAudiosChanged.isEmpty() || !accountsWithSubtitlesChanged.isEmpty()) {
            AccountHelper.updateOnTitlesAudiosandSubtitles(accountsWithSubtitlesChanged, accountsWithAudiosChanged);
        }
        
        if (!globalPartnerToCreateChilds.isEmpty()) {
            accountsToInsert.addAll(AccountHelper.getChildsToCreateFromGlobalParternTerritories(globalPartnerToCreateChilds));
        }
        
        if (!accountsToInsert.isEmpty()) {
            insert accountsToInsert;
        }
    }
    
    // From Account_BeforeUpdate_Deals
    private void updateDealsOnAccount(List<Account> newAccounts, Map<Id, Account> oldMap) {
        Map<Id, Account> accountToUpdateDeals = new Map<Id, Account>();
        Map<Id, List<Deal__c>> mapAccountDeal = new Map<Id, List<Deal__c>>();
        Map<Id, List<Deal__c>> mapGlobalDeal = new Map<Id, List<Deal__c>>();
        Map<Id, Id> mapPartnerGlobalPartner = new Map<Id, Id>();
        Set<Id> territorios = new Set<Id>();
        
        Boolean dealsDeleted = false;
        for (Account partner : newAccounts) {
            for (String right : RIGHTS_TO_FIELDS.keySet()) {
                if (partner.get(RIGHTS_TO_FIELDS.get(right)) == null && 
                    partner.get(RIGHTS_TO_FIELDS.get(right)) != oldMap.get(partner.Id).get(RIGHTS_TO_FIELDS.get(right))) {
                    dealsDeleted = true;
                }
            }
            
            if (dealsDeleted) {
                accountToUpdateDeals.put(partner.Id, partner);
                territorios.add(partner.Territory1__c);
                mapAccountDeal.put(partner.Id, new List<Deal__c>());
                if (partner.ParentId != null) {
                    mapPartnerGlobalPartner.put(partner.Id, partner.ParentId);
                    mapGlobalDeal.put(partner.ParentId, new List<Deal__c>());
                }
            }
            dealsDeleted = false;
        }
        
        if (accountToUpdateDeals.isEmpty()) {
            return;
        }
        
        List<Deal__c> deals = new List<Deal__c>();
        Map<Id, Territory__c> mapTerritorios;
        
        deals.addAll([
            SELECT Id, DealPartner__c, DealPartner__r.Territory1__c, DealPartner__r.Territory1__r.Name, 
                   Rights__c, Term_Start_Date__c, Territory__c 
            FROM Deal__c 
            WHERE DealPartner__c IN :accountToUpdateDeals.keySet() 
                AND Rights__c != NULL 
                AND Term_Start_Date__c != NULL
                AND Term_Start_Date__c <= :Date.today()
                AND Stage__c = 'Closed'
        ]);
        
        if (!territorios.isEmpty()) {
            mapTerritorios = new Map<Id, Territory__c>([
                SELECT Id, Name 
                FROM Territory__c 
                WHERE Id IN :territorios
            ]);
        }
        
        if (!mapPartnerGlobalPartner.isEmpty()) {
            deals.addAll([
                SELECT Id, DealPartner__c, DealPartner__r.Territory1__c, DealPartner__r.Territory1__r.Name, 
                       Rights__c, Term_Start_Date__c, Territory__c 
                FROM Deal__c 
                WHERE DealPartner__c IN :mapPartnerGlobalPartner.values()
                    AND Rights__c != NULL 
                    AND Term_Start_Date__c != NULL 
                    AND Term_Start_Date__c <= :Date.today()
                    AND Stage__c = 'Closed'
            ]);
        }
        
        if (!deals.isEmpty()) {
            for (Deal__c deal : deals) {
                if (mapAccountDeal.containsKey(deal.DealPartner__c)) {
                    mapAccountDeal.get(deal.DealPartner__c).add(deal);
                }
                if (mapGlobalDeal.containsKey(deal.DealPartner__c)) {
                    mapGlobalDeal.get(deal.DealPartner__c).add(deal);
                }
            }
        }
        
        // Add global partner deals to account/partner deal list for same territory
        for (Id account : mapPartnerGlobalPartner.keySet()) {
            for (Deal__c deal : mapGlobalDeal.get(mapPartnerGlobalPartner.get(account))) {
                if (deal.Territory__c != null && 
                    deal.Territory__c.split(';').contains(mapTerritorios.get(accountToUpdateDeals.get(account).Territory1__c).Name)) {
                    mapAccountDeal.get(account).add(deal);
                }
            }
        }
        
        // Assign the most recent deal for each right
        Integer dCurrentHoy = 0;
        Integer dNuevoHoy = 0;
        for (Id accountId : mapAccountDeal.keySet()) {
            if (mapAccountDeal.get(accountId).isEmpty()) {
                continue;
            }
            
            Account account = accountToUpdateDeals.get(accountId);
            for (String right : RIGHTS_TO_FIELDS.keySet()) {
                if (account.get(RIGHTS_TO_FIELDS.get(right)) == null && 
                    account.get(RIGHTS_TO_FIELDS.get(right)) != oldMap.get(account.Id).get(RIGHTS_TO_FIELDS.get(right))) {
                    
                    Deal__c currentDeal = new Deal__c();
                    for (Deal__c dealAccount : mapAccountDeal.get(accountId)) {
                        List<String> rightsInDeal = new List<String>(dealAccount.Rights__c.split(';'));
                        if (rightsInDeal.contains(right)) {
                            if (account.get(RIGHTS_TO_FIELDS.get(right)) == null) {
                                currentDeal = dealAccount;
                                dCurrentHoy = Date.today().daysBetween(dealAccount.Term_Start_Date__c) * -1;
                                account.put(RIGHTS_TO_FIELDS.get(right), dealAccount.Id);
                            } else {
                                dNuevoHoy = Date.today().daysBetween(dealAccount.Term_Start_Date__c) * -1;
                                if (dNuevoHoy < dCurrentHoy || dNuevoHoy == 0) {
                                    currentDeal = dealAccount;
                                    account.put(RIGHTS_TO_FIELDS.get(right), dealAccount.Id);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    // From Actualizar_Costes_Parents_Dependientes
    private void copyCostsFromGlobalPartner(List<Account> newAccounts, Map<Id, Account> oldMap) {
        Map<Account, Id> mapChildActualizIdGlobal = new Map<Account, Id>();
        
        for (Account so : newAccounts) {
            if (so.ParentId != null) {
                mapChildActualizIdGlobal.put(so, so.ParentId);
            }
        }
        
        if (mapChildActualizIdGlobal.isEmpty()) {
            return;
        }
        
        Map<Id, Account> globalP = new Map<Id, Account>([
            SELECT Id, ParentId, SD_Material_Cost__c, HD_Material_Cost__c, UHD_Material_Cost__c, 
                   Subtitles_Material_Cost__c, Audio_asset_cost__c, Subtitles_full_asset_cost__c, 
                   Subtitles_forced_asset_cost__c, Video_file_SD_asset_cost__c, Code__c,
                   Video_file_HD_asset_cost__c, Video_file_UHD_asset_cost__c, Trailer_asset_cost__c, 
                   Metadata_asset_cost__c, Bonus_Material_Cost__c
            FROM Account 
            WHERE Id IN :mapChildActualizIdGlobal.values()
        ]);
        
        for (Account child : mapChildActualizIdGlobal.keySet()) {
            Account so = globalP.get(child.ParentId);
            if (so == null) {
                continue;
            }
            
            Map<String, Decimal> soFields = new Map<String, Decimal> {
                'SD_Material_Cost__c' => so.SD_Material_Cost__c,
                'HD_Material_Cost__c' => so.HD_Material_Cost__c,
                'UHD_Material_Cost__c' => so.UHD_Material_Cost__c,
                'Subtitles_Material_Cost__c' => so.Subtitles_Material_Cost__c,
                'Audio_asset_cost__c' => so.Audio_asset_cost__c,
                'Subtitles_full_asset_cost__c' => so.Subtitles_full_asset_cost__c,
                'Subtitles_forced_asset_cost__c' => so.Subtitles_forced_asset_cost__c,
                'Video_file_SD_asset_cost__c' => so.Video_file_SD_asset_cost__c,
                'Video_file_HD_asset_cost__c' => so.Video_file_HD_asset_cost__c,
                'Video_file_UHD_asset_cost__c' => so.Video_file_UHD_asset_cost__c,
                'Trailer_asset_cost__c' => so.Trailer_asset_cost__c,
                'Metadata_asset_cost__c' => so.Metadata_asset_cost__c,
                'Bonus_Material_Cost__c' => so.Bonus_Material_Cost__c
            };
            
            for (String field : soFields.keySet()) {
                if (child.get(field) == null) {
                    child.put(field, soFields.get(field));
                }
            }
            
            if (so.Code__c != null) {
                child.put('Code__c', so.Code__c);
            }
        }
    }
    
    private void updateCostsFromGlobalPartner(List<Account> newAccounts, Map<Id, Account> oldMap) {
        Map<Id, Account> mapIdGlobalActualiz = new Map<Id, Account>();
        
        for (Account so : newAccounts) {
            if (so.Category__c == 'Global Partner') {
                mapIdGlobalActualiz.put(so.Id, so);
            }
        }
        
        if (mapIdGlobalActualiz.isEmpty()) {
            return;
        }
        
        List<Account> ac = [
            SELECT Id, ParentId, SD_Material_Cost__c, HD_Material_Cost__c, UHD_Material_Cost__c, 
                   Subtitles_Material_Cost__c, Audio_asset_cost__c, Subtitles_full_asset_cost__c, 
                   Subtitles_forced_asset_cost__c, Video_file_SD_asset_cost__c,
                   Video_file_HD_asset_cost__c, Video_file_UHD_asset_cost__c, Trailer_asset_cost__c, 
                   Metadata_asset_cost__c, Bonus_Material_Cost__c
            FROM Account 
            WHERE ParentId IN :mapIdGlobalActualiz.keySet()
        ];
        
        List<Account> actualiz = new List<Account>();
        Map<Account, Id> acParent = new Map<Account, Id>();
        for (Account aux : ac) {
            acParent.put(aux, aux.ParentId);
        }
        
        for (Account child : acParent.keySet()) {
            Account so = mapIdGlobalActualiz.get(acParent.get(child));
            Map<String, Decimal> soFields = new Map<String, Decimal> {
                'SD_Material_Cost__c' => so.SD_Material_Cost__c,
                'HD_Material_Cost__c' => so.HD_Material_Cost__c,
                'UHD_Material_Cost__c' => so.UHD_Material_Cost__c,
                'Subtitles_Material_Cost__c' => so.Subtitles_Material_Cost__c,
                'Audio_asset_cost__c' => so.Audio_asset_cost__c,
                'Subtitles_full_asset_cost__c' => so.Subtitles_full_asset_cost__c,
                'Subtitles_forced_asset_cost__c' => so.Subtitles_forced_asset_cost__c,
                'Video_file_SD_asset_cost__c' => so.Video_file_SD_asset_cost__c,
                'Video_file_HD_asset_cost__c' => so.Video_file_HD_asset_cost__c,
                'Video_file_UHD_asset_cost__c' => so.Video_file_UHD_asset_cost__c,
                'Trailer_asset_cost__c' => so.Trailer_asset_cost__c,
                'Metadata_asset_cost__c' => so.Metadata_asset_cost__c,
                'Bonus_Material_Cost__c' => so.Bonus_Material_Cost__c
            };
            
            for (String fieldName : soFields.keySet()) {
                Decimal fieldValue = soFields.get(fieldName);
                if (fieldValue != null) {
                    Decimal fieldChildValue = (Decimal)child.get(fieldName);
                    if (fieldChildValue == null) {
                        child.put(fieldName, fieldValue);
                    }
                }
            }
            
            if (so.Code__c != null) {
                child.put('Code__c', so.Code__c);
            }
            
            actualiz.add(child);
        }
        
        if (!actualiz.isEmpty()) {
            Database.SaveResult[] results = Database.update(actualiz, false);
            for (Integer i = 0; i < actualiz.size(); i++) {
                if (!results[i].isSuccess()) {
                    for (Database.Error e : results[i].getErrors()) {
                        Account parentAccount = mapIdGlobalActualiz.get(actualiz.get(i).ParentId);
                        if (parentAccount != null) {
                            parentAccount.addError(e.getStatusCode() + ' ' + e.getMessage() + ' ' + e.getFields());
                        }
                    }
                }
            }
        }
    }
    
    // From After_Update_Account
    private void processAccountUpdates(List<Account> newAccounts, Map<Id, Account> oldMap) {
        String classname = 'AccountTriggerHandler';
        Set<Id> accountsChangedFBIP = new Set<Id>();
        List<Account> accountsChangedDeal = new List<Account>();
        List<Title_Territory__c> titlesToUpdateMSBurntforcedsubtitles = new List<Title_Territory__c>();
        Map<Id, Map<String, Boolean>> mpchanges = new Map<Id, Map<String, Boolean>>();
        
        List<Email__c> emails = [SELECT admin__c FROM Email__c];
        if (emails.isEmpty()) {
            insert TestDataFactory.createCustomEmail();
        }
        
        for (Account account : newAccounts) {
            if (account.Forced_burnt_into_the_picture__c != oldMap.get(account.Id).Forced_burnt_into_the_picture__c) {
                accountsChangedFBIP.add(account.Id);
            }
            
            if (account.Last_deal_SVOD__c != oldMap.get(account.Id).Last_deal_SVOD__c ||
                account.Last_deal_VOD__c != oldMap.get(account.Id).Last_deal_VOD__c ||
                account.Last_deal_FVOD__c != oldMap.get(account.Id).Last_deal_FVOD__c ||
                account.Last_deal_EST__c != oldMap.get(account.Id).Last_deal_EST__c ||
                Test.isRunningTest()) {
                
                accountsChangedDeal.add(account);
                mpchanges.put(account.Id, new Map<String, Boolean> {
                    'SVOD' => account.Last_deal_SVOD__c != oldMap.get(account.Id).Last_deal_SVOD__c,
                    'VOD' => account.Last_deal_VOD__c != oldMap.get(account.Id).Last_deal_VOD__c,
                    'FVOD' => account.Last_deal_FVOD__c != oldMap.get(account.Id).Last_deal_FVOD__c,
                    'EST' => account.Last_deal_EST__c != oldMap.get(account.Id).Last_deal_EST__c
                });
            }
        }
        
        if (!accountsChangedFBIP.isEmpty()) {
            List<Title_Territory__c> titles = [
                SELECT Id, Partner__c, Licence_category__c, Deal__c, MS_Burnt_forced_subtitles__c
                FROM Title_Territory__c
                WHERE MS_Burnt_forced_subtitles__c != TRUE
                    AND Partner__c IN :accountsChangedFBIP
            ];
            for (Title_Territory__c title : titles) {
                title.MS_Burnt_forced_subtitles__c = true;
                titlesToUpdateMSBurntforcedsubtitles.add(title);
            }
        }
        
        if (!accountsChangedDeal.isEmpty()) {
            BatchChangeDealOnTitleFromAccount b = new BatchChangeDealOnTitleFromAccount(accountsChangedDeal, oldMap, mpchanges);
            if (!Test.isRunningTest()) {
                Database.executeBatch(b, 1);
            }
        }
        
        if (!titlesToUpdateMSBurntforcedsubtitles.isEmpty() && !System.isFuture() && !System.isBatch()) {
            GeneralBatch b = new GeneralBatch(titlesToUpdateMSBurntforcedsubtitles, 2);
            Database.executeBatch(b, 100);
        } else if (!titlesToUpdateMSBurntforcedsubtitles.isEmpty()) {
            LogsHelper.processSaveResults(titlesToUpdateMSBurntforcedsubtitles, 
                Database.update(titlesToUpdateMSBurntforcedsubtitles, false), 
                'Set MS Burnt forced subtitle to true from account', classname);
        }
    }
    
    // From GlobalPartner_AfterUpdate_Deals
    private void updateDependentPartnerDeals(List<Account> newAccounts, Map<Id, Account> oldMap) {
        if (isExecuting) {
            return;
        }
        
        Map<Id, Account> globalPartnersUpdatesDeals = new Map<Id, Account>();
        Boolean dealsChanged = false;
        
        for (Account partner : newAccounts) {
            if (partner.Category__c == 'Global Partner') {
                for (String right : RIGHTS_TO_FIELDS.keySet()) {
                    if (partner.get(RIGHTS_TO_FIELDS.get(right)) != oldMap.get(partner.Id).get(RIGHTS_TO_FIELDS.get(right))) {
                        dealsChanged = true;
                    }
                }
                if (dealsChanged) {
                    globalPartnersUpdatesDeals.put(partner.Id, partner);
                }
                dealsChanged = false;
            }
        }
        
        if (globalPartnersUpdatesDeals.isEmpty()) {
            return;
        }
        
        List<Account> partnersWithGlobal = [
            SELECT Id, Name, ParentId, Last_deal_SVOD__c, Last_deal_VOD__c, Last_deal_FVOD__c, Last_deal_EST__c 
            FROM Account 
            WHERE ParentId IN :globalPartnersUpdatesDeals.keySet()
        ];
        
        List<Account> partnersToUpdate = new List<Account>();
        for (Account partner : partnersWithGlobal) {
            if (processedAccountIds.contains(partner.Id)) {
                continue;
            }
            
            Account globalP = globalPartnersUpdatesDeals.get(partner.ParentId);
            for (String right : RIGHTS_TO_FIELDS.keySet()) {
                if (globalP.get(RIGHTS_TO_FIELDS.get(right)) != oldMap.get(globalP.Id).get(RIGHTS_TO_FIELDS.get(right))) {
                    if (partner.get(RIGHTS_TO_FIELDS.get(right)) != null) {
                        partner.put(RIGHTS_TO_FIELDS.get(right), null);
                    } else {
                        partner.put(RIGHTS_TO_FIELDS.get(right), globalP.get(RIGHTS_TO_FIELDS.get(right)));
                    }
                }
            }
            partnersToUpdate.add(partner);
            processedAccountIds.add(partner.Id);
        }
        
        if (!partnersToUpdate.isEmpty()) {
            isExecuting = true;
            try {
                update partnersToUpdate;
            } finally {
                isExecuting = false;
            }
        }
    }
    
    // From Account_After_Insert
    private void syncPartnersWithOrzon(List<Account> newAccounts, Map<Id, Account> oldMap, Boolean isInsert) {
        List<Account> partners = new List<Account>();
        
        for (Account a : newAccounts) {
            if (isInsert && a.Permanent_storage__c != null && 
                a.Territory1__c != WuakiHelper.Territory_Internacional && 
                a.Partner_Orzon_ID__c == null && 
                a.Category__c != 'Global Partner') {
                partners.add(a);
            }
            
            if (!isInsert) {
                Account oldA = oldMap.get(a.Id);
                if (a.Territory1__c != WuakiHelper.Territory_Internacional && 
                    a.Category__c != 'Global Partner' && 
                    ((a.Partner_Orzon_ID__c == null && a.Permanent_storage__c != null && oldA.Permanent_storage__c == null) || 
                     (a.Partner_Orzon_ID__c != null && (oldA.Taxes__c != a.Taxes__c || oldA.Deductions__c != a.Deductions__c)))) {
                    partners.add(a);
                }
            }
        }
        
        if (!partners.isEmpty() && !Test.isRunningTest()) {
            BatchWSSyncOrzon bWSSO = new BatchWSSyncOrzon(4, partners);
            Database.executeBatch(bWSSO, 100);
        }
    }
}