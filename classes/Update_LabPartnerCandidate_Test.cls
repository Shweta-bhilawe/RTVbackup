@isTest
private class Update_LabPartnerCandidate_Test {

    @isTest
    static void itShouldUpdateLabPartnerCandidates() {

        // *** SETUP ***
        insert new Email__c(admin__c = 'test@test.com');

        Account partner = TestDataFactory.createPartner();

        // Labs
        List<Account> labs = TestDataFactory.createPartners(4, 'Lab');
        insert labs;

        Account lab1 = labs[0];
        Account lab2 = labs[1];
        Account lab3 = labs[2];
        Account lab4 = labs[3];

        // Contact + Deal
        Contact c = TestDataFactory.createContact(partner.Id, 'Sales');
        Deal__c deal = TestDataFactory.createDeal(partner.Id, c.Id);

        // Titles
        List<Title_Territory__c> titles = TestDataFactory.createTitles(2, partner.Id, 'Movie');
        insert titles;

        Title_Territory__c title1 = titles[0];
        Title_Territory__c title2 = titles[1];

        // Link labs to titles
        title1.Lab_Partner1__c = lab1.Id;
        title2.Lab_Partner1__c = lab2.Id;
        update titles;

        // *** TEST ALL DML OPERATIONS INSIDE ONE START/STOP TEST BLOCK ***

        Test.startTest();

        // Insert Partner_Lab__c records
        Partner_Lab__c rel1 = new Partner_Lab__c(Lab__c = lab1.Id, Partner__c = partner.Id);
        Partner_Lab__c rel2 = new Partner_Lab__c(Lab__c = lab2.Id, Partner__c = partner.Id);
        insert new List<Partner_Lab__c>{ rel1, rel2 };

        // Update Partner_Lab__c record
        rel1.Lab__c = lab3.Id;
        update rel1;

        // Delete Partner_Lab__c record
        delete rel2;

        Test.stopTest();
    }
}