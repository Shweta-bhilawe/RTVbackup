/**
 * @description Service for managing title names
 * @author Refactored from Orzon_title trigger
 */
public class TitleNameService {
    
    /**
     * @description Set title names from Orzon_Title__c field
     * @param titles List of titles to process
     */
    public static void setTitleNames(List<Title_Territory__c> titles) {
        for (Title_Territory__c tt : titles) {
            if (tt.Orzon_Title__c != null) {
                if (tt.Orzon_Title__c.length() < 80) {
                    tt.Name = tt.Orzon_Title__c;
                } else {
                    // Truncate to 77 characters and add ellipsis
                    tt.Name = tt.Orzon_Title__c.substring(0, 77) + '...';
                }
            }
        }
    }
}