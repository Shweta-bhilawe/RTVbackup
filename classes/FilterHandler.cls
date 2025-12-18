/**
 * @File Name          : FilterHandler.cls
 * @Description        : 
 * @Author             : alejandra.rocha@konozca.com
 * @Group              : 
 * @Last Modified By   : alejandra.rocha@konozca.com
 * @Last Modified On   : 06-16-2023
 * @Modification Log   : 
 * Ver       Date            Author      		    Modification
 * 1.0    20/3/2020   alejandra.rocha@konozca.com     Initial Version
**/
public with sharing class FilterHandler {

    // Recursion guard to prevent trigger loops
    public static Boolean isRunning = false;

    public FilterHandler() {}

    /*---------------------------------------------------------
        BEFORE INSERT
    ----------------------------------------------------------*/
    public void onBeforeInsert(List<Filter__c> newFilters, Map<Id, Filter__c> newMap) {

        for (Filter__c f : newFilters) {

            Set<String> territories = new Set<String>();
            if (f.Territories__c != null) {
                territories.addAll(f.Territories__c.split(';'));
            }

            // logic for Country_Budget__c
            if (f.Budget__c == '4k Content Budget') {
                f.Country_Budget__c = '4k';
            } else {
                f.Country_Budget__c = (territories.size() > 1) ? 'International' : f.Territories__c;
            }
        }

        // ONLY compute fields — NO DML allowed in BEFORE triggers
        FilterHelper.setBudgetFields(newFilters);
    }


    /*---------------------------------------------------------
        BEFORE UPDATE
    ----------------------------------------------------------*/
    public void onBeforeUpdate(
        List<Filter__c> oldFilters,
        List<Filter__c> newFilters,
        Map<Id, Filter__c> oldMap,
        Map<Id, Filter__c> newMap
    ) {

        for (Filter__c f : newFilters) {

            Filter__c oldF = oldMap.get(f.Id);

            Set<String> territories = new Set<String>();
            if (f.Territories__c != null) {
                territories.addAll(f.Territories__c.split(';'));
            }

            // logic for Country_Budget__c
            if (f.Budget__c == '4k Content Budget') {
                f.Country_Budget__c = '4k';
            } else {
                f.Country_Budget__c = (territories.size() > 1) ? 'International' : f.Territories__c;
            }

            // Reset flags and update fields (safe in BEFORE update)
            if (f.Update_Budget_Fields__c) {
                f.Update_Budget_Fields__c = false;
                FilterHelper.setBudgetFields(new List<Filter__c>{ f });
            }

            if (f.Update_Country_Budget_Fields__c) {
                f.Update_Country_Budget_Fields__c = false;
                FilterHelper.setCountryBudgetFields(new List<Filter__c>{ f });
            }
        }
    }


    /*---------------------------------------------------------
        AFTER UPDATE
    ----------------------------------------------------------*/
    public void onAfterUpdate(
        List<Filter__c> oldFilters,
        List<Filter__c> newFilters,
        Map<Id, Filter__c> oldMap,
        Map<Id, Filter__c> newMap
    ) {

        if (isRunning) return;
        isRunning = true;

        List<Filter__c> changedFilters = new List<Filter__c>();
        Map<Id, Filter__c> toUpdateTitles = new Map<Id, Filter__c>();

        for (Filter__c f : newFilters) {

            Filter__c oldF = oldMap.get(f.Id);

            // Does budget recalculation need to be performed?
            if (
                f.Budget__c != oldF.Budget__c ||
                f.Proposed_Month__c != oldF.Proposed_Month__c ||
                f.Total_costs_proposed__c != oldF.Total_costs_proposed__c ||
                f.Total_costs_already_approved__c != oldF.Total_costs_already_approved__c ||
                f.Country_Budget__c != oldF.Country_Budget__c
            ) {
                changedFilters.add(f);
            }

            // Does Filter_Title__c need updates?
            if (
                f.Territories__c != oldF.Territories__c ||
                (f.Approved_month__c != oldF.Approved_month__c && f.Approved_month__c != null)
            ) {
                toUpdateTitles.put(f.Id, f);
            }
        }

        // Update Filter budget fields (AFTER update → allowed DML)
        if (!changedFilters.isEmpty()) {
            List<Filter__c> updatedFields = FilterHelper.getFiltersToSetBudgetFields(changedFilters);
            update updatedFields;
        }

        // Update Filter_Title records
        if (!toUpdateTitles.isEmpty()) {

            List<Filter_Title__c> titles = [
                SELECT Id, Filter__c
                FROM Filter_Title__c
                WHERE Filter__c IN :toUpdateTitles.keySet()
            ];

            for (Filter_Title__c ft : titles) {
                Filter__c newF = newMap.get(ft.Filter__c);
                Filter__c oldF = oldMap.get(ft.Filter__c);

                if (newF.Territories__c != oldF.Territories__c) {
                    ft.Update_cost__c = true;
                }

                if (
                    newF.Approved_month__c != oldF.Approved_month__c &&
                    newF.Approved_month__c != null
                ) {
                    ft.Approved_month__c = newF.Approved_month__c;
                }
            }

            update titles;
        }

        isRunning = false;
    }


    /*---------------------------------------------------------
        BEFORE DELETE
    ----------------------------------------------------------*/
    public void onBeforeDelete(List<Filter__c> oldFilters, Map<Id, Filter__c> oldMap) {
        FilterHelper.checkIfCanBeDeleted(oldFilters);
    }


    /*---------------------------------------------------------
        AFTER DELETE
    ----------------------------------------------------------*/
    public void onAfterDelete(List<Filter__c> oldFilters, Map<Id, Filter__c> oldMap) {

        if (isRunning) return;
        isRunning = true;

        // Budget recalculation for deleted filters
        List<Filter__c> toRecalc = new List<Filter__c>();

        for (Filter__c f : oldFilters) {
            if (f.Budget__c != null && f.Proposed_Month__c != null) {
                toRecalc.add(f);
            }
        }

        if (!toRecalc.isEmpty()) {
            update FilterHelper.getFiltersToSetBudgetFields(toRecalc);
        }

        isRunning = false;
    }
}