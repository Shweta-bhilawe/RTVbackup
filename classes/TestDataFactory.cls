/**
 * @description       : 
 * @author            : alejandra.rocha@konozca.com
 * @group             : 
 * @last modified on  : 11-17-2021
 * @last modified by  : alejandra.rocha@konozca.com
 * Modifications Log 
 * Ver   Date         Author                        Modification
 * 1.0   08-25-2020   alejandra.rocha@konozca.com   Initial Version
**/
@isTest
public class TestDataFactory {

	

	/*GET - Instancia pero no inserta, CREATE - Intancia e Inserta*/
    public static Global_Tier__c getGlobalTier(String name, String qualities, ID deal, String territories){
    	Global_Tier__c tier = new Global_Tier__c ();
    	tier.Name = name;
    	tier.Qualities__c = qualities;
    	tier.Deal__c = deal;
    	tier.territories__c = territories;
    	return tier;
    }
	public static Orzon_Connection__c createOrzonConnection(){
		return new Orzon_Connection__c (Host__c='Hosttest', isCurrent__c=true,TOKEN__c='test');
	}

	public static Email__c createCustomEmail(){
		return new Email__c (admin__c='email@test.com');
	}

	public static Title_Territory__c getTVShowTitle(ID partner, ID last_deal, ID territory){		
		Title_Territory__c title = new Title_Territory__c ();
		title.Name = 'Title test TV Show Title '+Math.random();
		title.Partner__c = partner;
		//title.Orzon_Title__c = title.Name;
		title.RecordTypeId = Schema.SObjectType.Title_Territory__c.getRecordTypeInfosByName().get('TV Show Title').getRecordTypeId();
		title.Deal__c = last_deal;
		title.Territory__c = territory;
		title.Theatrical_release_year__c = '1993';
		return title;
	}

	public static Title_Territory__c getEpisodeTitle(ID partner, ID last_deal, ID season, Integer episodeNumber, ID territory){		
		Title_Territory__c title = new Title_Territory__c ();
		title.Name = 'Title test Episode Title '+Math.random();
		title.Partner__c = partner;
		//title.Orzon_Title__c = title.Name;
		title.RecordTypeId = Schema.SObjectType.Title_Territory__c.getRecordTypeInfosByName().get('Episode Title').getRecordTypeId();
		title.Season_from_title__c = season;		
		title.Episode_Number1__c = episodeNumber;
		title.Deal__c = last_deal;
		title.Territory__c = territory;
		title.Theatrical_release_year__c = '1993';
		return title;
	}

	public static Title_Territory__c getMovieTitle(ID partner, ID last_deal, ID territory){		
		Title_Territory__c title = new Title_Territory__c ();
		title.Name = 'Title test Movie Title '+Math.random();
		title.Partner__c = partner;
		//title.Orzon_Title__c = title.Name;
		title.RecordTypeId = Schema.SObjectType.Title_Territory__c.getRecordTypeInfosByName().get('Movie Title').getRecordTypeId();
		title.Deal__c = last_deal;
		title.Territory__c = territory;
		title.Theatrical_release_year__c = '1993';
		return title;
	}

	public static Title_Territory__c getSeasonTitle(ID partner, ID last_deal, ID tv_Show_from_Title, Integer seasonNumber, Integer numberOfEpisodes, ID territory){
		Title_Territory__c title = new Title_Territory__c ();
		title.Name = 'Title test Season Title '+Math.random();
		title.Partner__c = partner;
		//title.Orzon_Title__c = title.Name;
		title.RecordTypeId = Schema.SObjectType.Title_Territory__c.getRecordTypeInfosByName().get('Season Title').getRecordTypeId();
		title.TV_Show_from_Title__c = tv_Show_from_Title;
		title.Season_Number1__c = seasonNumber;
		title.Number_of_episodes__c = numberOfEpisodes;
		title.Deal__c = last_deal;
		title.Territory__c =territory;
		title.Theatrical_release_year__c = '1993';
		return title;
	}

