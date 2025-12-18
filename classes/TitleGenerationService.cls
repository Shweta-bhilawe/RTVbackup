/**
 * @description Service for generating child titles (episodes, extras)
 * @author Refactored from Generar_Titles trigger
 */
public class TitleGenerationService {
    
    public static void generateChildTitles(List<Title_Territory__c> titles) {
        List<Title_Territory__c> seasonsForEpisodes = new List<Title_Territory__c>();
        List<Title_Territory__c> parentsForExtras = new List<Title_Territory__c>();
        
        for (Title_Territory__c tt : titles) {
            if (tt.clonado__c == false) {
                if (tt.Number_of_episodes__c > 0 && tt.RecordTypeId == WuakiHelper.Rtype_TT_Season) {
                    seasonsForEpisodes.add(tt);
                }
                
                if (tt.Number_of_extras__c > 0 && 
                    (tt.RecordTypeId == WuakiHelper.Rtype_TT_Season || 
                     tt.RecordTypeId == WuakiHelper.Rtype_TT_Movie)) {
                    parentsForExtras.add(tt);
                }
            }
        }
        
        List<Title_Territory__c> titlesToInsert = new List<Title_Territory__c>();
        
        if (!seasonsForEpisodes.isEmpty()) {
            titlesToInsert.addAll(generateEpisodes(seasonsForEpisodes));
        }
        
        if (!parentsForExtras.isEmpty()) {
            titlesToInsert.addAll(generateExtras(parentsForExtras));
        }
        
        if (!titlesToInsert.isEmpty()) {
            Database.executeBatch(new BatchClass(titlesToInsert), 50);
        }
    }
    
    private static List<Title_Territory__c> generateEpisodes(List<Title_Territory__c> seasons) {
        List<Title_Territory__c> episodes = new List<Title_Territory__c>();
        
        for (Title_Territory__c season : seasons) {
            Integer episodeNum = 1;
            
            while (episodeNum <= season.Number_of_episodes__c) {
                Title_Territory__c episode = new Title_Territory__c(
                    Name = season.TV_Show_Original_Title__c + ' ' + 
                           season.Season_Number1__c.setScale(0) + 'x' + episodeNum,
                    Episode_Number1__c = episodeNum,
                    Original_Title__c = season.TV_Show_Original_Title__c + 
                                       season.Season_Number1__c + 'x' + episodeNum,
                    Territory1__c = season.Territory1__c,
                    Territory__c = season.Territory__c,
                    Partner__c = season.Partner__c,
                    Season_from_Title__c = season.Id,
                    RecordTypeId = WuakiHelper.Rtype_TT_Episode
                    // Add all other fields from Generar_Titles trigger
                );
                episodes.add(episode);
                episodeNum++;
            }
        }
        return episodes;
    }
    
    private static List<Title_Territory__c> generateExtras(List<Title_Territory__c> parents) {
        List<Title_Territory__c> extras = new List<Title_Territory__c>();
        
        for (Title_Territory__c parent : parents) {
            Integer extraNum = 1;
            
            while (extraNum <= parent.Number_of_extras__c) {
                Title_Territory__c extra = new Title_Territory__c(
                    Name = parent.Name + ' Extra ' + extraNum,
                    Extra_Number__c = extraNum,
                    Parent_Title__c = parent.Id,
                    RecordTypeId = WuakiHelper.Rtype_TT_Extra
                    // Add all other fields
                );
                extras.add(extra);
                extraNum++;
            }
        }
        return extras;
    }
    
    public static void updateChildRecords(List<Title_Territory__c> titles, Map<Id, Title_Territory__c> oldMap) {
        List<Title_Territory__c> seasonsWithTvShowChange = new List<Title_Territory__c>();
        
        for (Title_Territory__c tt : titles) {
            if (tt.RecordTypeId == WuakiHelper.Rtype_TT_Season && 
                tt.TV_Show_from_Title__c != oldMap.get(tt.Id).TV_Show_from_Title__c) {
                seasonsWithTvShowChange.add(tt);
            }
        }
        
        if (!seasonsWithTvShowChange.isEmpty()) {
            List<Title_Territory__c> episodes = [
                SELECT Id, Season_from_Title__r.TV_Show_from_Title__c, TV_Show_from_Title__c
                FROM Title_Territory__c
                WHERE Season_from_Title__c IN :seasonsWithTvShowChange
            ];
            
            for (Title_Territory__c episode : episodes) {
                episode.TV_Show_from_Title__c = episode.Season_from_Title__r.TV_Show_from_Title__c;
            }
            
            if (!episodes.isEmpty()) {
                update episodes;
            }
        }
    }
}