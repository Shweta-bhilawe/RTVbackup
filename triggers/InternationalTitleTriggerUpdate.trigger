/**
 * File Name:   InternationalTitleTriggerUpdate (CONSOLIDATED)
 * Description: Single trigger for International_title__c object - follows best practices
 * Copyright:   Konozca 
 * @author:     Consolidated from multiple triggers
 * Modification Log:
 * =============================================================== 
 * Version    Date           Author              Modification 
 * 1.0        [TODAY]        [YOUR NAME]         Consolidated three triggers into one
 *                                               Moved all business logic to handler
 * =============================================================== 
 **/
trigger InternationalTitleTriggerUpdate on International_title__c (
    before insert, before update,
    after insert, after update, after delete, after undelete
) {
    
    // Single entry point - instantiate handler once
    InternationalTitleHandler handler = new InternationalTitleHandler(
        Trigger.isExecuting, 
        Trigger.size
    );
    
    // Route to appropriate handler methods based on context
    switch on Trigger.operationType {
        
        when BEFORE_INSERT {
            // Logic from: International_Title_Before_Insert_Update
            handler.OnBeforeInsert(Trigger.new, Trigger.newMap);
        }
        
        when BEFORE_UPDATE {
            // Logic from: International_Title_Before_Insert_Update
            handler.OnBeforeUpdate(Trigger.old, Trigger.new, Trigger.oldMap, Trigger.newMap);
        }
        
        when AFTER_INSERT {
            // Logic from: InternationalTitleHandler + International_Title_After_Insert_Update
            handler.OnAfterInsert(Trigger.new, Trigger.newMap);
        }
        
        when AFTER_UPDATE {
            // Logic from: InternationalTitleHandler + International_Title_After_Insert_Update
            handler.OnAfterUpdate(Trigger.old, Trigger.new, Trigger.oldMap, Trigger.newMap);
        }
        
        when AFTER_DELETE {
            handler.OnAfterDelete(Trigger.old, Trigger.oldMap);
        }
        
        when AFTER_UNDELETE {
            handler.OnUndelete(Trigger.new, Trigger.newMap);
        }
    }
}