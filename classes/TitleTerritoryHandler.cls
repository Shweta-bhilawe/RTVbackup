/**
 * File Name:   TitleTerritoryHandler.cls
 * Description: Esta clase controla el orden de ejecución de los automatizmos desencadenados por los registros del objeto Title_Territory__c
 * Copyright:   Konozca
 * @author: alejandra.rocha@konozca.com
 * Modification Log
 * ===============================================================
 * Version    Date        Author           Modification
 * 01         18/11/2019  Daniel Quijada   Creation. Added addMetadataToIngestedTitles call on after update.
 * 02         24/12/2019  Alejandra Rocha  Set audios y subtitulos dependiendo del partner.
 * ===============================================================
 **/
public with sharing class TitleTerritoryHandler {

	public String classname = 'TitleTerritoryHandler';
	public TitleTerritoryHandler(Boolean isExecuting, Integer size) {
	}

	/**
	 * Insert
	 */
	public void OnBeforeInsert(List<Title_Territory__c> newTitles, Map<ID, Title_Territory__c> newTitlesMap) {
		//System.debug(logginglevel.DEBUG, 'Start:TitleTerritoryHandler.OnBeforeInsert');
		
		List <Account> partnersToUpdate = new List <Account>(); 
	    List <Title_Territory__c> titlesToValidateCloneToField = new List <Title_Territory__c>();		
		List<Title_Territory__c> titlesToBeAssignedAudiosOrSubtitles = new List <Title_Territory__c>();
	    
		Map<id, Account> partnersToAssignAudiosOrSubtitlesInfoByID;
		Map<ID, Territory__c> territorios = new  Map<ID, Territory__c>(
			[SELECT ID, Name, Country_language__c, Market_id__c 
			 FROM Territory__c
			]
		);
	
		Set<id> partnersToAssignAudiosOrSubtitles = new Set<id>();

		for(Title_Territory__c tt : newTitles){
			if(tt.Orzon_ID__c!=null){
				tt.ID_Orzon__c=decimal.valueof(tt.Orzon_ID__c);
			}
			if(tt.ID_Orzon__c!=null){
				tt.Orzon_ID__c=string.valueof(tt.ID_Orzon__c);
			}
			//Title Name + Extra
			if(tt.Number_of_extras__c>0 && tt.RecordTypeID == TitleTerritoryHelper.MOVIE_RECORD_TYPE_ID){tt.Name = tt.Name.abbreviate(TitleTerritoryHelper.maxWidth_title_name-TitleTerritoryHelper.subfijo_movie_with_extras.length())+TitleTerritoryHelper.subfijo_movie_with_extras;}
			if(tt.Clone_to__c!=null &&(tt.RecordTypeID == TitleTerritoryHelper.EPISODE_RECORD_TYPE_ID || tt.RecordTypeID == TitleTerritoryHelper.SEASON_RECORD_TYPE_ID)){titlesToValidateCloneToField.add(tt);}
			//No se puede eliminar el campo Territory1__c por que se utiliza para la integración con Orzon, pero ahora es necesario que Territory sea
			//Lookup al Objeto Territory por lo cual se crea el campo Territory__c, y se lleva la información necesaria a Territory1__c.
			if(tt.Territory__c!=null && territorios.containskey(tt.Territory__c)){tt.Territory1__c = territorios.get(tt.Territory__c).Name;
			}else{tt.addError('Territory is missing or Territory ID is invalid.');}
			if(tt.Partner__c!=null){
				//Según el numero de subtitles y de audios del Partner se deben asignar los audios o subtitulos al titulo.
				//System.debug('Title '+tt.Name+':'+tt.Territory1__c);
				//System.debug('Asignar subtitulos según el partner:'+tt.Partner__c);
				titlesToBeAssignedAudiosOrSubtitles.add(tt);
				partnersToAssignAudiosOrSubtitles.add(tt.Partner__c); 
			}else{
				tt.addError ('Partner is missing.');
			}	
			if(tt.AVOD_start_date__c!=null && 
			(tt.Licence_category__c==null || !tt.Licence_category__c.contains('AVOD'))){
				Set<String> current_licence_category = new Set <String> ();
				if(tt.Licence_category__c!=null){current_licence_category.addAll(tt.Licence_category__c.split(';'));}
				current_licence_category.add('AVOD');
				tt.Licence_Category__c =  String.join(new List<String>(current_licence_category),';');
			}	
					
		}

		if(!titlesToValidateCloneToField.isEmpty()){TitleTerritoryHelper.validateCloneToField(titlesToValidateCloneToField);}		
		if(!titlesToBeAssignedAudiosOrSubtitles.isEmpty()){			
			//System.debug('titlesToBeAssignedAudiosOrSubtitles');
			Map<ID, Set<String>> partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID = new Map<ID,Set<String>>();
			Map<ID, Set<String>> partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID = new Map<ID,Set<String>>();
			partnersToAssignAudiosOrSubtitlesInfoByID = new Map<id, Account>(
				[SELECT id, Number_of_subtitles__c, Number_of_audios__c , 
				 Forced_burnt_into_the_picture__c, All_Audios_on_titles__c, All_Subtitles_on_titles__c, Dubbing_only_on_kids__c 
				 FROM Account 
				 WHERE id IN :partnersToAssignAudiosOrSubtitles
				]
			);
			//System.debug('Partners para asignar subtitulos:'+ partnersToAssignAudiosOrSubtitlesInfoByID.size()); 
			for(Account p: partnersToAssignAudiosOrSubtitlesInfoByID.values()){
				if(!partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID.containskey(p.ID)){
					partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID.put(p.ID, new Set<String>());
				}
				if(!partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID.containskey(p.ID)){
					partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID.put(p.ID, new Set<String>());
				}
				if(p.All_Audios_on_titles__c!=null){
					partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID.get(p.ID).addAll(p.All_Audios_on_titles__c.split(';'));
				}
				if(p.All_Subtitles_on_titles__c!=null){
					partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID.get(p.ID).addAll(p.All_Subtitles_on_titles__c.split(';'));
				}
			}   
			
			for(Title_Territory__c tt : titlesToBeAssignedAudiosOrSubtitles){         
				Territory__c territorio = territorios.get(tt.Territory__c);				
				if(territorio.Country_language__c!=null){
					//System.debug('Partner a utilizar '+partnersToAssignAudiosOrSubtitlesInfoByID.get(tt.Partner__c));
					Account partner = partnersToAssignAudiosOrSubtitlesInfoByID.get(tt.Partner__c);
					//International_Title__c global_title = global_titles_to_assign_audios_info_by_ID.get(tt.International_Title__c);
					Set<String> partner_values_on_field_all_Audios_on_titles = partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID.get(tt.Partner__c);	
					Set<String> partner_values_on_field_all_Subtitles_on_titles = partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID.get(tt.Partner__c);
					//System.debug('partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID='+partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID.get(tt.Partner__c));
					//System.debug('partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID='+partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID.get(tt.Partner__c));	

					Set<String> title_values_on_field_Audio = new Set<String>();
					Set<String> title_values_on_field_Subtitles = new Set<String>();

					if (tt.Subtitles__c==null){								
						if (territorio.Country_language__c!='English' && (partner.Number_of_subtitles__c == '1 Subtitle' || tt.VO_market__c==true)){
							tt.Subtitles__c = territorio.Country_language__c;
						}else if (partner.Number_of_subtitles__c == '2 Subtitles'&& territorio.Country_language__c!='English'){							
							tt.Subtitles__c = territorio.Country_language__c+';English';							
						}else if (partner.Number_of_subtitles__c == 'All Subtitles'){							
							partner_values_on_field_all_Subtitles_on_titles.add(territorio.Country_language__c);
							partner_values_on_field_all_Subtitles_on_titles.add('English');
							Set<String> subtitles_to_set = new Set<String>(partner_values_on_field_all_Subtitles_on_titles);
							if(territorio.Country_language__c=='English'){
								subtitles_to_set.remove('English');
							}
							tt.Subtitles__c = String.join(new List<String>(subtitles_to_set),';');
						}
						//System.debug('tt.Subtitles__c='+tt.Subtitles__c);						
					}
															
					if (tt.Audio__c==null){											
						if(partner.Dubbing_only_on_kids__c!=true){
							if (partner.Number_of_audios__c == '1 Audio' || (territorio.Country_language__c=='English' && partner.Number_of_audios__c == '2 Audios') || tt.VO_market__c==true ){
								tt.Audio__c = territorio.Country_language__c;
							}else if (partner.Number_of_audios__c == '2 Audios'){
								tt.Audio__c = territorio.Country_language__c +'; '+'English';
							}else if(partner.Number_of_audios__c == 'All Audios'){
								partner_values_on_field_all_Audios_on_titles.add(territorio.Country_language__c);
								partner_values_on_field_all_Audios_on_titles.add('English');
								tt.Audio__c = String.join(new List<String>(partner_values_on_field_all_Audios_on_titles),';');
							}
						}else{
							if(tt.Need_dubbed_version__c==true && territorio.Country_language__c!='English'){
								tt.Audio__c = territorio.Country_language__c +'; '+'English';
							}else{
								tt.Audio__c = 'English';
							}
						}
						//System.debug('tt.Audio__c='+tt.Audio__c);													
					}
					if(tt.Subtitles__c!=null){				
						title_values_on_field_Subtitles.addAll(tt.Subtitles__c.split(';'));	
					}
					if(tt.Audio__c!=null){				
						title_values_on_field_Audio.addAll(tt.Audio__c.split(';'));	
					}	
					//System.debug('title_values_on_field_Subtitles='+title_values_on_field_Subtitles);
					//System.debug('title_values_on_field_Audio='+title_values_on_field_Audio);

					if(tt.Local_Edition__c==true){
						//System.debug('tt.Local_Edition__c==true');
						title_values_on_field_Subtitles.remove(territorio.Country_language__c);
						title_values_on_field_Audio.remove(territorio.Country_language__c);
						//System.debug('title_values_on_field_Subtitles='+title_values_on_field_Subtitles);
						//System.debug('title_values_on_field_Audio='+title_values_on_field_Audio);					
					}
					
					if(partner.Forced_burnt_into_the_picture__c==true){
						tt.MS_Burnt_forced_subtitles__c = true;
					}
					partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID.get(tt.Partner__c).addAll(title_values_on_field_Subtitles);
					partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID.get(tt.Partner__c).addAll(title_values_on_field_Audio);
					//System.debug('partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID='+partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID.get(tt.Partner__c));
					//System.debug('partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID='+partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID.get(tt.Partner__c));	

				}else{						
					tt.Territory1__c.addError('This Territory don\'t have a Country language assigned');						            
				} 	   
			}
			
			for(ID pId:partnersToAssignAudiosOrSubtitlesInfoByID.keySet()){
				Account p = new Account();
				p.ID = pId;
				p.All_Subtitles_on_titles__c = String.join(new List<String>(partner_values_on_field_all_Subtitles_on_titles_Infos_by_AccountID.get(pId)),';');
				p.All_Audios_on_titles__c =  String.join(new List<String>(partner_values_on_field_all_Audios_on_titles_Infos_by_AccountID.get(pId)),';');
				partnersToUpdate.add(p);
			}
		}
		if(!partnersToUpdate.isEmpty()){Update partnersToUpdate;}
		
		//System.debug(logginglevel.DEBUG, 'End:TitleTerritoryHandler.OnBeforeInsert');
	}
	public void OnAfterInsert(List<Title_Territory__c> newTitles, Map<ID, Title_Territory__c> newTitlesMap) {
		//System.debug('START:: OnAfterInsert');

		Map<String, Title_Territory__c> titlesMHIntVideoInfosByOriginTitle2 = new Map<String, Title_Territory__c>();
		Map<String, Title_Territory__c> titlesMHIntVideoInfosByOriginTitle = new Map<String, Title_Territory__c>();	
		Map<String, Title_Territory__c> titlesWithoutMHIntVideoInfosByOriginTitle2 = new Map<String, Title_Territory__c>();		
		Map<ID,Title_Territory__c> ttitlesToCreateAssetsInfosByID = new Map<ID,Title_Territory__c>();	
		Map<ID, Title_Territory__c> titlesToUpdateInfosByID = new Map<ID, Title_Territory__c>();
		
		Set<ID> globalTitleIDsToRecalculateFilters = new Set<ID>();	
		Set<ID> titlesToRecalculateTitleFilters = new Set<ID>();			
		
		for (Title_Territory__c t:newTitles){
			if(t.International_Title__c!=null  && t.partner_has_global_partner__c){
				ttitlesToCreateAssetsInfosByID.put(t.id, t);
				globalTitleIDsToRecalculateFilters.add(t.International_Title__c);
			}

			if(t.TV_Show_from_Title__c != null){
				titlesToRecalculateTitleFilters.add(t.TV_Show_from_Title__c);
			}

			if (t.MH_IntVideo__c==true && t.Origin_Title2__c!=null){
				titlesMHIntVideoInfosByOriginTitle2.put(t.Origin_Title2__c, t);
				titlesMHIntVideoInfosByOriginTitle.put(t.Original_Title__c, t);
			}else if(t.MH_IntVideo__c!=true && t.Origin_Title2__c!=null){  //Debe Actualizar el registro actual, After insert porque origin_Title2__ es una formula
				titlesWithoutMHIntVideoInfosByOriginTitle2.put(t.Origin_Title2__c, t);
			}
		}

		// Para todos los titles insertados que no tienen marcado MH IntVideo buscamos el title con MH IntVideo que le corresponde.
		if (!titlesWithoutMHIntVideoInfosByOriginTitle2.isEmpty() &&  !titlesMHIntVideoInfosByOriginTitle2.keyset().containsAll(titlesWithoutMHIntVideoInfosByOriginTitle2.keySet())){
			for(Title_Territory__c t: [
				SELECT ID, Origin_Title2__c, TT_with_IntVideo__c
				FROM Title_Territory__c
				WHERE Original_Title__c IN:titlesMHIntVideoInfosByOriginTitle.keySet() AND MH_IntVideo__c = true AND Origin_Title2__c IN:titlesWithoutMHIntVideoInfosByOriginTitle2.keySet()
				])
			{
				if(!titlesMHIntVideoInfosByOriginTitle2.containskey(t.Origin_Title2__c)){
					titlesMHIntVideoInfosByOriginTitle2.put(t.Origin_Title2__c, t);
				}
			}
		}

		//Teniendo los titles que tienen MH IntVideo marcado buscamos los que deberían rellenar el campo TT_with_IntVideo__c
		if(!titlesMHIntVideoInfosByOriginTitle2.isEmpty()){
			List<Title_Territory__c> titlesToSetTTwithIntVideo = new List<Title_Territory__c>(
				[SELECT ID, Origin_Title2__c, TT_with_IntVideo__c 
				FROM Title_Territory__c
				WHERE Original_Title__c IN:titlesMHIntVideoInfosByOriginTitle.keySet() AND MH_IntVideo__c=false AND TT_with_IntVideo__c=null AND Origin_Title2__c IN:titlesMHIntVideoInfosByOriginTitle2.keySet()
				]
			);
			for(Title_Territory__c t:titlesToSetTTwithIntVideo){				
				ID ttMHInyVideo = titlesMHIntVideoInfosByOriginTitle2.get(t.Origin_Title2__c).ID;				
				if(titlesToUpdateInfosByID.get(t.ID)!=null){
					titlesToUpdateInfosByID.get(t.ID).TT_with_IntVideo__c = ttMHInyVideo;
				}else{
					t.TT_with_IntVideo__c = ttMHInyVideo;
					titlesToUpdateInfosByID.put(t.ID,t);
				}
			}			
		}

		if(!titlesToUpdateInfosByID.isEmpty()){
			update titlesToUpdateInfosByID.values();
		}


		//System.debug(logginglevel.DEBUG, 'Start:TitleTerritoryHandler.OnAfterInsert');
		if(globalTitleIDsToRecalculateFilters.size() > 0){
			TitleTerritoryHelper.recalculateGlobalTitleFilters(globalTitleIDsToRecalculateFilters);
		}
		if(titlesToRecalculateTitleFilters.size() > 0){
			TitleTerritoryHelper.recalculateTitleFilters(titlesToRecalculateTitleFilters);
		}

		

		if(!Test.isRunningTest() && !System.isFuture() && !System.isBatch() && !ttitlesToCreateAssetsInfosByID.isEmpty()){
			BatchCreateAssetDependingOnTitle bc = new BatchCreateAssetDependingOnTitle(ttitlesToCreateAssetsInfosByID);
			Database.executeBatch(bc, 20);
		}
	    //System.debug(logginglevel.DEBUG, 'End:TitleTerritoryHandler.OnAfterInsert');
	}

	public void OnBeforeUpdate (List<Title_Territory__c> oldTitles, List<Title_Territory__c> newTitles, 
		Map<ID, Title_Territory__c> oldTitlesMap, Map<ID, Title_Territory__c> newTitlesMap){
        //System.debug(logginglevel.DEBUG, 'Start:TitleTerritoryHandler.OnBeforeUpdate');
		List <Title_Territory__c> titlesToValidateCloneToField = new List <Title_Territory__c>();
		List <Title_Territory__c> titles_to_Update_Asset_Formulas = new List <Title_Territory__c>();
		List <Title_Territory__c> titles_to_validate_asset_qcerror = new List <Title_Territory__c>();
		List <Title_Territory__c> titles_with_international_title_updated = new List <Title_Territory__c>();

        for (Title_Territory__c tt: newTitles){
			Title_Territory__c t_old = oldTitlesMap.get(tt.ID);
			//Title Name + Extra
			if(tt.Orzon_ID__c!=null && t_old.Orzon_ID__c!=tt.Orzon_ID__c){
				tt.ID_Orzon__c=decimal.valueof(tt.Orzon_ID__c);
			}
			if(tt.ID_Orzon__c!=null && t_old.ID_Orzon__c!=tt.ID_Orzon__c){
				tt.Orzon_ID__c=string.valueof(tt.ID_Orzon__c);
			}
			if(tt.Number_of_extras__c>0 && tt.RecordTypeID == TitleTerritoryHelper.MOVIE_RECORD_TYPE_ID){				
				if(!tt.Name.contains(TitleTerritoryHelper.subfijo_movie_with_extras))
				tt.Name = tt.Name.abbreviate(TitleTerritoryHelper.maxWidth_title_name-TitleTerritoryHelper.subfijo_movie_with_extras.length())+TitleTerritoryHelper.subfijo_movie_with_extras;
			}
			Title_Territory__c oldTitle = oldTitlesMap.get(tt.ID);
            if(tt.Clone_to__c!=oldTitle.Clone_to__c &&(tt.RecordTypeID == TitleTerritoryHelper.EPISODE_RECORD_TYPE_ID || tt.RecordTypeID == TitleTerritoryHelper.SEASON_RECORD_TYPE_ID)){
                titlesToValidateCloneToField.add(tt);
			}
			
			if(tt.Update_Asset_Formulas__c==true){
				titles_to_Update_Asset_Formulas.add(tt);
				tt.Update_Asset_Formulas__c=false;
			}

			if(tt.AVOD_start_date__c!=null && 
			(tt.Licence_category__c==null || !tt.Licence_category__c.contains('AVOD'))){
				Set<String> current_licence_category = new Set <String> ();
				if(tt.Licence_category__c!=null){
					current_licence_category.addAll(tt.Licence_category__c.split(';'));
				}
				current_licence_category.add('AVOD');
				tt.Licence_Category__c =  String.join(new List<String>(current_licence_category),';');
			}

			if(tt.QCF_Finish_Date__c!=null || tt.QC_passed__c!=null || tt.UHD_QC_passed__c!=null){
				titles_to_validate_asset_qcerror.add(tt);
			}

			if(tt.International_title__c!=t_old.International_Title__c && tt.International_title__c!=null){
				titles_with_international_title_updated.add(tt);
			}
        }

        if(!titlesToValidateCloneToField.isEmpty()){
            TitleTerritoryHelper.validateCloneToField(titlesToValidateCloneToField);
		}
		if(!titles_to_Update_Asset_Formulas.isEmpty()){
			TitleTerritoryHelper.setAssetFormulas(titles_to_Update_Asset_Formulas);
		}
		if(!titles_to_validate_asset_qcerror.isEmpty()){
			TitleTerritoryHelper.validateAssetQCError(titles_to_validate_asset_qcerror);
		}
		if(!titles_with_international_title_updated.isEmpty()){
			Map<ID, International_Title__c> global_titles = TitleTerritoryHelper.getGlobalTitlesFromTitles(titles_with_international_title_updated);
			TitleTerritoryHelper.setTagsFromGlobalTitle( titles_with_international_title_updated, global_titles);
		}
        //System.debug(logginglevel.DEBUG, 'End:TitleTerritoryHandler.OnBeforeUpdate');
	}
	
	public void OnAfterUpdate(List<Title_Territory__c> oldTitles, List<Title_Territory__c> newTitles, 
							Map<ID, Title_Territory__c> oldTitlesMap, Map<ID, Title_Territory__c> newTitlesMap) {
		//System.debug(logginglevel.DEBUG, 'Start:TitleTerritoryHandler.OnAfterUpdate');
		Map<ID,Title_Territory__c> ttitlesToCreateAssetsInfosByID = new Map<ID,Title_Territory__c>();
		Map<ID,Title_Territory__c> oldTitlesToCreateAssetsInfosByID = new Map<ID,Title_Territory__c>();		
		Map<ID, Account> partnersToUpdateTitleFormulasInfosById = new Map <ID, Account> ();
		Map<ID, Set<String>>  titles_to_delete_audioRelationship = new Map<ID, Set<String>> ();
		Map<ID, Set<String>>  titles_to_delete_subtitlesRelationship = new Map<ID, Set<String>> ();
		Map<String, Title_Territory__c> titlesMHIntVideoInfosByOriginTitle2 = new Map<String, Title_Territory__c>();
		Map<String, Title_Territory__c> titlesMHIntVideoInfosByOriginTitle = new Map<String, Title_Territory__c>();		
		Map<ID, Title_Territory__c> titlesToUpdateInfosByID = new Map<ID, Title_Territory__c>();
		
		Map<ID, ID> map_title_lastfilter = new Map<ID, ID>();

		List <Title_Territory__c> titles_with_changed_QCF_Finish_Date = new List <Title_Territory__c>();
		List<Relationship_Asset_Title__c> relationshipAssetTitle_to_delete = new List<Relationship_Asset_Title__c>();
							
		Set<Title_Territory__c> titles_to_update_fields_on_childs = new Set<Title_Territory__c>();
		Set<ID> titles_to_send_childs_to_clone_in_orzon = new Set<ID>();	
		Set<ID> globalTitleIDsToRecalculateFilters = new Set<ID>();	
		Set<ID> titlesToRecalculateTitleFilters = new Set<ID>();
		Set<ID> titlestobecloned = new Set<ID>();		
		Set<ID> titles_on_sale = new Set<ID>();
		Set<ID> parentsToRecalculateRollUps = new Set<ID>();

		Map<ID, Title_Territory__c> titleswithformulas = new Map<Id,Title_Territory__c>([
			SELECT ID, Progress__c
			FROM Title_Territory__c
			WHERE ID IN: newTitles
		]);

		for (Title_Territory__c t:newTitles){
			Title_Territory__c t_old = oldTitlesMap.get(t.id);
			String recordtype = TitleTerritoryHelper.title_record_type_infos_by_ID.get(t.RecordTypeID).getDeveloperName();

			if(t.Progress_completado_por_primera_vez__c!=true && titleswithformulas.get(t.Id).Progress__c==100){
				if(!titlesToUpdateInfosByID.containskey(t.id)){
					titlesToUpdateInfosByID.put(t.ID,new Title_Territory__c(ID=t.ID));
				}
				titlesToUpdateInfosByID.get(t.ID).Progress_completado_por_primera_vez__c = true;
				if(t.Season_from_Title__c!=null) parentsToRecalculateRollUps.add(t.Season_from_Title__c);
				if(t.TV_Show_from_Title__c!=null) parentsToRecalculateRollUps.add(t.TV_Show_from_Title__c);
			}
			if(( t.recordtypeid==TitleTerritoryHelper.TV_SHOW_RECORD_TYPE_ID || t.recordtypeid==TitleTerritoryHelper.SEASON_RECORD_TYPE_ID) 
				&& (t.Proposed_clone_to__c!=t_old.Proposed_clone_to__c || 
					t.Channels__c!=t_old.Channels__c ||
					t.AVOD_start_date__c!=t_old.AVOD_start_date__c ||
					t.AVOD_end_date__c!=t_old.AVOD_end_date__c ||
					t.avod_programming_start_date__c!=t_old.avod_programming_start_date__c ||
					t.Clone_to__c!=t_old.Clone_to__c)
			){
				titles_to_update_fields_on_childs.add(t);
			}
			if (t.MH_IntVideo__c!=t_old.MH_IntVideo__c && t.MH_IntVideo__c==true && t.Origin_Title2__c!=null){
				//System.debug('Se ha marcado MH IntVideo');
				titlesMHIntVideoInfosByOriginTitle2.put(t.Origin_Title2__c.toLowercase(), t);
				titlesMHIntVideoInfosByOriginTitle.put(t.Original_Title__c, t);
			}

			if((t.Audio__c!=t_old.Audio__c)){
				Set<String> currentAudios = new Set<String>();
				Set<String> oldAudios = new Set<String>();
				if(t.Audio__c!=null) currentAudios.addAll(t.Audio__c.split(';'));				
				if(t_old.Audio__c!=null) oldAudios.addAll(t_old.Audio__c.split(';'));				
				oldAudios.removeAll(currentAudios);
				//System.debug('AUDIOS A ELIMINAR::'+oldAudios);
				titles_to_delete_audioRelationship.put(t.ID,oldAudios);

				if(!partnersToUpdateTitleFormulasInfosById.containskey(t.Partner__c)){
					partnersToUpdateTitleFormulasInfosById.put(t.Partner__c, new Account(ID=t.Partner__c));
				}
				partnersToUpdateTitleFormulasInfosById.get(t.Partner__c).Update_All_Title_Audios__c=true;

			}
			if((t.Subtitles__c!=t_old.Subtitles__c) ){
				Set<String> currentSubtitles = new Set<String>();
				Set<String> oldSubtitles = new Set<String>();
				if(t.Subtitles__c!=null) currentSubtitles.addAll(t.Subtitles__c.split(';'));				
				if(t_old.Subtitles__c!=null) oldSubtitles.addAll(t_old.Subtitles__c.split(';'));				
				oldSubtitles.removeAll(currentSubtitles);
				titles_to_delete_subtitlesRelationship.put(t.ID,oldSubtitles);


				if(!partnersToUpdateTitleFormulasInfosById.containskey(t.Partner__c)){
					partnersToUpdateTitleFormulasInfosById.put(t.Partner__c, new Account(ID=t.Partner__c));
				}
				partnersToUpdateTitleFormulasInfosById.get(t.Partner__c).Update_All_Title_Subtitles__c=true;				
			}
			if(t.International_title__c!=null  && t.partner_has_global_partner__c && t.create_assets__c==true &&
				(
					(t.International_title__c!=t_old.International_title__c && t_old.International_title__c==null ) || 
					(t.Audio__c!=t_old.Audio__c) || t.Subtitles__c!=t_old.Subtitles__c || t.Local_Edition__c!=t_old.Local_Edition__c ||
					t.Quality1__c!=t_old.Quality1__c || t.TV_Plus__c!=t_old.TV_Plus__c || t.create_assets__c!=t_old.create_assets__c
				)
				){
				ttitlesToCreateAssetsInfosByID.put(t.id, t);
				oldTitlesToCreateAssetsInfosByID.put(t.id, oldTitlesMap.get(t.id));
			}
			if(t.QCF_Finish_Date__c!=t_old.QCF_Finish_Date__c){
				titles_with_changed_QCF_Finish_Date.add(t);
			}
			if(t.International_title__c != t_old.International_title__c){
				if(t.International_title__c != null) globalTitleIDsToRecalculateFilters.add(t.International_title__c);
			}
			if(t.TV_Show_from_Title__c != t_old.TV_Show_from_Title__c){
				if(t.TV_Show_from_Title__c != null) titlesToRecalculateTitleFilters.add(t.TV_Show_from_Title__c);
			}
			if(t.Last_Filter__c!=t_old.Last_Filter__c && t.Last_Filter__c!=null){
				map_title_lastfilter.put(t.ID, t.Last_Filter__c);
			}
			if(t.State__c!=t_old.State__c && (t.State__c == 'on_sale' || t_old.State__c == 'on_sale')){
				titles_on_sale.add(t.ID);
			}
			//Send to clone in SF
			if(t.Ingest_Error__c==NULL && t.Clone_to__c != null  && t.Title_redirect_to_clone1__c == true && t.Clone_to_and_Cloned_to_are_equals__c==false){
				//System.debug('Añadido para clonación '+t.ID);
				titlestobecloned.add(t.ID);
			}
			//Send to clone in Orzon Childrens
			if(t.Original_Cloned_Title__c!=null && t.Orzon_ID__c!=null && t_old.Orzon_ID__c==null && (t.recordtypeid== TitleTerritoryHelper.TV_SHOW_RECORD_TYPE_ID || t.recordtypeid==TitleTerritoryHelper.SEASON_RECORD_TYPE_ID || t.recordtypeid==TitleTerritoryHelper.MOVIE_RECORD_TYPE_ID)){
				titles_to_send_childs_to_clone_in_orzon.add(t.Original_Cloned_Title__c);
			}
		}

		if(!titlesMHIntVideoInfosByOriginTitle2.isEmpty()){
			List<Title_Territory__c> titlesToSetTTwithIntVideo = new List<Title_Territory__c>(
				[SELECT ID, Origin_Title2__c 
				FROM Title_Territory__c
				WHERE Original_Title__c IN:titlesMHIntVideoInfosByOriginTitle.keySet() AND MH_IntVideo__c=false AND TT_with_IntVideo__c=null AND Origin_Title2__c IN:titlesMHIntVideoInfosByOriginTitle2.keySet()
				]
			);
			//System.debug('titlesToSetTTwithIntVideo: '+titlesToSetTTwithIntVideo.size());
			for(Title_Territory__c t:titlesToSetTTwithIntVideo){
				ID ttMHInyVideo = titlesMHIntVideoInfosByOriginTitle2.get(t.Origin_Title2__c.toLowercase()).ID;				
				if(titlesToUpdateInfosByID.get(t.ID)!=null){
					//System.debug('En titlesToUpdateInfosByID');
					titlesToUpdateInfosByID.get(t.ID).TT_with_IntVideo__c = ttMHInyVideo;
				}else{	
					//System.debug('No En titlesToUpdateInfosByID');	
					t.TT_with_IntVideo__c = ttMHInyVideo;			
					titlesToUpdateInfosByID.put(t.ID,t);
				}
			}			
		}

		if(!parentsToRecalculateRollUps.isEmpty()){
			List<Title_Territory__c> parents = new List<Title_Territory__c>([
				SELECT ID, (select id from Title__r where Progress__c=100), (select id from Title1__r where Progress__c=100) 
				FROM Title_Territory__c
				WHERE ID IN: parentsToRecalculateRollUps
			]);

			for(Title_Territory__c t: parents){
				if(!titlesToUpdateInfosByID.containskey(t.id)){
					titlesToUpdateInfosByID.put(t.ID,new Title_Territory__C(ID = t.ID));
				}
				titlesToUpdateInfosByID.get(t.ID).NEC__c = t.Title__r.size();
				titlesToUpdateInfosByID.get(t.ID).NSC__c = t.Title1__r.size();
			}
		}
		if(!titles_to_update_fields_on_childs.isEmpty()){
			//Title1__r hijos de tv show Title__r hijos de Season
			List<Title_Territory__c> TileWithchildren = new List<Title_Territory__c>(
				[SELECT ID, Proposed_clone_to__c, Channels__c, AVOD_start_date__c, AVOD_end_date__c, avod_programming_start_date__c, Clone_to__c, 
					(SELECT id, Proposed_clone_to__c, Channels__c, AVOD_start_date__c, AVOD_end_date__c, avod_programming_start_date__c, Clone_to__c FROM Title1__r WHERE Season_from_Title__c = null), 
					(SELECT id, Proposed_clone_to__c, Channels__c, AVOD_start_date__c, AVOD_end_date__c, avod_programming_start_date__c, Clone_to__c FROM Title__r)  
				FROM Title_Territory__c 
				WHERE id in :titles_to_update_fields_on_childs]);
			for(Title_Territory__c t: TileWithchildren){
				for(Title_Territory__c tvshowChild: t.Title1__r){
					if(tvshowChild.Channels__c != t.Channels__c
					|| tvshowChild.AVOD_start_date__c != t.AVOD_start_date__c 
					|| tvshowChild.AVOD_end_date__c !=t.AVOD_end_date__c
					|| tvshowChild.avod_programming_start_date__c != t.avod_programming_start_date__c
					|| tvshowChild.Clone_to__c != t.Clone_to__c
                    || tvshowChild.Proposed_clone_to__c !=  t.Proposed_clone_to__c){
						if(!titlesToUpdateInfosByID.containskey(tvshowChild.id)){
							titlesToUpdateInfosByID.put(tvshowChild.ID,tvshowChild);
						}
						titlesToUpdateInfosByID.get(tvshowChild.ID).Proposed_clone_to__c = t.Proposed_clone_to__c;
						titlesToUpdateInfosByID.get(tvshowChild.ID).Channels__c = t.Channels__c;
						titlesToUpdateInfosByID.get(tvshowChild.ID).AVOD_start_date__c = t.AVOD_start_date__c ;
						titlesToUpdateInfosByID.get(tvshowChild.ID).AVOD_end_date__c = t.AVOD_end_date__c;
						titlesToUpdateInfosByID.get(tvshowChild.ID).avod_programming_start_date__c = t.avod_programming_start_date__c;
						titlesToUpdateInfosByID.get(tvshowChild.ID).Clone_to__c = t.Clone_to__c;
					}
				}

				for(Title_Territory__c seasonChild: t.Title__r){
					if(seasonChild.Channels__c != t.Channels__c
					|| seasonChild.AVOD_start_date__c != t.AVOD_start_date__c 
					|| seasonChild.AVOD_end_date__c !=t.AVOD_end_date__c
					|| seasonChild.avod_programming_start_date__c != t.avod_programming_start_date__c
					|| seasonChild.Clone_to__c != t.Clone_to__c
                    || seasonChild.Proposed_clone_to__c !=  t.Proposed_clone_to__c){
						if(!titlesToUpdateInfosByID.containskey(seasonChild.id)){
							titlesToUpdateInfosByID.put(seasonChild.ID,seasonChild);
						}
						titlesToUpdateInfosByID.get(seasonChild.ID).Proposed_clone_to__c = t.Proposed_clone_to__c;
						titlesToUpdateInfosByID.get(seasonChild.ID).Channels__c = t.Channels__c;
						titlesToUpdateInfosByID.get(seasonChild.ID).AVOD_start_date__c = t.AVOD_start_date__c ;
						titlesToUpdateInfosByID.get(seasonChild.ID).AVOD_end_date__c = t.AVOD_end_date__c;
						titlesToUpdateInfosByID.get(seasonChild.ID).avod_programming_start_date__c = t.avod_programming_start_date__c;
						titlesToUpdateInfosByID.get(seasonChild.ID).Clone_to__c = t.Clone_to__c;
					}
				}
			}
		}
		
		if(!titles_to_delete_audioRelationship.isEmpty()){
			relationshipAssetTitle_to_delete.addAll(TitleTerritoryHelper.getSpecificAudioRelationshipFromTitles(titles_to_delete_audioRelationship));
		}

		if(!titles_to_delete_subtitlesRelationship.isEmpty()){
			relationshipAssetTitle_to_delete.addAll(TitleTerritoryHelper.getSpecificSubtitleRelationshipFromTitles(titles_to_delete_subtitlesRelationship));
		}

		//Update title territory		
		if(!titlesToUpdateInfosByID.isEmpty()){
			//System.debug('titlesToUpdateInfosByID '+titlesToUpdateInfosByID.size());
			if(!Test.isRunningTest() && !System.isFuture() && !System.isBatch() && titlesToUpdateInfosByID.size()>1){
				GeneralBatch b = new GeneralBatch(titlesToUpdateInfosByID.values(), 2);
				Id batchJobId = Database.executeBatch(b, 1);
			}else{
				update titlesToUpdateInfosByID.values();
			}
		}
                                
		//Update accounts
		if(!partnersToUpdateTitleFormulasInfosById.isEmpty()){			
			update partnersToUpdateTitleFormulasInfosById.values();			
		}	
		
		//Update Filter Global Title
		if(globalTitleIDsToRecalculateFilters.size() > 0){
			TitleTerritoryHelper.recalculateGlobalTitleFilters(globalTitleIDsToRecalculateFilters);
		}

		//Insert Filter Title
		if(!map_title_lastfilter.isEmpty()){
			List<Filter_Title__c> filter = new List<Filter_Title__c>();
			filter.addAll(TitleTerritoryHelper.createFilterFromLastFilterField(map_title_lastfilter));
			LogsHelper.processSaveResults(filter, Database.insert(filter, false), 'Insert Filter Relation From Last Filter', classname);
		}

		//Update Filter Title
		if(titlesToRecalculateTitleFilters.size() > 0){
			TitleTerritoryHelper.recalculateTitleFilters(titlesToRecalculateTitleFilters);
		}

		//Update assets - recalcular on sale territorios en Assets
		if(!titles_on_sale.isEmpty()){
			List<Asset_Title__c> assets_to_update = new List<Asset_Title__c>();
			for(AggregateResult a: [
				SELECT count(id), Asset_Title__c 
				FROM Relationship_Asset_Title__c 
				WHERE Title__c IN: titles_on_sale 
				GROUP BY Asset_Title__c 
				HAVING count(id) > 0
			]){
				assets_to_update.add(new Asset_Title__c(ID=(ID)a.get('Asset_Title__c')));
			}
			if(!assets_to_update.isEmpty()){
				LogsHelper.processSaveResults(assets_to_update, Database.update(assets_to_update), 'send to recaulculate on sale territories', classname);
			}			
		}

		//Eliminar relaciones title asset
		if(!relationshipAssetTitle_to_delete.isEmpty()){
			delete relationshipAssetTitle_to_delete;
		}

		//Batch Clonar en Orzon
		if(!titles_to_send_childs_to_clone_in_orzon.isEmpty()){
			List<Title_Territory__c> titles_to_send_to_clone_in_orzon = new List<Title_Territory__c>([
				SELECT ID 
				FROM Title_Territory__c
				WHERE  (TV_Show_from_Title__c IN: titles_to_send_childs_to_clone_in_orzon AND RecordTypeID =: TitleTerritoryHelper.SEASON_RECORD_TYPE_ID) 
				OR (Season_from_Title__c IN: titles_to_send_childs_to_clone_in_orzon AND RecordTypeid =: TitleTerritoryHelper.EPISODE_RECORD_TYPE_ID)
				OR (Parent_Title__c IN: titles_to_send_childs_to_clone_in_orzon)
			]);
			if(!titles_to_send_to_clone_in_orzon.isEmpty() ){
				ScheduledClone.clon_in_orzon(titles_to_send_to_clone_in_orzon);			
			}
		}

		//Batch clonar en Saleforce
		if(!titlestobecloned.isEmpty() && !System.isFuture() && !System.isBatch()){
			BatchCloneSF bcsf = new BatchCloneSF(titlestobecloned, 1);
            Database.executeBatch(bcsf, 1);
		}

		//Batch actualizar qcf finish date de assets		
		if(!System.isFuture() && !System.isBatch() && !titles_with_changed_QCF_Finish_Date.isEmpty()){
			//UPDATE
			GeneralBatch gb = new GeneralBatch (TitleTerritoryHelper.getAssetsToUpdateQCFFinishDate(titles_with_changed_QCF_Finish_Date), 2);
			Database.executeBatch(gb);						
		}

		//Batch crear assets 
		if(!System.isFuture() && !System.isBatch() && !ttitlesToCreateAssetsInfosByID.isEmpty()){
			BatchCreateAssetDependingOnTitle bc = new BatchCreateAssetDependingOnTitle(ttitlesToCreateAssetsInfosByID);
			Database.executeBatch(bc, 20);
		}
	}

	/**
	 * Delete
	 */
	// public void OnBeforeDelete(List<Title_Territory__c> oldTitles, Map<ID, Title_Territory__c> oldTitlesMap) {
	//     //System.debug(logginglevel.DEBUG, 'Start:TitleTerritoryHandler.OnBeforeDelete');
	//     //System.debug(logginglevel.DEBUG, 'End:TitleTerritoryHandler.OnBeforeDelete');
	// }

	public void OnAfterDelete(List<Title_Territory__c> oldTitles, Map<ID, Title_Territory__c> oldTitlesMap) {
	    //System.debug(logginglevel.DEBUG, 'Start:TitleTerritoryHandler.OnAfterDelete');
		List<Title_Territory__c> titles_to_delete_externalkey = new List<Title_Territory__c>();
		for(Title_Territory__c t: oldTitles){
			if(t.Orzon_ID__c!=null){
				titles_to_delete_externalkey.add(t);
			}
		}

		if(!titles_to_delete_externalkey.isEmpty()){
			BatchDeleteExternalKeyFromTitle batch_delete_externalkey = new BatchDeleteExternalKeyFromTitle(titles_to_delete_externalkey);
			Database.executeBatch(batch_delete_externalkey, (Integer)BatchDeleteExternalKeyFromTitleSettings__c.getOrgDefaults().scope_size__c);
		}
	    //System.debug(logginglevel.DEBUG, 'End:TitleTerritoryHandler.OnAfterDelete');
	}
	// public void OnUndelete(List<Title_Territory__c> newTitles, Map<ID, Title_Territory__c> newTitlesMap) {
	//     //System.debug(logginglevel.DEBUG, 'Start:TitleTerritoryHandler.OnUndelete');
	//     //System.debug(logginglevel.DEBUG, 'End:TitleTerritoryHandler.OnUndelete');
	// }
}