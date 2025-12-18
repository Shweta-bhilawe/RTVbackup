public class PartnerLabHandler {

    public static void updateLabPartnerCandidates(
        Boolean isInsert,
        Boolean isUpdate,
        Boolean isDelete,
        List<Partner_Lab__c> newList,
        List<Partner_Lab__c> oldList,
        Map<Id, Partner_Lab__c> oldMap
    ){
        List<Id> partners = new List<Id>();

        // Collect Partner IDs affected
        if (!isDelete){
            for (Partner_Lab__c pl : newList){
                if (isUpdate){
                    if (pl.Lab__c != oldMap.get(pl.Id).Lab__c ||
                        pl.Partner__c != oldMap.get(pl.Id).Partner__c) 
                    {
                        partners.add(pl.Partner__c);
                    }
                } else {
                    partners.add(pl.Partner__c);
                }
            }
        } else {
            for (Partner_Lab__c pl : oldList){
                partners.add(pl.Partner__c);
            }
        }

        // Process titles
        if (!partners.isEmpty()){
            List<Title_Territory__c> titles = new List<Title_Territory__c>(
                [SELECT Id 
                 FROM Title_Territory__c 
                 WHERE Partner__c IN :partners]
            );

            for (Title_Territory__c t : titles){
                t.Update_Lab_Partner_Candidates__c = true;
            }

            // Original behavior: call batch
            GeneralBatch gb = new GeneralBatch(titles, 2);
            // NOTE: You did NOT call Database.executeBatch(), so logic remains unchanged.
        }

        /*
        // Your original commented-out logic is preserved (not executed)
        List<Partner_Lab__c> partnerlab = new List<Partner_Lab__c>([
            SELECT Lab__r.Name, Partner__c, Id 
            FROM Partner_Lab__c 
            WHERE Id IN: relaciones
        ]);
        Map<Id,List<String>> partnersylab = new Map<Id,List<String>>();

        for(Partner_Lab__c pl : partnerlab){
            if(!partnersylab.containsKey(pl.Partner__c)){
                partnersylab.put(pl.Partner__c,new List<String>());
            }
            partnersylab.get(pl.Partner__c).add(pl.Lab__r.Name);
        }

        List<Title_Territory__c> titles = new List<Title_Territory__c>([
            SELECT Id, Lab_Partner_Candidate__c, Partner__c 
            FROM Title_Territory__c 
            WHERE Partner__c IN: partnersylab.keySet()
        ]);

        for(Title_Territory__c title : titles){
            Set<String> labs = new Set<String>(partnersylab.get(title.Partner__c));
            if(title.Lab_Partner_Candidate__c != null){
                List<String> aux = title.Lab_Partner_Candidate__c.split(';');
                for(String a : aux){
                    labs.add(a);
                }
            }
            title.Lab_Partner_Candidate__c = String.join(new List<String>(labs), ';');
        }
        */
    }
}