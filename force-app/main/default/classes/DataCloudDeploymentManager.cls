/**
 * @description Standard class to deploy all Data Cloud components.
 * This can be invoked manually instead of using a post-install script.
 * Deploys DataStreamBundles, Identity Resolution, and Data Graphs in a single operation.
 */
public class DataCloudDeploymentManager {
    
    /**
     * @description Deploy all Data Cloud components synchronously.
     * This method can be called from Execute Anonymous or other contexts.
     */
    public static void deployAllComponents() {
        System.debug('DataCloudDeploymentManager: Starting comprehensive Data Cloud deployment...');
        System.debug('DataCloudDeploymentManager: Will deploy DataStreamBundles, Identity Resolution, and Data Graphs');
        
        try {
            deployDataCloudComponents();
            System.debug('DataCloudDeploymentManager: ✅ All Data Cloud components deployment completed successfully!');
            
        } catch (Exception e) {
            System.debug('DataCloudDeploymentManager: ❌ ERROR - ' + e.getMessage());
            System.debug('DataCloudDeploymentManager: Stack trace - ' + e.getStackTraceString());
            throw e; // Re-throw so caller can handle
        }
    }
    
    /**
     * @description Deploy all Data Cloud components asynchronously using a queueable job.
     * Use this method if you want to deploy from a context that supports job enqueuing.
     */
    public static Id deployAllComponentsAsync() {
        System.debug('DataCloudDeploymentManager: Starting asynchronous Data Cloud deployment...');
        
        try {
            DeployDataCloudConnectorQueueable deployJob = new DeployDataCloudConnectorQueueable();
            Id jobId = System.enqueueJob(deployJob);
            
            System.debug('DataCloudDeploymentManager: Deployment job enqueued successfully');
            System.debug('DataCloudDeploymentManager: Job ID: ' + jobId);
            System.debug('DataCloudDeploymentManager: Monitor progress in Setup > Apex Jobs');
            
            return jobId;
            
        } catch (Exception e) {
            System.debug('DataCloudDeploymentManager: ❌ ERROR - Failed to enqueue deployment job');
            System.debug('DataCloudDeploymentManager: Error message: ' + e.getMessage());
            System.debug('DataCloudDeploymentManager: Stack trace: ' + e.getStackTraceString());
            throw e; // Re-throw so caller can handle
        }
    }
    
