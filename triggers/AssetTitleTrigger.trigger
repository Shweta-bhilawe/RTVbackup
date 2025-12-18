trigger AssetTitleTrigger on Asset_Title__c (before insert, before update,before delete,after insert,after update,after delete,after undelete) {

	AssetTitleHandler handler = new AssetTitleHandler (Trigger.isExecuting, Trigger.size);

	if(Trigger.isInsert && Trigger.isBefore){
		handler.OnBeforeInsert(Trigger.new, Trigger.newMap);
	}
	else if(Trigger.isInsert && Trigger.isAfter){
		handler.OnAfterInsert(Trigger.new, Trigger.newMap);
	//AssetTitleHandler.OnAfterInsertAsync(Trigger.newMap.keySet());
	}

	else if(Trigger.isUpdate && Trigger.isBefore){
		handler.OnBeforeUpdate(Trigger.old, Trigger.new, Trigger.oldMap, Trigger.newMap);
	}

    else if(Trigger.isUpdate && Trigger.isAfter){
		handler.OnAfterUpdate(Trigger.old, Trigger.new, Trigger.newMap, Trigger.oldMap);
	//AssetTitleHandler.OnAfterUpdateAsync(Trigger.newMap.keySet());
	}

	else if(Trigger.isDelete && Trigger.isBefore){
	handler.OnBeforeDelete(Trigger.old, Trigger.oldMap);
	}
	else if(Trigger.isDelete && Trigger.isAfter){
		handler.OnAfterDelete(Trigger.old, Trigger.oldMap);
	//AssetTitleHandler.OnAfterDeleteAsync(Trigger.oldMap.keySet());
    }

	else if(Trigger.isUnDelete){
		handler.OnUndelete(Trigger.new, Trigger.newMap);
	}
    
}