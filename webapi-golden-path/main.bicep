targetScope = 'subscription'

@description('The name of the resource group to create')
param resourceGroupName string

@description('The location for all resources')
param location string = 'eastus'

@description('Environment name (e.g., dev, test, prod)')
@allowed([
  'dev'
  'test'
  'prod'
])
param environment string = 'dev'

@description('Application name - used as prefix for resource naming')
@minLength(3)
@maxLength(10)
param appName string

@description('Enable Service Bus deployment')
param enableServiceBus bool = true

@description('Service Bus topics to create')
param serviceBusTopics array = [
  {
    name: 'orders'
    maxMessageSizeInKilobytes: 256
    requiresDuplicateDetection: false
    enableBatchedOperations: true
  }
  {
    name: 'notifications'
    maxMessageSizeInKilobytes: 256
    requiresDuplicateDetection: false
    enableBatchedOperations: true
  }
]

@description('Tags to apply to all resources')
param tags object = {
  environment: environment
  managedBy: 'bicep'
}

// Create Resource Group
resource rg 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

// Deploy Key Vault
module keyVault '../bicep-templates/modules/keyvault.bicep' = {
  scope: rg
  name: 'keyVault-deployment'
  params: {
    location: location
    environment: environment
    appName: appName
    tags: tags
  }
}

// Deploy App Configuration
module appConfig '../bicep-templates/modules/appconfiguration.bicep' = {
  scope: rg
  name: 'appConfig-deployment'
  params: {
    location: location
    environment: environment
    appName: appName
    tags: tags
  }
}

// Deploy Storage Account (for diagnostics/logs)
module storage '../bicep-templates/modules/storage.bicep' = {
  scope: rg
  name: 'storage-deployment'
  params: {
    location: location
    environment: environment
    appName: appName
    tags: tags
  }
}

// Deploy App Service Plan
module appServicePlan 'modules/appserviceplan.bicep' = {
  scope: rg
  name: 'appServicePlan-deployment'
  params: {
    location: location
    environment: environment
    appName: appName
    tags: tags
  }
}

// Deploy Web API (App Service)
module webApp 'modules/webapp.bicep' = {
  scope: rg
  name: 'webApp-deployment'
  params: {
    location: location
    environment: environment
    appName: appName
    appServicePlanId: appServicePlan.outputs.appServicePlanId
    appConfigurationEndpoint: appConfig.outputs.endpoint
    keyVaultName: keyVault.outputs.keyVaultName
    serviceBusNamespace: enableServiceBus ? serviceBus.outputs.serviceBusNamespace : ''
    enableServiceBus: enableServiceBus
    tags: tags
  }
}

// Deploy Service Bus Namespace (conditional)
module serviceBus 'modules/servicebus.bicep' = if (enableServiceBus) {
  scope: rg
  name: 'serviceBus-deployment'
  params: {
    location: location
    environment: environment
    appName: appName
    topics: serviceBusTopics
    tags: tags
  }
}

// Grant Web App access to Key Vault
module keyVaultAccess '../bicep-templates/modules/keyvault-access.bicep' = {
  scope: rg
  name: 'keyVaultAccess-deployment'
  params: {
    keyVaultName: keyVault.outputs.keyVaultName
    principalId: webApp.outputs.webAppPrincipalId
  }
}

// Grant Web App access to App Configuration
module appConfigAccess '../bicep-templates/modules/appconfiguration-access.bicep' = {
  scope: rg
  name: 'appConfigAccess-deployment'
  params: {
    appConfigurationName: appConfig.outputs.appConfigurationName
    principalId: webApp.outputs.webAppPrincipalId
  }
}

// Grant Web App access to Service Bus (conditional)
module serviceBusAccess 'modules/servicebus-access.bicep' = if (enableServiceBus) {
  scope: rg
  name: 'serviceBusAccess-deployment'
  params: {
    serviceBusNamespace: enableServiceBus ? serviceBus.outputs.serviceBusNamespace : ''
    principalId: webApp.outputs.webAppPrincipalId
  }
}

// Outputs
output resourceGroupName string = rg.name
output keyVaultName string = keyVault.outputs.keyVaultName
output keyVaultUri string = keyVault.outputs.keyVaultUri
output appConfigurationName string = appConfig.outputs.appConfigurationName
output appConfigurationEndpoint string = appConfig.outputs.endpoint
output webAppName string = webApp.outputs.webAppName
output webAppUrl string = webApp.outputs.webAppUrl
output webAppPrincipalId string = webApp.outputs.webAppPrincipalId
output appServicePlanId string = appServicePlan.outputs.appServicePlanId
output serviceBusNamespace string = enableServiceBus ? serviceBus.outputs.serviceBusNamespace : ''
output serviceBusConnectionString string = enableServiceBus ? serviceBus.outputs.connectionStringKey : ''
output storageAccountName string = storage.outputs.storageAccountName