	public static Title_Territory__c getExtraTitle(ID partner, ID last_deal,ID parentTitle, ID territory ){
		Title_Territory__c title = new Title_Territory__c ();
		title.Name = 'Title test Extra Title '+Math.random();
		title.Partner__c = partner;
		//title.Orzon_Title__c = title.Name;
		title.RecordTypeId = Schema.SObjectType.Title_Territory__c.getRecordTypeInfosByName().get('Extra Title').getRecordTypeId();
		title.Parent_Title__c = parentTitle;
		title.Deal__c = last_deal;
		title.Territory__c = territory;
		title.Theatrical_release_year__c = '1993';
		return title;
	}

	public static Title_Territory__c setFielsToTitle(Title_Territory__c title, Map<String,Object> fieldsMap){
		Set <String> fieldsToAdd = fieldsMap.keySet();
		for (String field:fieldsToAdd){
			title.put(field, fieldsMap.get(field));
		}		
		return title;
	}

	public static List<Title_Territory__c> createTitles (Integer numTitles, ID partner, String recordType, Map<String,Object> fieldsMap){
		List<Title_Territory__c> titles = createTitles (numTitles, partner, recordType);
		for(Title_Territory__c title: titles){
			setFielsToTitle(title, fieldsMap);
		}	
		return titles;
	} 

