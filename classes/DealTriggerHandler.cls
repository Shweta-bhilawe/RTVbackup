public class DealTriggerHandler {

    public static void processDeals(List<Deal__c> newDeals, Map<Id, Deal__c> oldMap, Boolean isInsert, Boolean isUpdate) {

        List <ID> dealsClosedWithRightsID = new List <ID>();
        List <Deal__c> dealsToAsing = new List <Deal__c>();
        Map <ID, List<ID>> mapGlobaldeal = new Map<ID, List<ID>> ();
        Map <ID,Account> accounts = new Map <ID,Account>();
        Map <String, String> mapRights = new Map<String, String> ();
        mapRights.put('SVOD','Last_deal_SVOD__c');
        mapRights.put('VOD','Last_deal_VOD__c');
        mapRights.put('FVOD','Last_deal_FVOD__c');
        mapRights.put('EST','Last_deal_EST__c');
        mapRights.put('AVOD', 'Last_Deal_AVOD__c');

        for (Deal__c deal : newDeals) {
            if(isInsert && deal.Stage__c == 'Closed' && deal.Rights__c!= null && deal.Term_Start_Date__c!=null){
                dealsClosedWithRightsID.add(deal.ID);
            } else if(isUpdate && deal.Stage__c == 'Closed' && 
                     (deal.Stage__c!=oldMap.get(deal.ID).Stage__c || 
                      deal.Rights__c!=oldMap.get(deal.ID).Rights__c || 
                      deal.Term_Start_Date__c!=oldMap.get(deal.ID).Term_Start_Date__c)){
                dealsClosedWithRightsID.add(deal.ID);
            } else if(isUpdate && deal.Deal_Global_Partner__c==null && 
                      deal.Territory__c!=oldMap.get(deal.ID).Territory__c && 
                      deal.Stage__c == 'Closed' && deal.Term_Start_Date__c!=null && deal.Rights__c!=null){
                if(!mapGlobaldeal.containskey(deal.DealPartner__c)){
                    mapGlobaldeal.put(deal.DealPartner__c, new List<ID> ());
                }
                mapGlobaldeal.get(deal.DealPartner__c).add(deal.ID);
            }
        }

        if(mapGlobaldeal.keySet().size()>0){
            List <Account> partners = [SELECT ID, ParentId, Territory1__r.Name, Last_deal_VOD__c, Last_deal_FVOD__c, Last_deal_EST__c, Last_deal_SVOD__c, Last_deal_AVOD__c 
                                        FROM Account WHERE ParentId IN :mapGlobaldeal.keySet()];
            
            for (Account partner : partners){
                List<ID> dealGlobals = mapGlobaldeal.get(partner.ParentId);
                for(ID dealID : dealGlobals){
                    Deal__c deal = null;
                    for(Deal__c d : newDeals){
                        if(d.Id == dealID){
                            deal = d;
                            break;
                        }
                    }
                    for(String right: mapRights.keySet()){
                        if(deal.Territory__c !=null &&  deal.Territory__c.split(';').contains(partner.Territory1__r.Name)){
                            if(partner.get(mapRights.get(right))==null && deal.Rights__c.split(';').contains(right)){
                                partner.put(mapRights.get(right), dealID);
                            } else {
                                partner.put(mapRights.get(right),null);
                            }
                        } else {
                            if(partner.get(mapRights.get(right))==dealID){
                                partner.put(mapRights.get(right),null);
                            }
                        }
                    }
                }
            }
            update partners;
        }

        if (dealsClosedWithRightsID.size()>0){
            dealsToAsing.addAll([SELECT id, Rights__c, Term_Start_Date__c, DealPartner__c, Deal_Global_Partner__c, Territory__c,
                DealPartner__r.Territory1__r.Name,
                DealPartner__r.Last_deal_SVOD__c,
                DealPartner__r.Last_deal_EST__c,
                DealPartner__r.Last_deal_VOD__c,
                DealPartner__r.Last_deal_FVOD__c,
                DealPartner__r.Last_deal_SVOD__r.Term_Start_Date__c,
                DealPartner__r.Last_deal_EST__r.Term_Start_Date__c,
                DealPartner__r.Last_deal_VOD__r.Term_Start_Date__c,
                DealPartner__r.Last_deal_FVOD__r.Term_Start_Date__c,
                DealPartner__r.Parent.Last_deal_SVOD__c,
                DealPartner__r.Parent.Last_deal_EST__c,
                DealPartner__r.Parent.Last_deal_VOD__c,
                DealPartner__r.Parent.Last_deal_FVOD__c,
                DealPartner__r.Parent.Last_deal_SVOD__r.Term_Start_Date__c,
                DealPartner__r.Parent.Last_deal_EST__r.Term_Start_Date__c,
                DealPartner__r.Parent.Last_deal_VOD__r.Term_Start_Date__c,
                DealPartner__r.Parent.Last_deal_FVOD__r.Term_Start_Date__c,
                DealPartner__r.Parent.Last_deal_SVOD__r.Territory__c,
                DealPartner__r.Parent.Last_deal_EST__r.Territory__c,
                DealPartner__r.Parent.Last_deal_VOD__r.Territory__c,
                DealPartner__r.Parent.Last_deal_FVOD__r.Territory__c
                FROM Deal__c WHERE ID IN :dealsClosedWithRightsID]);

            for (Deal__c deal: dealsToAsing){
                Integer dGlobalHoy=0;
                Integer dDealHoy=0;
                Integer dOtroDealHoy = 0;
                Map <String, Object> mapPartnerTerm = new Map <String, Object>();
                mapPartnerTerm.put('SVOD',deal.DealPartner__r.Last_deal_SVOD__r.Term_Start_Date__c);
                mapPartnerTerm.put('EST',deal.DealPartner__r.Last_deal_EST__r.Term_Start_Date__c);
                mapPartnerTerm.put('VOD',deal.DealPartner__r.Last_deal_VOD__r.Term_Start_Date__c);
                mapPartnerTerm.put('FVOD',deal.DealPartner__r.Last_deal_FVOD__r.Term_Start_Date__c);
                Map <String, Object> mapRightsglobalpartner = new Map <String, Object>();
                mapRightsglobalpartner.put('SVOD', deal.DealPartner__r.Parent.Last_deal_SVOD__c);
                mapRightsglobalpartner.put('VOD', deal.DealPartner__r.Parent.Last_deal_VOD__c);
                mapRightsglobalpartner.put('FVOD', deal.DealPartner__r.Parent.Last_deal_FVOD__c);
                mapRightsglobalpartner.put('EST', deal.DealPartner__r.Parent.Last_deal_EST__c);
                mapRightsglobalpartner.put('T-SVOD', deal.DealPartner__r.Parent.Last_deal_SVOD__r.Term_Start_Date__c);
                mapRightsglobalpartner.put('T-VOD', deal.DealPartner__r.Parent.Last_deal_VOD__r.Term_Start_Date__c);
                mapRightsglobalpartner.put('T-FVOD', deal.DealPartner__r.Parent.Last_deal_FVOD__r.Term_Start_Date__c);
                mapRightsglobalpartner.put('T-EST', deal.DealPartner__r.Parent.Last_deal_EST__r.Term_Start_Date__c);
                mapRightsglobalpartner.put('Territory-SVOD', deal.DealPartner__r.Parent.Last_deal_SVOD__r.Territory__c);
                mapRightsglobalpartner.put('Territory-VOD', deal.DealPartner__r.Parent.Last_deal_VOD__r.Territory__c);
                mapRightsglobalpartner.put('Territory-FVOD', deal.DealPartner__r.Parent.Last_deal_FVOD__r.Territory__c);
                mapRightsglobalpartner.put('Territory-EST', deal.DealPartner__r.Parent.Last_deal_EST__r.Territory__c);

                Account partner = new Account(ID = deal.DealPartner__c,
                    Last_deal_SVOD__c = deal.DealPartner__r.Last_deal_SVOD__c,
                    Last_deal_EST__c = deal.DealPartner__r.Last_deal_EST__c,
                    Last_deal_VOD__c =deal.DealPartner__r.Last_deal_VOD__c,
                    Last_deal_FVOD__c= deal.DealPartner__r.Last_deal_FVOD__c);

                if (deal.Rights__c!=null && deal.Term_Start_Date__c <= Date.today()){
                    list<String> listRights = deal.Rights__c.split(';');
                    for (String right: listRights){
                        if(mapRightsglobalpartner.get(right) == null){
                            if(partner.get(mapRights.get(right))==null){
                                partner.put(mapRights.get(right), deal.ID);
                            } else {
                                dDealHoy = Date.today().daysBetween(deal.Term_Start_Date__c)*-1;
                                dOtroDealHoy = Date.today().daysBetween((Date)mapPartnerTerm.get(right))*-1;

                                if((dDealHoy<dOtroDealHoy || dDealHoy==0 )){
                                    partner.put(mapRights.get(right), deal.ID);
                                }
                            }
                        } else if (mapRightsglobalpartner.get(right) != null){
                            dDealHoy = Date.today().daysBetween(deal.Term_Start_Date__c)*-1;
                            dGlobalHoy = Date.today().daysBetween((Date)mapRightsglobalpartner.get('T-'+right))*-1;

                            if(((String)mapRightsglobalpartner.get('Territory-'+right))!=null && ((String)mapRightsglobalpartner.get('Territory-'+right)).split(';').contains(deal.DealPartner__r.Territory1__r.Name) && (Date)mapRightsglobalpartner.get('T-'+right)<= Date.today() && (dGlobalHoy<dDealHoy || dGlobalHoy==0 )){
                                partner.put(mapRights.get(right), mapRightsglobalpartner.get(right));
                            } else {
                                partner.put(mapRights.get(right), deal.ID);
                            }
                        }
                    }
                    if(isUpdate &&  deal.Rights__c!=oldMap.get(deal.ID).Rights__c && oldMap.get(deal.ID).Rights__c!=null){
                        list<String> listOldRights = oldMap.get(deal.ID).Rights__c.split(';');
                        for (String right: listOldRights){
                            List <String> rigthsInDeal = new List<String>(deal.Rights__c.split(';'));
                            if(!rigthsInDeal.contains(right)){
                                if(partner.get(mapRights.get(right))==deal.ID){
                                    partner.put(mapRights.get(right), null);
                                }
                            }
                        }
                    }
                } else {
                    if(isUpdate &&  deal.Rights__c!=oldMap.get(deal.ID).Rights__c && oldMap.get(deal.ID).Rights__c!=null){
                        list<String> listOldRights = oldMap.get(deal.ID).Rights__c.split(';');
                        for (String right: listOldRights){
                            if(partner.get(mapRights.get(right))==deal.ID){
                                partner.put(mapRights.get(right), null);
                            }
                        }
                    }
                }
                accounts.put(partner.ID, partner);
            }
            update accounts.values();
        }
    }
}