    /**
     * @description Internal method to deploy all Data Cloud components via Flow API.
     * This contains the actual deployment logic.
     */
    private static void deployDataCloudComponents() {
        System.debug('DataCloudDeploymentManager: Preparing Data Cloud component deployment...');
        
        // Get session and instance information
        String sessionId = getSessionId();
        String instanceUrl = getInstanceUrl();
        
        System.debug('DataCloudDeploymentManager: Session obtained, preparing deployment payload...');
        
        // Create the complete deployment payload
        Map<String, Object> deploymentInput = new Map<String, Object>();
        deploymentInput.put('dataKitDataSpaceInput', 'default');
        deploymentInput.put('dataKitNameInput', 'Pronto_Workshop');
        
        // Build the components list
        List<Object> components = new List<Object>();
        
        // 1. DataStreamBundle: Pronto_CRM (CRM connector)
        Map<String, Object> crmBundle = new Map<String, Object>();
        crmBundle.put('componentType', 'DataStreamBundle');
        Map<String, Object> crmBundleConfig = new Map<String, Object>();
        crmBundleConfig.put('connectorType', 'CRM');
        crmBundleConfig.put('bundleName', 'Pronto_CRM');
        crmBundleConfig.put('forceNoRefresh', false);
        Map<String, Object> crmConfig = new Map<String, Object>();
        // Use current org's ID (15-character version)
        String orgId = UserInfo.getOrganizationId();
        String orgId15 = orgId.length() > 15 ? orgId.substring(0, 15) : orgId;
        crmConfig.put('orgId', orgId15);
        crmBundleConfig.put('bundleCRMConfig', crmConfig);
        crmBundle.put('bundleConfig', crmBundleConfig);
        components.add(crmBundle);
        
        System.debug('DataCloudDeploymentManager: Using 15-char org ID for CRM bundle: ' + orgId15 + ' (from 18-char: ' + orgId + ')');
        
        // 2. DataStreamBundle: Pronto_Data_Sets (MORECONNECTORS)
        Map<String, Object> dataSetBundle = new Map<String, Object>();
        dataSetBundle.put('componentType', 'DataStreamBundle');
        Map<String, Object> dataSetBundleConfig = new Map<String, Object>();
        dataSetBundleConfig.put('connectorType', 'MORECONNECTORS');
        dataSetBundleConfig.put('bundleName', 'Pronto_Data_Sets');
        dataSetBundleConfig.put('forceNoRefresh', false);
        Map<String, Object> connectorFrameworkConfig = new Map<String, Object>();
        connectorFrameworkConfig.put('connectionName', 'ProntoS3n');
        dataSetBundleConfig.put('bundleConnectorFrameworkConfig', connectorFrameworkConfig);
        dataSetBundle.put('bundleConfig', dataSetBundleConfig);
        components.add(dataSetBundle);
        
        // 3. DataStreamBundle: Pronto_Site (STREAMINGAPP)
        Map<String, Object> siteBundle = new Map<String, Object>();
        siteBundle.put('componentType', 'DataStreamBundle');
        Map<String, Object> siteBundleConfig = new Map<String, Object>();
        siteBundleConfig.put('connectorType', 'STREAMINGAPP');
        siteBundleConfig.put('bundleName', 'Pronto_Site');
        siteBundleConfig.put('forceNoRefresh', false);
        Map<String, Object> streamingAppConfig = new Map<String, Object>();
        streamingAppConfig.put('connectorName', 'Pronto_Site');
        streamingAppConfig.put('streamingAppDataConnectorType', 'WebApp');
        siteBundleConfig.put('bundleStreamingAppConfig', streamingAppConfig);
        siteBundle.put('bundleConfig', siteBundleConfig);
        components.add(siteBundle);
        
        // 4. Identity Resolution: Account_acid (Account Matching)
        Map<String, Object> acidResolution = new Map<String, Object>();
        acidResolution.put('componentType', 'IdentityResolution');
        Map<String, Object> acidConfig = new Map<String, Object>();
        acidConfig.put('dataSpaceName', 'default');
        acidConfig.put('templateDevName', 'Account_acid');
        acidConfig.put('dataKitDevName', 'Pronto_Workshop');
        acidResolution.put('identityResolutionConfig', acidConfig);
        components.add(acidResolution);
        
        // 5. Identity Resolution: Individual_ccid (Individual Matching)
        Map<String, Object> ccidResolution = new Map<String, Object>();
        ccidResolution.put('componentType', 'IdentityResolution');
        Map<String, Object> ccidConfig = new Map<String, Object>();
        ccidConfig.put('dataSpaceName', 'default');
        ccidConfig.put('templateDevName', 'Individual_ccid');
        ccidConfig.put('dataKitDevName', 'Pronto_Workshop');
        ccidResolution.put('identityResolutionConfig', ccidConfig);
        components.add(ccidResolution);
        
        // 6. Data Graph: RT_Test (Real Time Identity Resolution)
        Map<String, Object> rtTestGraph = new Map<String, Object>();
        rtTestGraph.put('componentType', 'DataGraph');
        Map<String, Object> rtTestConfig = new Map<String, Object>();
        rtTestConfig.put('templateDevName', 'RT_Test');
        rtTestConfig.put('name', 'RT_Test');
        rtTestConfig.put('label', 'RT_Test');
        rtTestGraph.put('dataGraphConfig', rtTestConfig);
        components.add(rtTestGraph);
        
        // 7. Data Graph: Real_Time_Individual (Real Time Web Engagement)
        Map<String, Object> realTimeGraph = new Map<String, Object>();
        realTimeGraph.put('componentType', 'DataGraph');
        Map<String, Object> realTimeConfig = new Map<String, Object>();
        realTimeConfig.put('templateDevName', 'Real_Time_Individual');
        realTimeConfig.put('name', 'Real_Time_Individual');
        realTimeConfig.put('label', 'Real_Time_Individual');
        realTimeGraph.put('dataGraphConfig', realTimeConfig);
        components.add(realTimeGraph);
        
        deploymentInput.put('dataKitComponentsInput', components);
        
        // Wrap in inputs array for Flow API
        Map<String, Object> fullPayload = new Map<String, Object>();
        List<Object> inputs = new List<Object>();
        inputs.add(deploymentInput);
        fullPayload.put('inputs', inputs);
        
        String jsonPayload = JSON.serialize(fullPayload);
        
        // Debug payload
        System.debug('=== DEPLOYMENT PAYLOAD DEBUG ===');
        System.debug('DataCloudDeploymentManager: Payload size: ' + jsonPayload.length() + ' characters');
        System.debug('DataCloudDeploymentManager: Number of components: ' + components.size());
        System.debug('DataCloudDeploymentManager: Raw JSON Payload: ' + jsonPayload);
        System.debug('=== END PAYLOAD DEBUG ===');
        
        // Make the deployment request
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint(instanceUrl + '/services/data/v62.0/actions/custom/flow/sfdatakit__DeployDataKitComponents');
        request.setMethod('POST');
        request.setHeader('Authorization', 'Bearer ' + sessionId);
        request.setHeader('Content-Type', 'application/json');
        request.setTimeout(120000); // 2 minutes timeout
        request.setBody(jsonPayload);
        
        System.debug('DataCloudDeploymentManager: Making deployment request...');
        HttpResponse response = http.send(request);
        
        System.debug('DataCloudDeploymentManager: Response status: ' + response.getStatusCode());
        System.debug('DataCloudDeploymentManager: Response body: ' + response.getBody());
        
        if (response.getStatusCode() == 200) {
            System.debug('DataCloudDeploymentManager: ✅ DEPLOYMENT REQUEST SUCCESSFUL!');
            
            // Parse and analyze the response
            try {
                Object responseObj = JSON.deserializeUntyped(response.getBody());
                
                if (responseObj instanceof List<Object>) {
                    List<Object> responseList = (List<Object>) responseObj;
                    if (!responseList.isEmpty()) {
                        Map<String, Object> responseMap = (Map<String, Object>) responseList[0];
                        
                        System.debug('DataCloudDeploymentManager: 📋 DEPLOYMENT RESPONSE ANALYSIS:');
                        System.debug('  - Action Name: ' + responseMap.get('actionName'));
                        System.debug('  - Is Success: ' + responseMap.get('isSuccess'));
                        System.debug('  - Errors: ' + responseMap.get('errors'));
                        
                        if (responseMap.containsKey('outputValues')) {
                            Map<String, Object> outputValues = (Map<String, Object>) responseMap.get('outputValues');
                            System.debug('  - Interview GUID: ' + outputValues.get('Flow__InterviewGuid'));
                            System.debug('  - Interview Status: ' + outputValues.get('Flow__InterviewStatus'));
                        }
                        
                        Boolean isSuccess = (Boolean) responseMap.get('isSuccess');
                        if (isSuccess == true) {
                            System.debug('DataCloudDeploymentManager: 🎉 ALL DATA CLOUD COMPONENTS DEPLOYED SUCCESSFULLY!');
                            System.debug('DataCloudDeploymentManager: ✅ DataStreamBundles: Pronto_CRM, Pronto_Data_Sets, Pronto_Site');
                            System.debug('DataCloudDeploymentManager: ✅ Identity Resolution: Account_acid, Individual_ccid');
                            System.debug('DataCloudDeploymentManager: ✅ Data Graphs: RT_Test, Real_Time_Individual');
                            System.debug('DataCloudDeploymentManager: 📝 Note: Data Streams will need manual activation in Setup > Data Cloud Setup > Data Streams');
                        } else {
                            System.debug('DataCloudDeploymentManager: ❌ Deployment failed according to response');
                            if (responseMap.containsKey('errors') && responseMap.get('errors') != null) {
                                System.debug('DataCloudDeploymentManager: Errors: ' + responseMap.get('errors'));
                            }
                            throw new CalloutException('Deployment failed: ' + responseMap.get('errors'));
                        }
                    }
                } else {
                    System.debug('DataCloudDeploymentManager: ⚠️ Unexpected response format - not a List');
                    System.debug('DataCloudDeploymentManager: Response type: ' + String.valueOf(responseObj));
                }
                
            } catch (Exception parseError) {
                System.debug('DataCloudDeploymentManager: Warning - Could not parse response JSON: ' + parseError.getMessage());
                System.debug('DataCloudDeploymentManager: Raw response: ' + response.getBody());
                System.debug('DataCloudDeploymentManager: But HTTP 200 suggests deployment may have succeeded');
            }
            
        } else {
            System.debug('DataCloudDeploymentManager: ❌ DEPLOYMENT FAILED');
            System.debug('DataCloudDeploymentManager: Status Code: ' + response.getStatusCode());
            System.debug('DataCloudDeploymentManager: Error Response: ' + response.getBody());
            
            throw new CalloutException('Data Cloud deployment failed with status: ' + response.getStatusCode() + 
                                     '. Response: ' + response.getBody());
        }
    }
    
    /**
     * @description Gets the current user's session ID for API authentication.
     * @return String The session ID.
     */
    private static String getSessionId() {
        System.debug('DataCloudDeploymentManager: Getting session ID...');
        return UserInfo.getSessionId();
    }
    
    /**
     * @description Gets the current org's instance URL.
     * @return String The instance URL.
     */
    private static String getInstanceUrl() {
        System.debug('DataCloudDeploymentManager: Getting instance URL...');
        return URL.getOrgDomainUrl().toExternalForm();
    }
}