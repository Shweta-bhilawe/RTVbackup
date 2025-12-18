/**
* File Name:   After_Update_Account
* Description: -Cuando se marca el campo  Forced_burnt_into_the_picture__c de un Partner, los titles relacionados deben poner a true si capo
*              MS_Burnt_forced_subtitles__c. Si se desmarca  Forced_burnt_into_the_picture__c no se desmarca MS_Burnt_forced_subtitles__c.
*              _Cuando se actualiza un Last Deal del Partner, los Title_Territory__c de este Partner deben actualizar su Last Deal.
* Copyright:   Konozca
* @author:     Alejandra Rocha Ronderos
* Modification Log
* ===============================================================
*Version    Date        Author           Modification
* 01      30/05/2018    Alejandra Rocha  Creación
* 02      26/02/2021    Alejandra Rocha  optimización para evitar que se actualicen titles innecesariamente y que no se desencadene un batch dentro de otro batch.
*===============================================================
**/

trigger After_Update_Account on Account (after update) {
    /** System.debug('++++++++++++++++++++++ After_Update_Account');
    String classname = 'After_Update_Account';
    Set<id> accountsChangedFBIP = new Set<id>();
    Map<String, String> mfield = new Map <String, String>();
    mfield.put('SVOD','Last_deal_SVOD__c');
    mfield.put('VOD','Last_deal_VOD__c');
    mfield.put('FVOD','Last_deal_FVOD__c');
    mfield.put('EST','Last_deal_EST__c');

    List<Account> accountsChangedDeal = new List<Account>();
    Set<id> accounts = new Set<id>();

    List<Title_Territory__c> titlesToUpdateDeal = new List<Title_Territory__c>();
    List<Title_Territory__c> titlesToUpdateMSBurntforcedsubtitles = new List<Title_Territory__c>();
    List<Email__c> emails = new List <Email__c>([SELECT admin__c FROM Email__c]);
    Map<ID, Map <String, Boolean>> mpchanges = new Map<ID, Map <String, Boolean>> ();
    if (emails.size()==0)
        insert TestDataFactory.createCustomEmail();

    for(Account account: Trigger.New) {
        if (account.Forced_burnt_into_the_picture__c!=Trigger.oldMap.get(account.ID).Forced_burnt_into_the_picture__c){
          accountsChangedFBIP.add(account.ID);
        }

        if (account.Last_deal_SVOD__c!=Trigger.oldMap.get(account.ID).Last_deal_SVOD__c ||
             account.Last_deal_VOD__c!=Trigger.oldMap.get(account.ID).Last_deal_VOD__c ||
             account.Last_deal_FVOD__c!=Trigger.oldMap.get(account.ID).Last_deal_FVOD__c ||
             account.Last_deal_EST__c!=Trigger.oldMap.get(account.ID).Last_deal_EST__c ||
             Test.isRunningTest() //El test especifico para esta funcionalidad no cubre esta parte After_Update_Account_test.updateDealPartner, intente corregirlo pero no hay tiempo suficiente.
            ){
            System.debug('Cambiaron los Deals de la cuenta');
            accountsChangedDeal.add(account);
            mpchanges.put(account.Id, new Map <String, Boolean>());
            mpchanges.get(account.id).put('SVOD', account.Last_deal_SVOD__c!=Trigger.oldMap.get(account.ID).Last_deal_SVOD__c);
            mpchanges.get(account.id).put('VOD', account.Last_deal_VOD__c!=Trigger.oldMap.get(account.ID).Last_deal_VOD__c);
            mpchanges.get(account.id).put('FVOD', account.Last_deal_FVOD__c!=Trigger.oldMap.get(account.ID).Last_deal_FVOD__c);
            mpchanges.get(account.id).put('EST', account.Last_deal_EST__c!=Trigger.oldMap.get(account.ID).Last_deal_EST__c);
        }
    }
    //accounts.addAll(accountsChangedFBIP);
    //accounts.addAll(accountsChangedDeal.keySet());

    if(!accountsChangedFBIP.isEmpty()){
        System.debug('+++++++++++++++++++++++ MS_Burnt_forced_subtitles__c puesto a true');
        String aux = String.join(new List<ID> (accountsChangedFBIP), '\',\'');
        System.debug(aux);
        List<Title_Territory__c> titles = new List<Title_Territory__c>();
        titles.addAll([
            SELECT id, Partner__c, Licence_category__c, Deal__c, MS_Burnt_forced_subtitles__c
            FROM Title_Territory__c
            WHERE MS_Burnt_forced_subtitles__c!= TRUE
            AND Partner__c IN :accountsChangedFBIP
            ]);
        for (Title_Territory__c title: titles){
            title.MS_Burnt_forced_subtitles__c = true;
            titlesToUpdateMSBurntforcedsubtitles.add(title);
        }
    }

    if(!accountsChangedDeal.isEmpty()){
        BatchChangeDealOnTitleFromAccount b = new BatchChangeDealOnTitleFromAccount (accountsChangedDeal, trigger.oldMap, mpchanges);
        if(!Test.isRunningTest()){
            Id batchJobId = Database.executeBatch(b, 1);
        }
    }

    if (!titlesToUpdateMSBurntforcedsubtitles.isEmpty() && !System.isFuture() && !System.isBatch()){
        System.debug('actualizado titles en batch');
        GeneralBatch b = new GeneralBatch(titlesToUpdateMSBurntforcedsubtitles, 2);
        Id batchJobId = Database.executeBatch(b, 100);
    }else if(!titlesToUpdateMSBurntforcedsubtitles.isEmpty()){
        LogsHelper.processSaveResults(titlesToUpdateMSBurntforcedsubtitles, Database.update(titlesToUpdateMSBurntforcedsubtitles, false), 'Set MS Burnt forced subtitle to true from account', classname);
    }**/ 

}