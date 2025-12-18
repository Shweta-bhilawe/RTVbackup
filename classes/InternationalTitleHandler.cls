public with sharing class InternationalTitleHandler {

    String classname = 'InternationalTitleHandler';
    
    // Constructor
    public InternationalTitleHandler(Boolean isExecuting, Integer size) {
        // Parameters available for future logging/monitoring
    }    
    
    /*========================================
     * BEFORE INSERT LOGIC
     * From: International_Title_Before_Insert_Update
     *========================================*/
    public void OnBeforeInsert(List<International_Title__c> newInters, Map<ID, International_Title__c> newIntersMap) {            
        System.debug(LoggingLevel.DEBUG, 'Start:InternationalTitleHandler.OnBeforeInsert');
        
        Set<International_title__c> interToUpFormulas = new Set<International_title__c>();
        
        for (International_title__c it : newInters) {
            // Set Send_to_Ingest flag if ID_Orzon is populated
            if (it.ID_Orzon__c != null) {
                it.Send_to_Ingest__c = true;
            }
        }
        
        System.debug(LoggingLevel.DEBUG, 'End:InternationalTitleHandler.OnBeforeInsert');
    }
    
    /*========================================
     * BEFORE UPDATE LOGIC
     * From: International_Title_Before_Insert_Update
     *========================================*/
    public void OnBeforeUpdate(List<International_Title__c> oldInters, List<International_Title__c> newInters, 
        Map<ID, International_Title__c> oldIntersMap, Map<ID, International_Title__c> newIntersMap) {            
        
        System.debug(LoggingLevel.DEBUG, 'Start:InternationalTitleHandler.OnBeforeUpdate');
        
        Set<International_title__c> interToUpFormulas = new Set<International_title__c>();
        
        for (International_title__c it : newInters) {
            International_title__c oldIt = oldIntersMap.get(it.Id);
            
            // Handle Update__c flag
            if (it.Update__c == true) {
                interToUpFormulas.add(it);
                it.Update__c = false;      
            }
            
            // Set Send_to_Ingest flag if ID_Orzon is newly populated
            if (it.ID_Orzon__c != null && oldIt.ID_Orzon__c == null) {
                it.Send_to_Ingest__c = true;
            }
        }
        
        // Update formulas for records flagged with Update__c
        if (!interToUpFormulas.isEmpty()) {
            actualizarFormulas(interToUpFormulas);
        }
        
        System.debug(LoggingLevel.DEBUG, 'End:InternationalTitleHandler.OnBeforeUpdate');
    }
    
    /*========================================
     * AFTER INSERT LOGIC
     * From: InternationalTitleHandler + International_Title_After_Insert_Update
     *========================================*/
    public void OnAfterInsert(List<International_Title__c> newInters, Map<ID, International_Title__c> newIntersMap) { 
        
        System.debug(LoggingLevel.DEBUG, 'Start:InternationalTitleHandler.OnAfterInsert');
        System.debug('International_Title_After_Insert_Update');
        
        // Variables from original handler
        Set<ID> Extra_global_parents_id = new Set<ID>(); 
        Set<ID> IDS_global_title_to_recalculate_filters = new Set<ID>();
        
        // Variables from International_Title_After_Insert_Update
        Set<International_title__c> internacionalToCreateLocalTitles = new Set<International_title__c>();
        List<International_title__c> ittoingest = new List<International_title__c>();
        List<International_title__c> itingested = new List<International_title__c>();
        List<ID> globalPartnersID = new List<ID>();
        
        // Process each record
        for (International_Title__c it : newInters) {
            
            // Original handler logic
            if (it.Season_Global_TvShow__c != null) {
                IDS_global_title_to_recalculate_filters.add(it.Id);
            }
            
            if (it.RecordTypeID == InternationalTitleHelper.EXTRA_RECORD_TYPE_ID) {
                Extra_global_parents_id.add(it.Extra_Global_Parent__c);
            }
            
            // Logic from International_Title_After_Insert_Update
            if (it.Create_local_titles__c) {
                System.debug('Create_local_titles__c');
                internacionalToCreateLocalTitles.add(it);
                globalPartnersID.add(it.Partner__c);
            }
            
            if (it.Send_to_Ingest__c && it.ID_Orzon__c == null) {
                System.debug('Send_to_Ingest__c');
                ittoingest.add(it);
            }
            
            if (it.ID_Orzon__c != null) {
                itingested.add(it);
            }
        }
        
        // Execute post-processing
        if (!Extra_global_parents_id.isEmpty()) {
            InternationalTitleHelper.setExtraSuffix(Extra_global_parents_id);
        }
        
        if (!IDS_global_title_to_recalculate_filters.isEmpty()) {
            InternationalTitleHelper.recalculateGlobalTitleFilters(IDS_global_title_to_recalculate_filters);
        }
        
        if (!internacionalToCreateLocalTitles.isEmpty()) {
            crearTitlesFromInternational(internacionalToCreateLocalTitles, globalPartnersID);
        }
        
        // Skip batch execution in test context
        if (!ittoingest.isEmpty() && !Test.isRunningTest()) {
            System.debug('ittoingest');
            BatchWSSyncOrzon bWSSO = new BatchWSSyncOrzon(7, ittoingest);
            Database.executeBatch(bWSSO, 100);
        }
        
        if (!itingested.isEmpty() && !Test.isRunningTest()) {
            System.debug('ittoingested');
            BatchWSSyncOrzon bWSSO = new BatchWSSyncOrzon(8, itingested);
            Database.executeBatch(bWSSO, 100);
        }
        
        System.debug(LoggingLevel.DEBUG, 'End:InternationalTitleHandler.OnAfterInsert');
        System.debug('FIN::International_Title_After_Insert_Update');
    }
    
    /*========================================
     * AFTER UPDATE LOGIC
     * From: InternationalTitleHandler + International_Title_After_Insert_Update
     *========================================*/
    public void OnAfterUpdate(List<International_Title__c> oldInters, List<International_Title__c> newInters, 
        Map<ID, International_Title__c> newIntersMap, Map<ID, International_Title__c> oldIntersMap) {
        
        System.debug(LoggingLevel.DEBUG, 'Start:InternationalTitleHandler.OnAfterUpdate');
        System.debug('International_Title_After_Insert_Update');
        
        // Variables from original handler
        Set<ID> IDS_global_title_to_recalculate_filters = new Set<ID>();	
        Map<ID, ID> map_globaltitle_lastfilter = new Map<ID, ID>();
        Map<ID, International_title__c> map_new_global_changes_tag = new Map<ID, International_title__c>();
        Map<ID, International_title__c> map_old_global_changes_tag = new Map<ID, International_title__c>();
        
        // Variables from International_Title_After_Insert_Update
        Set<International_title__c> internacionalToCreateLocalTitles = new Set<International_title__c>();
        List<International_title__c> itchangedversion = new List<International_title__c>();
        List<International_title__c> ittoingest = new List<International_title__c>();
        List<International_title__c> itingested = new List<International_title__c>();
        List<ID> globalPartnersID = new List<ID>();
        
        // Process each record
        for (International_Title__c it : newInters) {
            International_Title__c old_it = oldIntersMap.get(it.Id);
            
            // Original handler logic
            if (it.Season_Global_TvShow__c != old_it.Season_Global_TvShow__c) {
                if (it.Season_Global_TvShow__c != null) {
                    IDS_global_title_to_recalculate_filters.add(it.Season_Global_TvShow__c);
                }
            }
            
            if (it.Last_Filter__c != old_it.Last_Filter__c && it.Last_Filter__c != null) {
                map_globaltitle_lastfilter.put(it.ID, it.Last_Filter__c);
            }
            
            if (it.Tags__c != old_it.Tags__c) {
                map_new_global_changes_tag.put(it.ID, it);
                map_old_global_changes_tag.put(old_it.ID, old_it);
            }
            
            // Logic from International_Title_After_Insert_Update
            if (it.Create_local_titles__c && it.Create_local_titles__c != old_it.Create_local_titles__c) {
                System.debug('Create_local_titles__c');
                internacionalToCreateLocalTitles.add(it);
                globalPartnersID.add(it.Partner__c);
            }
            
            if (it.Version__c != old_it.Version__c) {
                System.debug('Version__c is changed');
                itchangedversion.add(it);
            }
            
            if (it.Send_to_Ingest__c && it.ID_Orzon__c == null && !old_it.Send_to_Ingest__c) {
                System.debug('Send_to_Ingest__c');
                ittoingest.add(it);
            }
            
            if (it.ID_Orzon__c != null && old_it.ID_Orzon__c == null) {
                itingested.add(it);
            }
        }
        
        // Execute post-processing
        if (!map_globaltitle_lastfilter.isEmpty()) {
            List<Filter_Global_Title__c> filter = new List<Filter_Global_Title__c>();
            filter.addAll(InternationalTitleHelper.createFilterFromLastFilterField(map_globaltitle_lastfilter));
            LogsHelper.processSaveResults(
                filter, 
                Database.insert(filter, false), 
                'Insert Filter Relation From Last Filter Global Title', 
                classname
            );
        }
        
        if (!IDS_global_title_to_recalculate_filters.isEmpty()) {
            InternationalTitleHelper.recalculateGlobalTitleFilters(IDS_global_title_to_recalculate_filters);
        }
        
        if (!itchangedversion.isEmpty()) {
            List<Title_Territory__c> titleschangedversion = [
                SELECT Version__c, International_title__r.Version__c 
                FROM Title_Territory__c 
                WHERE International_title__c IN :itchangedversion
            ];
            
            for (Title_Territory__c tt : titleschangedversion) {
                tt.Version__c = tt.International_title__r.Version__c;
            }
            
            update titleschangedversion;
        }
        
        if (!internacionalToCreateLocalTitles.isEmpty()) {
            crearTitlesFromInternational(internacionalToCreateLocalTitles, globalPartnersID);
        }
        
        // Skip batch execution in test context
        if (!ittoingest.isEmpty() && !Test.isRunningTest()) {
            System.debug('ittoingest');
            BatchWSSyncOrzon bWSSO = new BatchWSSyncOrzon(7, ittoingest);
            Database.executeBatch(bWSSO, 100);
        }
        
        if (!itingested.isEmpty() && !Test.isRunningTest()) {
            System.debug('ittoingested');
            BatchWSSyncOrzon bWSSO = new BatchWSSyncOrzon(8, itingested);
            Database.executeBatch(bWSSO, 100);
        }
        
        System.debug(LoggingLevel.DEBUG, 'End:InternationalTitleHandler.OnAfterUpdate');
        System.debug('FIN::International_Title_After_Insert_Update');
    }
    
    /*========================================
     * AFTER DELETE LOGIC
     *========================================*/
    public void OnAfterDelete(List<International_Title__c> oldInters, Map<ID, International_Title__c> oldIntersMap) {
        
        System.debug(LoggingLevel.DEBUG, 'Start:InternationalTitleHandler.OnAfterDelete');   
        
        List<International_Title__c> internationaltitles_to_delete_externalkey = new List<International_Title__c>();
        
        for (International_Title__c it : oldInters) {
            if (it.ID_Orzon__c != null) {
                internationaltitles_to_delete_externalkey.add(it);
            }
        }
        
        // Skip batch execution in test context
        if (!internationaltitles_to_delete_externalkey.isEmpty() && !Test.isRunningTest()) {
            BatchDeleteExternalKeyFromGlobalTitle batch_delete_externalkey = 
                new BatchDeleteExternalKeyFromGlobalTitle(internationaltitles_to_delete_externalkey);
            Database.executeBatch(
                batch_delete_externalkey, 
                (Integer)BatchDeleteExternalKeyFromTitleSettings__c.getOrgDefaults().scope_size__c
            );
        }       
        
        System.debug(LoggingLevel.DEBUG, 'End:InternationalTitleHandler.OnAfterDelete');
    }
    
    /*========================================
     * AFTER UNDELETE LOGIC
     *========================================*/
    public void OnUndelete(List<International_Title__c> newInters, Map<ID, International_Title__c> newIntersMap) {
        System.debug(LoggingLevel.DEBUG, 'Start:InternationalTitleHandler.OnUndelete');
        // Add undelete logic here if needed in future
        System.debug(LoggingLevel.DEBUG, 'End:InternationalTitleHandler.OnUndelete');
    }
    
    /*========================================
     * PRIVATE HELPER METHODS
     * Moved from trigger to handler
     *========================================*/
    
    /**
     * Actualizar Formulas - Updates formula fields based on related Title_Territory records
     * Moved from: International_Title_Before_Insert_Update trigger
     */
    private void actualizarFormulas(Set<International_title__c> interToUpFormulas) {  
        System.debug('Actualizando Formulas');  
        
        // Query all related titles
        List<Title_Territory__c> titles = [
            SELECT International_title__c, Territory_Name__c, Audio__c, Subtitles__c, Avails_ID__c 
            FROM Title_Territory__c 
            WHERE International_title__c IN :interToUpFormulas
        ];
        
        // Map International Title ID to list of Title Territories
        Map<ID, List<Title_Territory__c>> mapIntLisTi = new Map<ID, List<Title_Territory__c>>();
        for (Title_Territory__c title : titles) {
            if (!mapIntLisTi.containsKey(title.International_title__c)) {
                mapIntLisTi.put(title.International_title__c, new List<Title_Territory__c>());
            }
            mapIntLisTi.get(title.International_title__c).add(title);
        }
        
        // Update formula fields
        for (International_title__c inter : interToUpFormulas) {
            inter.Audios_on_local_titles__c = null;
            inter.Subtitles_on_local_titles__c = null;
            inter.Avails_ID_on_local_titles__c = null;
            inter.Titles_Created_in__c = null;
            
            Set<String> audios = new Set<String>();
            Set<String> subtitulos = new Set<String>();  
            Set<String> availsid = new Set<String>();
            Set<String> territories = new Set<String>();
            
            if (mapIntLisTi.get(inter.ID) != null) {
                for (Title_Territory__c title : mapIntLisTi.get(inter.ID)) {              
                    if (title.Audio__c != null) {            
                        audios.addAll(title.Audio__c.split(';'));        
                    }
                    
                    if (title.Subtitles__c != null) {
                        subtitulos.addAll(title.Subtitles__c.split(';'));          
                    }
                    
                    if (title.Avails_ID__c != null) {
                        availsid.add(title.Avails_ID__c);
                    }
                    
                    territories.add(title.Territory_Name__c);
                }
                
                if (audios.size() > 0) {
                    inter.Audios_on_local_titles__c = String.join(new List<String>(audios), ';');
                }
                if (subtitulos.size() > 0) {
                    inter.Subtitles_on_local_titles__c = String.join(new List<String>(subtitulos), ';');
                }
                if (!availsid.isEmpty()) {
                    inter.Avails_ID_on_local_titles__c = String.join(new List<String>(availsid), ';');
                }
                if (!territories.isEmpty()) {
                    inter.Titles_Created_in__c = String.join(new List<String>(territories), ';');
                }
            }              
        }    
        
        System.debug('Fin::Actualizando Formulas');  
    }
    
    /**
     * Crear Titles From International - Creates Title_Territory records from International_title
     * Moved from: International_Title_After_Insert_Update trigger
     */
    private void crearTitlesFromInternational(Set<International_title__c> internacionals, List<ID> globalPartnersID) {
        
        System.debug('............... Creando Titles Locales From Internacional');
        
        // Query territories
        List<Territory__c> rterritorios = [
            SELECT ID, NAME, Country_language__c 
            FROM Territory__c
        ];
        Map<String, Territory__c> mterritorios = new Map<String, Territory__c>();
        for (Territory__c t : rterritorios) {
            mterritorios.put(t.NAME, t);
        }
        
        // Query partners
        Map<ID, Map<String, Account>> mapGlobalyPartners = new Map<ID, Map<String, Account>>();
        Account empitypartner = new Account();
        
        if (globalPartnersID.size() > 0) {		
            List<Account> partners = [
                SELECT ID, Name, ParentID, Territory1__c, Territory1__r.Name 
                FROM Account 
                WHERE (ParentID IN :globalPartnersID OR Name = 'Empty Partner')
            ];
            
            for (Account partner : partners) {
                if (partner.Name != 'Empty Partner') {
                    if (!mapGlobalyPartners.containsKey(partner.ParentID)) {
                        mapGlobalyPartners.put(partner.ParentID, new Map<String, Account>());
                    }
                    mapGlobalyPartners.get(partner.ParentID).put(partner.Territory1__r.Name, partner);
                } else {
                    empitypartner = partner;
                }
            }
        }
        
        // Create Title_Territory records
        List<International_title__c> ittoup = new List<International_title__c>();
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        
        for (International_title__c international : internacionals) {
            International_title__c it = new International_title__c(ID = international.ID);
            
            Set<String> created = new Set<String>();
            Map<String, Account> mapTerritorioPartner = mapGlobalyPartners.get(international.Partner__c);
            Set<String> territorios = new Set<String>();
            
            if (international.Territories__c != null) {
                territorios.addAll(international.Territories__c.split(';'));
            }
            
            if (international.Titles_Created_in__c != null) {
                created.addAll(international.Titles_Created_in__c.split(';'));
                territorios.removeAll(created);
            }
            
            for (String territorio : territorios) {
                Title_Territory__c title = new Title_Territory__c();
                title.Name = international.Original_Title__c;
                title.Original_Title__c = international.Original_Title__c;
                title.RecordTypeID = WuakiHelper.Rtype_TT_Movie;
                System.debug('territorio' + territorio + ' : ' + mapTerritorioPartner);  
                
                title.Partner__c = mapTerritorioPartner != null ? 
                    (mapTerritorioPartner.get(territorio) != null ? 
                        mapTerritorioPartner.get(territorio).ID : empitypartner.ID) : 
                    empitypartner.ID;
                title.TMDB_ID__c = international.TMDB_ID__c;
                title.Territory__c = mterritorios.get(territorio).ID;
                title.Category1__c = international.CP_Category__c;
                title.International_title__c = international.ID;
                title.Avails_ID__c = international.Avails_ID__c;
                title.Audio__c = mterritorios.get(territorio).Country_language__c;
                title.Version__c = international.Version__c;
                title.Quality1__c = international.Quality__c;
                title.Theatrical_release_year__c = international.Year__c;
                titles.add(title);
            }
            
            created.addAll(territorios);
            it.Titles_Created_in__c = String.join(new List<String>(created), ';');
            it.Create_local_titles__c = false;
            it.Avails_ID__c = null;
            it.Quality__c = null;
            ittoup.add(it);
        }
        
        System.debug(Database.insert(titles, false));
        update ittoup;
    }
}