	public static List<Title_Territory__c> createTitles (Integer numTitles, ID partner, String recordType){
		List <Territory__c> territorios  = new List <Territory__c> ();
		territorios.addAll([SELECT id FROM Territory__c]);
		if (territorios.isEmpty()){territorios.addAll(createTerritories());}
		//System.debug('SyncExternalKeys::createTitles::');
		Title_Territory__c title = new Title_Territory__c ();
		ID territorio = [SELECT id FROM Territory__c WHERE Name = 'Spain'].ID;
		Contact contact = createContact(partner, 'Sales');	

		/*List <Deal__c> deals = new List<Deal__c>([SELECT ID FROM Deal__c]);
		if(deals.isEmpty()) {
			//System.debug('Deals isEmpty');
			deals.add(createDeal(partner, contact.ID));			
		}
		Deal__c last_deal = null;*/
		List<Title_Territory__c> titles = new List <Title_Territory__c> ();
		if(recordType == 'all'){			
			titles.addAll(createTitles (1, partner, 'Movie'));
			titles.addAll(createTitles (1, partner, 'TVShow'));
			titles.addAll(createTitles (1, partner, 'Season'));
			titles.addAll(createTitles (1, partner, 'Episode'));
			titles.addAll(createTitles (1, partner, 'Extra'));
		}else if (recordType == 'Movie'){
			//System.debug('SyncExternalKeys::createTitles::Movie');
			for (Integer i=0; i<numTitles; i++){
				title = getMovieTitle(partner, null, territorio);
				title.Name+=i;
				titles.add(title);
			}
		}else if(recordType =='TVShow'){
			//System.debug('SyncExternalKeys::createTitles::TVShow');
			for (Integer i = 0; i<numTitles; i++){
				title = getTVShowTitle(partner, null, territorio);
				title.Name+=i;
				titles.add(title);
			}
		}else if(recordType =='Season'){
			//System.debug('SyncExternalKeys::createTitles::Season');
			ID recordTypeTVShowID = Schema.SObjectType.Title_Territory__c.getRecordTypeInfosByName().get('TV Show Title').getRecordTypeId();
			List<Title_Territory__c> titlesTVShow = new List<Title_Territory__c>(
				[SELECT ID, Orzon_ID__c, ID_Orzon__c FROM Title_Territory__c WHERE RecordTypeId = :recordTypeTVShowID]
			);
			if (titlesTVShow.isEmpty()){
				titlesTVShow = createTitles (1, partner, 'TVShow');
				insert titlesTVShow;
			}

			if(titlesTVShow.get(0).Orzon_ID__c == null||titlesTVShow.get(0).ID_Orzon__c == null){
				titlesTVShow.get(0).Orzon_ID__c = '3333';
				titlesTVShow.get(0).ID_Orzon__c = 3333;
				titlesTVShow.get(0).Approved_month__c = Date.today();
				update titlesTVShow.get(0);
			}
			
			for (Integer i = 0; i<numTitles; i++){
				title = getSeasonTitle(partner,null, titlesTVShow.get(0).ID,10,10, territorio);
				title.Name+=i;
				titles.add(title);				
			}
		}else if(recordType =='Episode'){
			//System.debug('SyncExternalKeys::createTitles::Episode');
			List<Title_Territory__c> titlesSeason = new List<Title_Territory__c>();
			ID recordTypeSeasonID = Schema.SObjectType.Title_Territory__c.getRecordTypeInfosByName().get('Season Title').getRecordTypeId();
			
			titlesSeason = [SELECT ID, Orzon_ID__c, ID_Orzon__c, Season_Number1__c FROM Title_Territory__c WHERE RecordTypeId = :recordTypeSeasonID];
			if(titlesSeason.isEmpty()){				
				titlesSeason = createTitles (1, partner, 'Season');				
				insert titlesSeason;
			}
			for (Integer i = 0; i<numTitles; i++){
				title = getEpisodeTitle(partner, null, titlesSeason.get(0).ID ,i, territorio);
				title.Name+=i;
				title.Season_Number1__c = titlesSeason.get(0).Season_Number1__c;
				titles.add(title);				
			}
		}else if(recordType =='Extra'){
			//System.debug('SyncExternalKeys::createTitles::Extra');
			ID recordTypeMovieID = Schema.SObjectType.Title_Territory__c.getRecordTypeInfosByName().get('Movie Title').getRecordTypeId();
			ID recordTypeSeasonID = Schema.SObjectType.Title_Territory__c.getRecordTypeInfosByName().get('Season Title').getRecordTypeId();
			
			List<Title_Territory__c> titlesMovies = new List<Title_Territory__c>();
			titlesMovies = [SELECT ID, Orzon_ID__c, ID_Orzon__c FROM Title_Territory__c WHERE RecordTypeId = :recordTypeMovieID];
			List<Title_Territory__c> titlesSeason = new List<Title_Territory__c>();
			titlesSeason = [SELECT ID, Orzon_ID__c, ID_Orzon__c FROM Title_Territory__c WHERE RecordTypeId = :recordTypeSeasonID];
			if(titlesMovies.isEmpty()){
				titlesMovies = createTitles (1, partner, 'Movie');				
				insert titlesMovies;
			}
			if(titlesSeason.isEmpty()){				
				titlesSeason = createTitles (1, partner, 'Season');				
				insert titlesSeason;
			}
			if(titlesMovies.get(0).Orzon_ID__c==null || titlesMovies.get(0).ID_Orzon__c==null ){
				titlesMovies.get(0).Orzon_ID__c='1111';
				titlesMovies.get(0).ID_Orzon__c = 1111;
				titlesMovies.get(0).Approved_month__c = Date.today();
				update titlesMovies.get(0); 
			}
			if(titlesSeason.get(0).Orzon_ID__c==null || titlesSeason.get(0).ID_Orzon__c==null ){
				titlesSeason.get(0).Orzon_ID__c='2222';
				titlesSeason.get(0).ID_Orzon__c = 2222;
				titlesSeason.get(0).Approved_month__c = Date.today();
				update titlesSeason.get(0); 
			}
			for (Integer i = 0; i<numTitles; i++){
				//getExtraTitle(ID partner, ID parentTitle )
				title = getExtraTitle(partner, null, titlesMovies.get(0).ID, territorio );
				title.Name+=i;
				titles.add(title);	
			}
			for (Integer i = 0; i<numTitles; i++){
				title = getExtraTitle(partner, null, titlesSeason.get(0).ID, territorio );
				title.Name+=i;
				titles.add(title);
			}
		}
				
		return titles;
	}
    
