/**
 * @File Name          : FilterTrigger.trigger
 * @Description        : 
 * @Author             : alejandra.rocha@konozca.com
 * @Group              : 
 * @Last Modified By   : alejandra.rocha@konozca.com
 * @Last Modified On   : 24/3/2020 16:25:13
 * @Modification Log   : 
 * Ver       Date            Author      		    Modification
 * 1.0    20/3/2020   alejandra.rocha@konozca.com     Initial Version
**/
trigger FilterTrigger on Filter__c (before insert,before update,after update,before delete,after delete)
{

    // Recursion guard – prevents infinite loops from updates in AFTER context
    if (FilterHandler.isRunning) {
        return;
    }

    FilterHandler handler = new FilterHandler();

    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            handler.onBeforeInsert(Trigger.new, Trigger.newMap);
        }
        else if (Trigger.isUpdate) {
            handler.onBeforeUpdate(Trigger.old, Trigger.new, Trigger.oldMap, Trigger.newMap);
        }
        else if (Trigger.isDelete) {
            handler.onBeforeDelete(Trigger.old, Trigger.oldMap);
        }
    }

    if (Trigger.isAfter) {
        if (Trigger.isUpdate) {
            handler.onAfterUpdate(Trigger.old, Trigger.new, Trigger.oldMap, Trigger.newMap);
        }
        else if (Trigger.isDelete) {
            handler.onAfterDelete(Trigger.old, Trigger.oldMap);
        }
    }
}