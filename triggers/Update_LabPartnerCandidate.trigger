trigger Update_LabPartnerCandidate on Partner_Lab__c (
    after insert, after update, after delete
) {
    PartnerLabHandler.updateLabPartnerCandidates(
        Trigger.isInsert,
        Trigger.isUpdate,
        Trigger.isDelete,
        Trigger.new,
        Trigger.old,
        Trigger.oldMap
    );


	/*List<Partner_Lab__c> partnerlab = new List<Partner_Lab__c>([SELECT Lab__r.Name, Partner__c, Id FROM Partner_Lab__c WHERE Id IN: relaciones]);
	Map<Id,List<String>> partnersylab = new Map<Id,List<String>>();

	for(Partner_Lab__c pl : partnerlab){
		if(!partnersylab.containsKey(pl.Partner__c)){
			partnersylab.put(pl.Partner__c,new List<String>());
		}
		partnersylab.get(pl.Partner__c).add(pl.Lab__r.Name);
		
	}
	List<Title_Territory__c> titles = new List<Title_Territory__c>([SELECT Id, Lab_Partner_Candidate__c, Partner__c FROM Title_Territory__c WHERE Partner__c IN: partnersylab.keyset()]);
	System.debug(titles);
	for(Title_Territory__c title : titles){
		Set<String> labs = new Set<String>(partnersylab.get(title.Partner__c));
		if(title.Lab_Partner_Candidate__c != null){
			List<String> aux = title.Lab_Partner_Candidate__c.split(';');
			for(String a : aux){
				labs.add(a);
			}
		}
		title.Lab_Partner_Candidate__c = string.join(new List<String>(labs),';');
		
	}
	System.debug(database.update(titles,false));*/
}