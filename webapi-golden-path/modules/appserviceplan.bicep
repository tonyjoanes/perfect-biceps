@description('The location for the App Service Plan')
param location string

@description('Environment name')
param environment string

@description('Application name')
param appName string

@description('Tags to apply to the resource')
param tags object = {}

@description('App Service Plan SKU name')
@allowed([
  'F1'   // Free
  'D1'   // Shared
  'B1'   // Basic
  'B2'
  'B3'
  'S1'   // Standard
  'S2'
  'S3'
  'P1v2' // Premium V2
  'P2v2'
  'P3v2'
  'P1v3' // Premium V3
  'P2v3'
  'P3v3'
])
param skuName string = 'B1'

@description('App Service Plan SKU capacity (number of instances)')
@minValue(1)
@maxValue(30)
param skuCapacity int = 1

@description('Operating system')
@allowed([
  'Windows'
  'Linux'
])
param operatingSystem string = 'Linux'

var appServicePlanName = 'asp-${appName}-${environment}-${uniqueString(resourceGroup().id)}'

resource appServicePlan 'Microsoft.Web/serverfarms@2023-01-01' = {
  name: appServicePlanName
  location: location
  tags: tags
  sku: {
    name: skuName
    capacity: skuCapacity
  }
  properties: {
    reserved: operatingSystem == 'Linux' ? true : false
  }
  kind: operatingSystem == 'Linux' ? 'linux' : ''
}

output appServicePlanId string = appServicePlan.id
output appServicePlanName string = appServicePlan.name
