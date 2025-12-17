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
module keyVault 'modules/keyvault.bicep' = {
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
module appConfig 'modules/appconfiguration.bicep' = {
  scope: rg
  name: 'appConfig-deployment'
  params: {
    location: location
    environment: environment
    appName: appName
    tags: tags
  }
}

// Deploy Storage Account (required for Function App)
module storage 'modules/storage.bicep' = {
  scope: rg
  name: 'storage-deployment'
  params: {
    location: location
    environment: environment
    appName: appName
    tags: tags
  }
}

// Deploy Function App with Managed Identity
module functionApp 'modules/functionapp.bicep' = {
  scope: rg
  name: 'functionApp-deployment'
  params: {
    location: location
    environment: environment
    appName: appName
    storageAccountName: storage.outputs.storageAccountName
    appConfigurationEndpoint: appConfig.outputs.endpoint
    keyVaultName: keyVault.outputs.keyVaultName
    tags: tags
  }
}

// Grant Function App access to Key Vault
module keyVaultAccess 'modules/keyvault-access.bicep' = {
  scope: rg
  name: 'keyVaultAccess-deployment'
  params: {
    keyVaultName: keyVault.outputs.keyVaultName
    principalId: functionApp.outputs.functionAppPrincipalId
  }
}

// Grant Function App access to App Configuration
module appConfigAccess 'modules/appconfiguration-access.bicep' = {
  scope: rg
  name: 'appConfigAccess-deployment'
  params: {
    appConfigurationName: appConfig.outputs.appConfigurationName
    principalId: functionApp.outputs.functionAppPrincipalId
  }
}

// Outputs
output resourceGroupName string = rg.name
output keyVaultName string = keyVault.outputs.keyVaultName
output keyVaultUri string = keyVault.outputs.keyVaultUri
output appConfigurationName string = appConfig.outputs.appConfigurationName
output appConfigurationEndpoint string = appConfig.outputs.endpoint
output functionAppName string = functionApp.outputs.functionAppName
output functionAppUrl string = functionApp.outputs.functionAppUrl
output functionAppPrincipalId string = functionApp.outputs.functionAppPrincipalId
output storageAccountName string = storage.outputs.storageAccountName
