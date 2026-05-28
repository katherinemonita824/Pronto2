@RestResource(urlMapping='/createRecords/*')
global with sharing class RecordCreationService {

    @HttpPost
    global static ResponseWrapper doPost() {
        RestRequest req = RestContext.request;
        ResponseWrapper response = new ResponseWrapper();
        
        try {
            String requestBody = req.requestBody.toString();
            RequestWrapper requestData = (RequestWrapper) JSON.deserialize(requestBody, RequestWrapper.class);

            // 0. Run cleanup first
            try {
                Integer deletedOpportunities = 0;
                Integer deletedCases = 0;
                Integer deletedAccounts = 0;
                
                // Delete Opportunities called "Urban Eats - Summer Promo Campaign"
                List<Opportunity> duplicateOpps = [SELECT Id FROM Opportunity WHERE Name = 'Urban Eats - Summer Promo Campaign'];
                if (!duplicateOpps.isEmpty()) {
                    delete duplicateOpps;
                    deletedOpportunities = duplicateOpps.size();
                }
                
                // Delete Cases called "Ad Performance Degradation"
                List<Case> duplicateCases = [SELECT Id FROM Case WHERE Subject = 'Ad Performance Degradation'];
                if (!duplicateCases.isEmpty()) {
                    delete duplicateCases;
                    deletedCases = duplicateCases.size();
                }
                
                // Delete Urban Eats Collective accounts that don't have a Website
                List<Account> duplicateAccounts = [SELECT Id, Name, Website FROM Account WHERE Name = 'Urban Eats Collective' AND (Website = null OR Website = '')];
                if (!duplicateAccounts.isEmpty()) {
                    delete duplicateAccounts;
                    deletedAccounts = duplicateAccounts.size();
                }
                
                response.cleanupMessage = String.format('Cleanup: {0} opportunities deleted, {1} cases deleted, {2} accounts deleted', 
                                               new String[]{String.valueOf(deletedOpportunities), String.valueOf(deletedCases), String.valueOf(deletedAccounts)});
            } catch (Exception cleanupEx) {
                // Continue even if cleanup fails
                response.cleanupMessage = 'Cleanup completed with some issues: ' + cleanupEx.getMessage();
            }

            // 1. Find or create Account
            Account acc;
            List<Account> accList = [SELECT Id FROM Account WHERE Name = :requestData.accountName LIMIT 1];
            if (accList.isEmpty()) {
                acc = new Account(Name = requestData.accountName);
                insert acc;
            } else {
                acc = accList[0];
            }

            // Split contactName into first and last name
            String[] nameParts = requestData.contactName != null ? requestData.contactName.split(' ', 2) : new String[]{'Unknown'};
            String firstName = nameParts.size() > 1 ? nameParts[0] : '';
            String lastName = nameParts.size() > 1 ? nameParts[1] : nameParts[0];

            // 2. Find or create Contact
            Contact con;
            List<Contact> conList = [SELECT Id FROM Contact WHERE FirstName = :firstName AND LastName = :lastName AND AccountId = :acc.Id LIMIT 1];
            if (conList.isEmpty()) {
                con = new Contact(FirstName = firstName, LastName = lastName, AccountId = acc.Id);
                insert con;
            } else {
                con = conList[0];
            }

            // 3. Find or create Opportunity
            Opportunity opp;
            List<Opportunity> oppList = [SELECT Id FROM Opportunity WHERE Name = :requestData.opportunityName AND AccountId = :acc.Id LIMIT 1];
            if (oppList.isEmpty()) {
                opp = new Opportunity(
                    Name = requestData.opportunityName,
                    StageName = requestData.opportunityStage,
                    CloseDate = requestData.opportunityCloseDate,
                    AccountId = acc.Id,
                    Description = requestData.opportunityDescription
                );
                insert opp;
            } else {
                opp = oppList[0];
            }
            response.opportunityId = opp.Id;

            // 4. Find or create Case
            Case caseRecord;
            List<Case> caseList = [SELECT Id FROM Case WHERE Subject = :requestData.caseSubject AND AccountId = :acc.Id LIMIT 1];
            if (caseList.isEmpty()) {
                caseRecord = new Case(
                    Subject = requestData.caseSubject,
                    Status = requestData.caseStatus,
                    Origin = requestData.caseOrigin,
                    AccountId = acc.Id,
                    ContactId = con.Id,
                    Priority = requestData.casePriority,
                    Description = requestData.caseDescription
                );
                insert caseRecord;
            } else {
                caseRecord = caseList[0];
            }
            response.caseId = caseRecord.Id;

            // 5. Find or create Opportunity Contact Role
            OpportunityContactRole ocr;
            List<OpportunityContactRole> ocrList = [SELECT Id FROM OpportunityContactRole WHERE OpportunityId = :opp.Id AND ContactId = :con.Id LIMIT 1];
            if (ocrList.isEmpty()) {
                ocr = new OpportunityContactRole(
                    OpportunityId = opp.Id,
                    ContactId = con.Id,
                    Role = requestData.contactRole
                );
                insert ocr;
            } else {
                ocr = ocrList[0];
            }
            response.opportunityContactRoleId = ocr.Id;
            
            response.success = true;
            response.message = 'Successfully created records.';

        } catch (Exception e) {
            response.success = false;
            response.message = 'Apex error: ' + e.getMessage();
            response.error = e.getStackTraceString();
            RestContext.response.statusCode = 500;
        }
        
        return response;
    }



    // Wrapper class for the request body
    global class RequestWrapper {
        global String accountName;
        global String contactName;
        global String opportunityName;
        global String opportunityStage;
        global Date opportunityCloseDate;
        global String opportunityDescription;
        global String caseSubject;
        global String caseStatus;
        global String caseOrigin;
        global String casePriority;
        global String caseDescription;
        global String contactRole;
    }

    // Wrapper class for the response body
    global class ResponseWrapper {
        global Boolean success;
        global String message;
        global String error;
        global String cleanupMessage;
        global Id opportunityId;
        global Id caseId;
        global Id opportunityContactRoleId;
    }

    // Wrapper class for the cleanup response

}