@description('The location for App Configuration')
param location string

@description('Environment name')
param environment string

@description('Application name')
param appName string

@description('Tags to apply to the resource')
param tags object = {}

@description('SKU name for App Configuration')
@allowed([
  'free'
  'standard'
])
param skuName string = 'standard'

@description('Disable local authentication (use RBAC only)')
param disableLocalAuth bool = true

var appConfigName = 'appconfig-${appName}-${environment}-${uniqueString(resourceGroup().id)}'

resource appConfiguration 'Microsoft.AppConfiguration/configurationStores@2023-03-01' = {
  name: appConfigName
  location: location
  tags: tags
  sku: {
    name: skuName
  }
  properties: {
    disableLocalAuth: disableLocalAuth
    enablePurgeProtection: false
  }
}

output appConfigurationName string = appConfiguration.name
output endpoint string = appConfiguration.properties.endpoint
output resourceId string = appConfiguration.id