    public static Contact createContact(ID AccountId, String Role) {
        Contact c = new Contact(
            accountID = AccountId,
            lastName = 'TestDataFactory' + role,
            Role__c = Role,
            email = role + '@ggmail.com'
        );
        insert c;
        return c;
    }

    public static List<Contact> createContacts (Integer size, ID AccountId, String role){
    	List <Contact> contacts = new List <Contact> ();
    	for (Integer i = 0; i<size; i++){
    		Contact c = new Contact(
            AccountID = AccountId,
            LastName = 'TestDataFactory ' + role +' '+i,
            Role__c = role,
            email ='TestDataFactory '+ role +' '+i+ '@ggmail.com'
        	);
        	 contacts.add(c);
    	}

    	return contacts;

    }

    public static List<Contact> createContacts (Integer size, List <Account> partners, String role){
    	List <Contact> contacts = new List <Contact> ();
    	for (Account partner: partners)
    	for (Integer i = 0; i<size; i++){
    		Contact c = new Contact(
            AccountID = partner.ID,
            LastName = 'TestDataFactory ' + role +' '+i,
            Role__c = role,
            email ='TestDataFactory'+ role+i+'@ggmail.com'
        	);
        	 contacts.add(c);
    	}
    	return contacts;
    }

	public static Deal__c createDeal(ID partner, ID contact) {
        Deal__c d = new Deal__c(
            name = 'TestDataFactory-Deal ' ,
            DealPartner__c = partner,
            Sales_Contact__c = contact,
            FolderId__c = '1'
        );
        insert d;
        return d;
    }

    public static List<Deal__c> createDeals (Integer size, ID partner, ID contact){
    	List <Deal__c> deals = new List <Deal__c>();
    	for (Integer i = 0; i<size; i++){
	    	Deal__c d = new Deal__c(
	            Name = 'TestDataFactory-Deal '+i,
	            DealPartner__c = partner,
	            Sales_Contact__c = contact	           
	        );
	        deals.add(d);
        }

        return deals;
    }


	public static Account createPartner (){

    List<Account> partners = new List<Account>([SELECT ID, Name, Territory1__c, Category__c, Coverage__c FROM Account FOR UPDATE]);
    if (partners.size() == 0){
        Account partnerW = new Account();
        partnerW.Name = 'Test Partner';

        // Safe Territory__c query with check
        List<Territory__c> spainList = [SELECT ID FROM Territory__c WHERE Name='Spain' LIMIT 1];
        if (spainList.isEmpty()) {
            // Create Territory if not found
            Territory__c spain = new Territory__c();
            spain.Name = 'Spain';
            spain.Market_id__c = 2;
            spain.VAT__c = 21;
            spain.Country_language__c = 'Spanish';
            spain.market_code__c = 'sp';
            insert spain;
            partnerW.Territory1__c = spain.Id;
        } else {
            partnerW.Territory1__c = spainList[0].ID;
        }

        partnerW.Category__c = 'Global Partner';
        partnerW.Coverage__c = 'Local';
        partnerW.Integration_type__c = 'ingestion';
        partnerW.Taxes__c = 0;
        partnerW.Deductions__c = 0;
        insert partnerW;
        return partnerW;
    } else {
        return partners.get(0);
    }
}

	public static List <Account> createPartners(Integer size, String categoria){
		List<String> categorias = new List<String> ();
		categorias.add('Content Major'); 
		categorias.add('Content Indie');
		categorias.add('Lab');
		//categorias.add('Global Partner');
		categorias.add('Device manufacturer');
		categorias.add('Operations outsourcing');
		List <Account> partners = new List <Account> ();
		for (Integer i = 0; i<size; i++){
			Account partnerW = new Account();
			partnerW.Name = 'Test Partner '+i;
			partnerW.Territory1__c =[Select ID From Territory__c Where Name='Spain'].ID;
			partnerW.Type_of_assets__c = 'Standard material package';
			partnerW.Integration_type__c = 'ingestion';
			if(categoria!='rand'){
				partnerW.Category__c = categoria;
			}else{
				Double randomNumber = Math.random();
				Integer randomIndex = (randomNumber *(categorias.size()-1)).intValue();
				partnerW.Category__c = categorias.get(randomIndex);
			}
			partnerW.Coverage__c ='Local';
			partners.add(partnerW);
		}
		return partners;
	}

