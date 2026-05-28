/**
 * @description Streamlined queueable class to deploy all Data Cloud components in the correct order.
 * Deploys all components in a single deployment:
 * 1. DataStreamBundles: Pronto_CRM, Pronto_Data_Sets, Pronto_Site
 * 2. Identity Resolution: Account_acid, Individual_ccid  
 * 3. Data Graphs: RT_Test, Real_Time_Individual
 */
public class DeployDataCloudConnectorQueueable implements Queueable, Database.AllowsCallouts {

    /**
     * @description Executes the queueable job to deploy Data Cloud components.
     * @param context The queueable context.
     */
    public void execute(QueueableContext context) {
        System.debug('DeployDataCloudConnectorQueueable: Starting comprehensive Data Cloud deployment...');
        System.debug('DeployDataCloudConnectorQueueable: Will deploy DataStreamBundles, Identity Resolution, and Data Graphs');
        
        try {
            deployDataCloudComponents();
            System.debug('DeployDataCloudConnectorQueueable: ✅ All Data Cloud components deployment completed successfully!');
            
        } catch (Exception e) {
            System.debug('DeployDataCloudConnectorQueueable: ❌ ERROR - ' + e.getMessage());
            System.debug('DeployDataCloudConnectorQueueable: Stack trace - ' + e.getStackTraceString());
        }
    }

