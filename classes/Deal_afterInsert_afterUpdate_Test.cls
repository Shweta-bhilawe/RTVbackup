@isTest
private class Deal_afterInsert_afterUpdate_Test {

	@isTest static void PartnersWithoutParent() {
		TestDataFactory.createTerritories();
		List<Account> partners = TestDataFactory.createPartners(70, 'rand');
		for(Account partner: partners) partner.Partner_Orzon_ID__c = String.valueOf(partners.indexOf(partner));
		insert partners;
		List <Contact> contactos = TestDataFactory.createContacts(1, partners, 'Sales');
		insert contactos;
		Map <Integer, String> mapRights = new Map <Integer, String> ();
		mapRights.put(0,'SVOD');
		mapRights.put(1,'VOD');
		mapRights.put(2,'FVOD');
		mapRights.put(3,'EST');
		mapRights.put(4,'SVOD;VOD;FVOD;EST');
		Integer aux = 0;
		List <Deal__c> deals = new List <Deal__c> ();

		for (Account partner: partners){
			for (Contact contacto: contactos){
				if(contacto.AccountID == partner.ID){
					deals.addAll(TestDataFactory.createDeals(1, partner.ID, contacto.ID));
					deals.get(aux).Rights__c = mapRights.get(math.mod(aux,mapRights.size()));
					deals.get(aux).Stage__c = 'Open';
					deals.get(aux).Term_Start_Date__c = Date.today();
					aux++;
				}
			}
		}

		test.startTest();

		insert deals;

		for (Deal__c deal: deals) {
			deal.Stage__c = 'Closed';
		}

		update deals;

		List <Deal__c> newDeals = [SELECT Rights__c, DealPartner__c,
		DealPartner__r.Last_deal_SVOD__c,
		DealPartner__r.Last_deal_EST__c,
		DealPartner__r.Last_deal_VOD__c,
		DealPartner__r.Last_deal_FVOD__c
		FROM Deal__c];

		test.stoptest();

		for (Deal__c deal: newDeals){
			Map <String, Object> mapRightspartner = new Map <String, Object>();
			mapRightspartner.put('SVOD', deal.DealPartner__r.Last_deal_SVOD__c);
			mapRightspartner.put('VOD', deal.DealPartner__r.Last_deal_VOD__c);
			mapRightspartner.put('FVOD', deal.DealPartner__r.Last_deal_FVOD__c);
			mapRightspartner.put('EST', deal.DealPartner__r.Last_deal_EST__c);
			for (String right: deal.Rights__c.split(';')){
				System.assertEquals(deal.ID,mapRightspartner.get(right));
			}
		}
	}

