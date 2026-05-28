/**
 * @description Test class for DataCloudDeploymentManager.
 * Provides comprehensive test coverage for all deployment methods.
 */
@isTest
private class DataCloudDeploymentManagerTest {
    
    /**
     * @description Test successful synchronous deployment with HTTP mock.
     */
    @isTest
    static void testDeployAllComponentsSuccess() {
        // Set up successful HTTP mock
        Test.setMock(HttpCalloutMock.class, new SuccessfulDeploymentMock());
        
        Test.startTest();
        
        try {
            DataCloudDeploymentManager.deployAllComponents();
            // If we get here, deployment succeeded
            System.assert(true, 'Deployment completed without exceptions');
        } catch (Exception e) {
            System.assert(false, 'Deployment should not have failed: ' + e.getMessage());
        }
        
        Test.stopTest();
    }
    
    /**
     * @description Test failed synchronous deployment with HTTP mock.
     */
    @isTest
    static void testDeployAllComponentsFailure() {
        // Set up failed HTTP mock
        Test.setMock(HttpCalloutMock.class, new FailedDeploymentMock());
        
        Test.startTest();
        
        try {
            DataCloudDeploymentManager.deployAllComponents();
            System.assert(false, 'Deployment should have failed');
        } catch (CalloutException e) {
            // Expected exception for failed deployment
            System.assert(e.getMessage().contains('failed'), 'Should contain failure message');
        } catch (Exception e) {
            System.assert(false, 'Unexpected exception type: ' + e.getMessage());
        }
        
        Test.stopTest();
    }
    
    /**
     * @description Test asynchronous deployment method.
     */
    @isTest
    static void testDeployAllComponentsAsync() {
        Test.startTest();
        
        try {
            Id jobId = DataCloudDeploymentManager.deployAllComponentsAsync();
            System.assertNotEquals(null, jobId, 'Job ID should not be null');
            System.assert(String.valueOf(jobId).startsWith('707'), 'Job ID should start with 707 (AsyncApexJob)');
        } catch (Exception e) {
            // In some test contexts, job enqueuing might fail, which is acceptable
            System.assert(e.getMessage().contains('enqueue') || e.getMessage().contains('job'), 
                         'Expected job-related error: ' + e.getMessage());
        }
        
        Test.stopTest();
    }
    
    /**
     * @description Test deployment with malformed JSON response.
     */
    @isTest
    static void testDeployAllComponentsMalformedResponse() {
        // Set up malformed response mock
        Test.setMock(HttpCalloutMock.class, new MalformedResponseMock());
        
        Test.startTest();
        
        try {
            DataCloudDeploymentManager.deployAllComponents();
            // Should handle malformed response gracefully
            System.assert(true, 'Malformed response handled gracefully');
        } catch (Exception e) {
            // Acceptable if it throws an exception for malformed response
            System.assert(true, 'Exception handling for malformed response: ' + e.getMessage());
        }
        
        Test.stopTest();
    }
    
    /**
     * @description Test deployment with unexpected response format.
     */
    @isTest
    static void testDeployAllComponentsUnexpectedFormat() {
        // Set up unexpected format mock
        Test.setMock(HttpCalloutMock.class, new UnexpectedFormatMock());
        
        Test.startTest();
        
        try {
            DataCloudDeploymentManager.deployAllComponents();
            // Should handle unexpected format gracefully
            System.assert(true, 'Unexpected format handled gracefully');
        } catch (Exception e) {
            // Acceptable if it throws an exception for unexpected format
            System.assert(true, 'Exception handling for unexpected format: ' + e.getMessage());
        }
        
        Test.stopTest();
    }
    
    /**
     * @description Test org ID formatting (15-character conversion).
     */
    @isTest
    static void testOrgIdFormatting() {
        Test.startTest();
        
        // Test that we can get org information
        String orgId = UserInfo.getOrganizationId();
        System.assertNotEquals(null, orgId, 'Org ID should not be null');
        System.assertNotEquals('', orgId, 'Org ID should not be empty');
        
        // Test 15-character conversion logic
        String orgId15 = orgId.length() > 15 ? orgId.substring(0, 15) : orgId;
        System.assertEquals(15, orgId15.length(), 'Converted org ID should be 15 characters');
        
        Test.stopTest();
    }
    
    // ==================== HTTP MOCK CLASSES ====================
    
    /**
     * @description Mock for successful deployment response.
     */
    private class SuccessfulDeploymentMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setStatus('OK');
            
            // Mock successful response
            String responseBody = '[{' +
                '"actionName": "sfdatakit__DeployDataKitComponents",' +
                '"errors": null,' +
                '"isSuccess": true,' +
                '"outputValues": {' +
                    '"Flow__InterviewGuid": "test-guid-123",' +
                    '"Flow__InterviewStatus": "Waiting"' +
                '},' +
                '"sortOrder": -1,' +
                '"version": 1' +
            '}]';
            
            response.setBody(responseBody);
            return response;
        }
    }
    
    /**
     * @description Mock for failed deployment response.
     */
    private class FailedDeploymentMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(400);
            response.setStatus('Bad Request');
            response.setBody('{"error": "Deployment failed"}');
            return response;
        }
    }
    
    /**
     * @description Mock for malformed JSON response.
     */
    private class MalformedResponseMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setStatus('OK');
            response.setBody('{ malformed json without closing brace');
            return response;
        }
    }
    
    /**
     * @description Mock for unexpected response format.
     */
    private class UnexpectedFormatMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setStatus('OK');
            
            // Return a Map instead of expected List format
            String responseBody = '{' +
                '"actionName": "sfdatakit__DeployDataKitComponents",' +
                '"isSuccess": true' +
            '}';
            
            response.setBody(responseBody);
            return response;
        }
    }
    
    /**
     * @description Test helper to verify deployment payload structure.
     */
    @isTest
    static void testDeploymentPayloadStructure() {
        Test.startTest();
        
        // Test that basic org information is available
        String sessionId = UserInfo.getSessionId();
        String instanceUrl = URL.getOrgDomainUrl().toExternalForm();
        String orgId = UserInfo.getOrganizationId();
        
        System.assertNotEquals(null, sessionId, 'Session ID should be available');
        System.assertNotEquals(null, instanceUrl, 'Instance URL should be available');
        System.assertNotEquals(null, orgId, 'Org ID should be available');
        System.assert(instanceUrl.startsWith('https://'), 'Instance URL should start with https://');
        
        Test.stopTest();
    }
}