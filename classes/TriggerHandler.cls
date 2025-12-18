/**
 * @description Virtual base class for trigger handlers
 *              Provides framework for trigger execution with bypass mechanism
 * @author Best Practice Framework
 */
public virtual class TriggerHandler {
    
    // Static map to prevent recursion
    private static Map<String, Boolean> bypassMap = new Map<String, Boolean>();
    
    // Static map to track recursion depth
    private static Map<String, Integer> recursionDepthMap = new Map<String, Integer>();
    private static final Integer MAX_RECURSION_DEPTH = 2;
    
    // Instance variables
    protected Boolean isTriggerExecuting;
    protected Integer batchSize;
    
    // Constructor
    public TriggerHandler() {
        this.isTriggerExecuting = Trigger.isExecuting;
        this.batchSize = Trigger.size;
    }
    
    /**
     * @description Main method to route to appropriate handler
     */
    public void run() {
        
        // Check if this trigger should be bypassed
        if (isBypassed()) {
            System.debug('Trigger bypassed: ' + getHandlerName());
            return;
        }
        
        // Check recursion depth
        if (!checkRecursionDepth()) {
            System.debug('Max recursion depth reached: ' + getHandlerName());
            return;
        }
        
        // Route to appropriate handler based on trigger context
        if (Trigger.isBefore) {
            if (Trigger.isInsert) {
                this.beforeInsert();
            } else if (Trigger.isUpdate) {
                this.beforeUpdate();
            } else if (Trigger.isDelete) {
                this.beforeDelete();
            }
        } else if (Trigger.isAfter) {
            if (Trigger.isInsert) {
                this.afterInsert();
            } else if (Trigger.isUpdate) {
                this.afterUpdate();
            } else if (Trigger.isDelete) {
                this.afterDelete();
            } else if (Trigger.isUndelete) {
                this.afterUndelete();
            }
        }
        
        // Decrement recursion depth
        decrementRecursionDepth();
    }
    
    /**
     * @description Virtual methods to be overridden by child classes
     */
    protected virtual void beforeInsert() {}
    protected virtual void beforeUpdate() {}
    protected virtual void beforeDelete() {}
    protected virtual void afterInsert() {}
    protected virtual void afterUpdate() {}
    protected virtual void afterDelete() {}
    protected virtual void afterUndelete() {}
    
    /**
     * @description Bypass mechanism - prevents trigger from executing
     * @param handlerName Name of the handler to bypass
     */
    public static void bypass(String handlerName) {
        bypassMap.put(handlerName, true);
    }
    
    /**
     * @description Clear bypass for specific handler
     * @param handlerName Name of the handler to clear bypass
     */
    public static void clearBypass(String handlerName) {
        bypassMap.put(handlerName, false);
    }
    
    /**
     * @description Clear all bypasses
     */
    public static void clearAllBypasses() {
        bypassMap.clear();
    }
    
    /**
     * @description Check if current handler is bypassed
     * @return true if bypassed, false otherwise
     */
    private Boolean isBypassed() {
        String handlerName = getHandlerName();
        return bypassMap.containsKey(handlerName) && bypassMap.get(handlerName);
    }
    
    /**
     * @description Get handler name from instance
     * @return Handler class name
     */
    private String getHandlerName() {
        return String.valueOf(this).substring(0, String.valueOf(this).indexOf(':'));
    }
    
    /**
     * @description Check and increment recursion depth
     * @return true if within limits, false if exceeded
     */
    private Boolean checkRecursionDepth() {
        String handlerName = getHandlerName();
        Integer depth = recursionDepthMap.containsKey(handlerName) ? 
                        recursionDepthMap.get(handlerName) : 0;
        
        if (depth >= MAX_RECURSION_DEPTH) {
            return false;
        }
        
        recursionDepthMap.put(handlerName, depth + 1);
        return true;
    }
    
    /**
     * @description Decrement recursion depth
     */
    private void decrementRecursionDepth() {
        String handlerName = getHandlerName();
        Integer depth = recursionDepthMap.containsKey(handlerName) ? 
                        recursionDepthMap.get(handlerName) : 0;
        
        if (depth > 0) {
            recursionDepthMap.put(handlerName, depth - 1);
        }
    }
    
    /**
     * @description Check if handler is currently executing (for debugging)
     * @param handlerName Name of handler to check
     * @return Current recursion depth
     */
    public static Integer getRecursionDepth(String handlerName) {
        return recursionDepthMap.containsKey(handlerName) ? 
               recursionDepthMap.get(handlerName) : 0;
    }
}