	@isTest static void UpdatePartnersWithoutParent() {
		TestDataFactory.createTerritories();
		List<Account> partners = TestDataFactory.createPartners(5, 'rand');
		for(Account partner: partners) partner.Partner_Orzon_ID__c = String.valueOf(partners.indexOf(partner));
		insert partners;
		List <Contact> contactos = TestDataFactory.createContacts(1, partners, 'Sales');
		insert contactos;
		Map <Integer, String> mapRights = new Map <Integer, String> ();
		mapRights.put(0,'SVOD');
		mapRights.put(1,'VOD');
		mapRights.put(2,'FVOD');
		mapRights.put(3,'EST');
		mapRights.put(4,'SVOD;VOD;FVOD;EST');
		Integer aux = 0;
		List <Deal__c> deals = new List <Deal__c> ();

		for (Account partner: partners){
			for (Contact contacto: contactos){
				if(contacto.AccountID == partner.ID){
					deals.addAll(TestDataFactory.createDeals(1, partner.ID, contacto.ID));
					deals.get(aux).Rights__c = mapRights.get(math.mod(aux,mapRights.size()+1));
					deals.get(aux).Stage__c = 'Open';
					deals.get(aux).Term_Start_Date__c = Date.today();
					aux++;
				}
			}
		}


		test.startTest();

		insert deals;

		for (Deal__c deal: deals){
			deal.Stage__c = 'Closed';
			aux--;
			System.debug('ANTES'+deal.Rights__c);
			deal.Rights__c = mapRights.get(math.mod(aux,mapRights.size()+1));
		}

		update deals;

		List <Deal__c> newDeals = [SELECT Rights__c, DealPartner__c,
		DealPartner__r.Last_deal_SVOD__c,
		DealPartner__r.Last_deal_EST__c,
		DealPartner__r.Last_deal_VOD__c,
		DealPartner__r.Last_deal_FVOD__c
		FROM Deal__c WHERE ID IN :deals];

		for (Deal__c deal: newDeals){
			Map <String, Object> mapRightspartner = new Map <String, Object>();
			mapRightspartner.put('SVOD', deal.DealPartner__r.Last_deal_SVOD__c);
			mapRightspartner.put('VOD', deal.DealPartner__r.Last_deal_VOD__c);
			mapRightspartner.put('FVOD', deal.DealPartner__r.Last_deal_FVOD__c);
			mapRightspartner.put('EST', deal.DealPartner__r.Last_deal_EST__c);

			if(deal.Rights__c!=null){
				for (String right: deal.Rights__c.split(';')){
					System.assertEquals(deal.ID,mapRightspartner.get(right));
				}
			}else{
				for (String right: mapRightspartner.keySet()){
					System.assertEquals(null,mapRightspartner.get(right));
				}
			}
		}

		test.stoptest();
	}


	@isTest static void PartnersWithParentStartDateLatest() {
		TestDataFactory.createTerritories();
		Account globalPartner = TestDataFactory.createPartner();
		globalPartner.Partner_Orzon_ID__c = 'asdf';
		globalPartner.Category__c ='Global Partner';
		update globalPartner;
		List<Account> partners = TestDataFactory.createPartners(50, 'rand');
		for(Account partner: partners){
			partner.ParentID = globalPartner.ID;
			partner.Partner_Orzon_ID__c = String.valueOf(partners.indexOf(partner));
		}
		insert partners;

		Contact contactGlobal = TestDataFactory.createContact(globalPartner.ID, 'Sales');
		List <Contact> contactos = TestDataFactory.createContacts(1, partners, 'Sales');
		insert contactos;
		Map <Integer, String> mapRights = new Map <Integer, String> ();
			mapRights.put(0,'SVOD');
			mapRights.put(1,'VOD');
			mapRights.put(2,'FVOD');
			mapRights.put(3,'EST');
			mapRights.put(4,'SVOD;VOD;FVOD;EST');

		Integer aux = 0;
		List <Deal__c> deals = new List <Deal__c> ();
		Deal__c dealGlobal = TestDataFactory.createDeal(globalPartner.ID, contactGlobal.ID);
		dealGlobal.Rights__c = mapRights.get(4);
		dealGlobal.Stage__c = 'Closed';
		dealGlobal.Term_Start_Date__c = Date.today() - 10;
		test.startTest();

		update dealGlobal;

		for (Account partner: partners){
			for (Contact contacto: contactos){
				if(contacto.AccountID == partner.ID){
					deals.addAll(TestDataFactory.createDeals(1, partner.ID, contacto.ID));
					deals.get(aux).Rights__c = mapRights.get(math.mod(aux,mapRights.size()));
					deals.get(aux).Term_Start_Date__c = Date.today()-20;
					deals.get(aux).Stage__c	= 'Open';

					aux++;
				}
			}
		}
		insert deals;

		for(Deal__c deal: deals){
			deal.Stage__c = 'Closed';
		}
		update deals;

		dealGlobal.Territory__c = 'Spain';
		update dealGlobal;

		List <Deal__c> newDeals = [SELECT Rights__c, DealPartner__c, DealPartner__r.Parent.Name, DealPartner__r.ParentID,
		DealPartner__r.Last_deal_SVOD__c,
		DealPartner__r.Last_deal_EST__c,
		DealPartner__r.Last_deal_VOD__c,
		DealPartner__r.Last_deal_FVOD__c
		FROM Deal__c WHERE ID IN :deals];


		test.stoptest();

		for (Deal__c deal: newDeals){

			Map <String, Object> mapRightspartner = new Map <String, Object>();
				mapRightspartner.put('SVOD', deal.DealPartner__r.Last_deal_SVOD__c);
				mapRightspartner.put('VOD', deal.DealPartner__r.Last_deal_VOD__c);
				mapRightspartner.put('FVOD', deal.DealPartner__r.Last_deal_FVOD__c);
				mapRightspartner.put('EST', deal.DealPartner__r.Last_deal_EST__c);
			for (String right: deal.Rights__c.split(';')){
				System.assertEquals(dealGlobal.ID,mapRightspartner.get(right));
			}
		}
	}