    public static Title_Deal__c getTitleDeal(Deal__c d, Account a, String recordType){
    	Title_Deal__c titleDeal = new Title_Deal__c();
        titleDeal.Adult_title__c = false;
        titleDeal.Audio__c = 'Spanish;English';
        titleDeal.Category__c = 'New Release';
        titleDeal.Deal__c = d.id;
        titleDeal.Kids_Title__c = false;
        titleDeal.Name = 'TD Sense8 ES NR SD';
        titleDeal.Original_Title__c = 'Sense8';
        titleDeal.Priority__c = 'Low';
        titleDeal.Quality__c = 'SD';
        titleDeal.RecordTypeid = WuakiHelper.Rtype_TD_Movie;
        //titleDeal.RecordTypeid = Schema.SObjectType.Title_Deal__c.getRecordTypeInfosByName().get(recordType).getRecordTypeId();		
        titleDeal.Territory__c = 'Spain';
        titleDeal.Already_ingested__c= false;
        titleDeal.Partner__c = a.id;
        return titleDeal;
    }

    public static List<Territory__c> createTerritories (){
    	List<Territory__c> territorios = new List<Territory__c>();
    	Map<String, Integer> market_id = new Map<String, Integer> {'International'=>0,'United Kingdom' => 1, 'Spain'=>2, 'France'=>3, 'Germany'=>4, 'Italy'=>5, 'Austria'=>6, 'Ireland'=>7, 'Netherlands'=>8, 'Switzerland'=>9, 'Portugal'=>10, 'Luxembourg'=>11, 'Belgium'=>12};
    	Map<String, Integer> vats = new Map<String, Integer>{'United Kingdom' => 20, 'Spain'=>21, 'France'=>20, 'Germany'=>19, 'Italy'=>22, 'Austria'=>20, 'Ireland'=>23, 'Netherlands'=>21, 'Switzerland'=>8, 'Portugal'=>23, 'Luxembourg'=>17, 'Belgium'=>21};
    	Map<String, String>	 languages = new Map<String, String>{'United Kingdom' => 'English', 'Spain'=>'Spanish', 'France'=>'French','Germany'=>'German', 'Italy'=>'Italian', 'Austria'=>'German', 'Ireland'=>'English', 'Netherlands'=>'Dutch', 'Switzerland'=>'German', 'Portugal'=>'Portuguese', 'Luxembourg'=>'French', 'Belgium'=>'French'};
    	Map<String, String> market_code1 = new Map<String, String> {'United Kingdom' => 'uk', 'Spain'=>'sp', 'France'=>'fr', 'Germany'=>'gr', 'Italy'=>'it', 'Austria'=>'6', 'Ireland'=>'7', 'Netherlands'=>'8', 'Switzerland'=>'9', 'Potugal'=>'10', 'Luxembourg'=>'11', 'Belgium'=>'12'};
    	for (String territorio: market_id.keySet()){
    		Territory__c ter = new Territory__c();
    		ter.Name = territorio;
    		ter.Market_id__c = market_id.get(territorio);
    		ter.VAT__c = vats.get(territorio);
    		ter.Country_language__c = languages.get(territorio);
    		ter.market_code__c = market_code1.get(territorio);
    		territorios.add(ter);
    	}

    	insert territorios;
    	return territorios;
    }

    public static Invoice__c createInvoice(String InvoiceCode){
    	Invoice__c invoice = new Invoice__c();
    	invoice.Name = InvoiceCode;
    	insert invoice;
    	return invoice;
    }

}