    /**
     * @description Deploys the complete Data Cloud configuration via Flow API.
     */
    private void deployDataCloudComponents() {
        System.debug('DeployDataCloudConnectorQueueable: Preparing Data Cloud component deployment...');
        
        // Get session and instance information
        String sessionId = getSessionId();
        String instanceUrl = getInstanceUrl();
        
        System.debug('DeployDataCloudConnectorQueueable: Session obtained, preparing deployment payload...');
        
        // Create the complete deployment payload
        Map<String, Object> deploymentInput = new Map<String, Object>();
        deploymentInput.put('dataKitDataSpaceInput', 'default');
        deploymentInput.put('dataKitNameInput', 'Pronto_Workshop');
        
        // Build the components list
        List<Object> components = new List<Object>();
        
        // 1. DataConnection: ProntoS3n - COMMENTED OUT: Already exists
        /*
        Map<String, Object> dataConnection = new Map<String, Object>();
        dataConnection.put('componentType', 'DataConnection');
        Map<String, Object> connectionConfig = new Map<String, Object>();
        connectionConfig.put('name', 'ProntoS3n');
        dataConnection.put('dataConnectionConfig', connectionConfig);
        components.add(dataConnection);
        */
        
        // 2. DataStreamBundle: Pronto_CRM (CRM connector)
        Map<String, Object> crmBundle = new Map<String, Object>();
        crmBundle.put('componentType', 'DataStreamBundle');
        Map<String, Object> crmBundleConfig = new Map<String, Object>();
        crmBundleConfig.put('connectorType', 'CRM');
        crmBundleConfig.put('bundleName', 'Pronto_CRM');
        crmBundleConfig.put('forceNoRefresh', false);
        Map<String, Object> crmConfig = new Map<String, Object>();
        // Use current org's ID (15-character version) instead of hardcoded value
        String orgId = UserInfo.getOrganizationId();
        String orgId15 = orgId.length() > 15 ? orgId.substring(0, 15) : orgId;
        crmConfig.put('orgId', orgId15);
        crmBundleConfig.put('bundleCRMConfig', crmConfig);
        crmBundle.put('bundleConfig', crmBundleConfig);
        components.add(crmBundle);
        
        System.debug('DeployDataCloudConnectorQueueable: Using 15-char org ID for CRM bundle: ' + orgId15 + ' (from 18-char: ' + orgId + ')');
        
        // 3. DataStreamBundle: Pronto_Data_Sets (MORECONNECTORS)
        Map<String, Object> dataSetBundle = new Map<String, Object>();
        dataSetBundle.put('componentType', 'DataStreamBundle');
        Map<String, Object> dataSetBundleConfig = new Map<String, Object>();
        dataSetBundleConfig.put('connectorType', 'MORECONNECTORS');
        dataSetBundleConfig.put('bundleName', 'Pronto_Data_Sets');
        dataSetBundleConfig.put('forceNoRefresh', false);
        Map<String, Object> connectorFrameworkConfig = new Map<String, Object>();
        connectorFrameworkConfig.put('connectionName', 'ProntoS3n'); // Using existing ProntoS3n connector
        dataSetBundleConfig.put('bundleConnectorFrameworkConfig', connectorFrameworkConfig);
        dataSetBundle.put('bundleConfig', dataSetBundleConfig);
        components.add(dataSetBundle);
        
        // 4. DataStreamBundle: Pronto_Site (STREAMINGAPP) 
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
        
        // 5. Identity Resolution: Account_acid (Account Matching) - Same structure as DataStreamBundle
        Map<String, Object> acidResolution = new Map<String, Object>();
        acidResolution.put('componentType', 'IdentityResolution');
        Map<String, Object> acidConfig = new Map<String, Object>();
        acidConfig.put('dataSpaceName', 'default');
        acidConfig.put('templateDevName', 'Account_acid');
        acidConfig.put('dataKitDevName', 'Pronto_Workshop');
        acidResolution.put('identityResolutionConfig', acidConfig);
        components.add(acidResolution);
        
        // 6. Identity Resolution: Individual_ccid (Individual Matching) - Same structure as DataStreamBundle
        Map<String, Object> ccidResolution = new Map<String, Object>();
        ccidResolution.put('componentType', 'IdentityResolution');
        Map<String, Object> ccidConfig = new Map<String, Object>();
        ccidConfig.put('dataSpaceName', 'default');
        ccidConfig.put('templateDevName', 'Individual_ccid');
        ccidConfig.put('dataKitDevName', 'Pronto_Workshop');
        ccidResolution.put('identityResolutionConfig', ccidConfig);
        components.add(ccidResolution);
        
        // 7. Data Graph: RT_Test (Real Time Identity Resolution)
        Map<String, Object> rtTestGraph = new Map<String, Object>();
        rtTestGraph.put('componentType', 'DataGraph');
        Map<String, Object> rtTestConfig = new Map<String, Object>();
        rtTestConfig.put('templateDevName', 'RT_Test');
        rtTestConfig.put('name', 'RT_Test');
        rtTestConfig.put('label', 'RT_Test');
        rtTestGraph.put('dataGraphConfig', rtTestConfig);
        components.add(rtTestGraph);
        
        // 8. Data Graph: Real_Time_Individual (Real Time Web Engagement)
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
        
        // Detailed payload debugging
        System.debug('=== DEPLOYMENT PAYLOAD DEBUG ===');
        System.debug('DeployDataCloudConnectorQueueable: Full payload structure:');
        System.debug('Payload size: ' + jsonPayload.length() + ' characters');
        System.debug('Number of components: ' + components.size());
        System.debug('');
        
        // Debug each component being deployed
        for (Integer i = 0; i < components.size(); i++) {
            Map<String, Object> component = (Map<String, Object>) components[i];
            String componentType = (String) component.get('componentType');
            System.debug('Component ' + (i + 1) + ': ' + componentType);
            
            if (componentType == 'DataStreamBundle') {
                Map<String, Object> bundleConfig = (Map<String, Object>) component.get('bundleConfig');
                String bundleName = (String) bundleConfig.get('bundleName');
                String connectorType = (String) bundleConfig.get('connectorType');
                System.debug('  - Bundle Name: ' + bundleName);
                System.debug('  - Connector Type: ' + connectorType);
                
                if (connectorType == 'CRM') {
                    Map<String, Object> debugCrmConfig = (Map<String, Object>) bundleConfig.get('bundleCRMConfig');
                    String debugOrgId = (String) debugCrmConfig.get('orgId');
                    System.debug('  - CRM Org ID: ' + debugOrgId);
                }
            } else if (componentType == 'IdentityResolution') {
                Map<String, Object> idResConfig = (Map<String, Object>) component.get('identityResolutionConfig');
                String templateName = (String) idResConfig.get('templateDevName');
                System.debug('  - Template: ' + templateName);
            } else if (componentType == 'DataGraph') {
                Map<String, Object> graphConfig = (Map<String, Object>) component.get('dataGraphConfig');
                String templateName = (String) graphConfig.get('templateDevName');
                System.debug('  - Template: ' + templateName);
            }
        }
        
        System.debug('');
        System.debug('Raw JSON Payload:');
        System.debug(jsonPayload);
        System.debug('=== END PAYLOAD DEBUG ===');
        
        // Make the deployment request
        Http http = new Http();
        HttpRequest request = new HttpRequest();
        request.setEndpoint(instanceUrl + '/services/data/v62.0/actions/custom/flow/sfdatakit__DeployDataKitComponents');
        request.setMethod('POST');
        request.setHeader('Authorization', 'Bearer ' + sessionId);
        request.setHeader('Content-Type', 'application/json');
        request.setTimeout(120000); // 2 minutes timeout for complex deployment
        request.setBody(jsonPayload);
        
        System.debug('DeployDataCloudConnectorQueueable: Making deployment request...');
        HttpResponse response = http.send(request);
        
        System.debug('DeployDataCloudConnectorQueueable: Response status: ' + response.getStatusCode());
        System.debug('DeployDataCloudConnectorQueueable: Response body: ' + response.getBody());
        
        if (response.getStatusCode() == 200) {
            System.debug('DeployDataCloudConnectorQueueable: ✅ DEPLOYMENT REQUEST SUCCESSFUL!');
            
            // Parse and analyze the response
            try {
                Object responseObj = JSON.deserializeUntyped(response.getBody());
                
                // The response is actually a List, not a Map
                if (responseObj instanceof List<Object>) {
                    List<Object> responseList = (List<Object>) responseObj;
                    if (!responseList.isEmpty()) {
                        Map<String, Object> responseMap = (Map<String, Object>) responseList[0];
                        
                        System.debug('DeployDataCloudConnectorQueueable: 📋 DEPLOYMENT RESPONSE ANALYSIS:');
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
                            System.debug('DeployDataCloudConnectorQueueable: 🎉 ALL DATA CLOUD COMPONENTS DEPLOYED SUCCESSFULLY!');
                            System.debug('DeployDataCloudConnectorQueueable: ✅ DataStreamBundles: Pronto_CRM, Pronto_Data_Sets, Pronto_Site');
                            System.debug('DeployDataCloudConnectorQueueable: ✅ Identity Resolution: Account_acid, Individual_ccid');
                            System.debug('DeployDataCloudConnectorQueueable: ✅ Data Graphs: RT_Test, Real_Time_Individual');
                            System.debug('DeployDataCloudConnectorQueueable: 📝 Note: Data Streams will need manual activation in Setup > Data Cloud Setup > Data Streams');
                        } else {
                            System.debug('DeployDataCloudConnectorQueueable: ❌ Deployment failed according to response');
                            if (responseMap.containsKey('errors') && responseMap.get('errors') != null) {
                                System.debug('DeployDataCloudConnectorQueueable: Errors: ' + responseMap.get('errors'));
                            }
                        }
                    }
                } else {
                    System.debug('DeployDataCloudConnectorQueueable: ⚠️ Unexpected response format - not a List');
                    System.debug('DeployDataCloudConnectorQueueable: Response type: ' + String.valueOf(responseObj));
                }
                
            } catch (Exception parseError) {
                System.debug('DeployDataCloudConnectorQueueable: Warning - Could not parse response JSON: ' + parseError.getMessage());
                System.debug('DeployDataCloudConnectorQueueable: Raw response: ' + response.getBody());
                System.debug('DeployDataCloudConnectorQueueable: But HTTP 200 suggests deployment may have succeeded');
            }
            
        } else {
            System.debug('DeployDataCloudConnectorQueueable: ❌ DEPLOYMENT FAILED');
            System.debug('DeployDataCloudConnectorQueueable: Status Code: ' + response.getStatusCode());
            System.debug('DeployDataCloudConnectorQueueable: Error Response: ' + response.getBody());
            
            // Throw exception to trigger error handling
            throw new CalloutException('Data Cloud deployment failed with status: ' + response.getStatusCode() + 
                                     '. Response: ' + response.getBody());
        }
    }

    /**
     * @description Gets the current user's session ID for API authentication.
     * @return String The session ID.
     */
    private String getSessionId() {
        System.debug('DeployDataCloudConnectorQueueable: Getting session ID...');
        return UserInfo.getSessionId();
    }

    /**
     * @description Gets the current org's instance URL.
     * @return String The instance URL.
     */
    private String getInstanceUrl() {
        System.debug('DeployDataCloudConnectorQueueable: Getting instance URL...');
        return URL.getOrgDomainUrl().toExternalForm();
    }
}