	@isTest static void PartnersWithDealFromParentWithoutTerritory() {
		TestDataFactory.createTerritories();

		Account globalPartner = TestDataFactory.createPartner();
		globalPartner.Partner_Orzon_ID__c = 'asdf';
		globalPartner.Category__c ='Global Partner';
		update globalPartner;
		List<Account> partners = TestDataFactory.createPartners(10, 'rand');
		for(Account partner: partners){
			partner.ParentID = globalPartner.ID;
			partner.Partner_Orzon_ID__c = String.valueOf(partners.indexOf(partner));
		}
		insert partners;
		Contact contactGlobal = TestDataFactory.createContact(globalPartner.ID, 'Sales');
		List <Contact> contactos = TestDataFactory.createContacts(1, partners, 'Sales');
		insert contactos;
		Map <Integer, String> mapRights = new Map <Integer, String> ();
		mapRights.put(0,'SVOD');
		mapRights.put(1,'VOD');
		mapRights.put(2,'FVOD');
		mapRights.put(3,'EST');
		mapRights.put(4,'SVOD;VOD;FVOD;EST');

		Integer aux = 0;
		List <Deal__c> deals = new List <Deal__c> ();
		Deal__c dealGlobal = TestDataFactory.createDeal(globalPartner.ID, contactGlobal.ID);
		dealGlobal.Rights__c = mapRights.get(4);
		dealGlobal.Stage__c = 'Closed';
		dealGlobal.Term_Start_Date__c = Date.today();

		update dealGlobal;

		for (Account partner: partners){
			System.debug('Account');
			for (Contact contacto: contactos){
				if(contacto.AccountID == partner.ID){
					deals.addAll(TestDataFactory.createDeals(1, partner.ID, contacto.ID));
					deals.get(aux).Rights__c = mapRights.get(math.mod(aux,mapRights.size()));
					deals.get(aux).Stage__c = 'Open';
					deals.get(aux).Term_Start_Date__c = Date.today()-10;
					aux++;
				}
			}
		}

		test.startTest();

		insert deals;
		for (Deal__c deal: deals) {
			deal.Stage__c = 'Closed';
		}
		update deals;

		List <Deal__c> newDeals = [SELECT Deal_Global_Partner__c, Rights__c, DealPartner__c,
		DealPartner__r.Last_deal_SVOD__c,
		DealPartner__r.Last_deal_EST__c,
		DealPartner__r.Last_deal_VOD__c,
		DealPartner__r.Last_deal_FVOD__c
		FROM Deal__c];


		test.stoptest();
		System.debug('stopTest');
		for (Deal__c deal: newDeals){
			Map <String, Object> mapRightspartner = new Map <String, Object>();
			mapRightspartner.put('SVOD', deal.DealPartner__r.Last_deal_SVOD__c);
			mapRightspartner.put('VOD', deal.DealPartner__r.Last_deal_VOD__c);
			mapRightspartner.put('FVOD', deal.DealPartner__r.Last_deal_FVOD__c);
			mapRightspartner.put('EST', deal.DealPartner__r.Last_deal_EST__c);
			for (String right: deal.Rights__c.split(';')){
				System.assertEquals(deal.ID, mapRightspartner.get(right));
			}
		}
	}






}