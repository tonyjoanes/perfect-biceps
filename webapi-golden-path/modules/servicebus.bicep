@description('The location for Service Bus')
param location string

@description('Environment name')
param environment string

@description('Application name')
param appName string

@description('Tags to apply to the resource')
param tags object = {}

@description('Service Bus SKU')
@allowed([
  'Basic'
  'Standard'
  'Premium'
])
param skuName string = 'Standard'

@description('Service Bus SKU tier')
@allowed([
  'Basic'
  'Standard'
  'Premium'
])
param skuTier string = 'Standard'

@description('Topics to create in the Service Bus namespace')
param topics array = []

var serviceBusNamespaceName = 'sb-${appName}-${environment}-${uniqueString(resourceGroup().id)}'

resource serviceBusNamespace 'Microsoft.ServiceBus/namespaces@2022-10-01-preview' = {
  name: serviceBusNamespaceName
  location: location
  tags: tags
  sku: {
    name: skuName
    tier: skuTier
  }
  properties: {
    minimumTlsVersion: '1.2'
    publicNetworkAccess: 'Enabled'
    disableLocalAuth: false // Set to true if you want RBAC-only access
    zoneRedundant: skuName == 'Premium' ? true : false
  }
}

// Create topics
resource serviceBusTopics 'Microsoft.ServiceBus/namespaces/topics@2022-10-01-preview' = [for topic in topics: {
  parent: serviceBusNamespace
  name: topic.name
  properties: {
    maxMessageSizeInKilobytes: topic.?maxMessageSizeInKilobytes ?? 256
    defaultMessageTimeToLive: 'P14D' // 14 days
    maxSizeInMegabytes: 1024
    requiresDuplicateDetection: topic.?requiresDuplicateDetection ?? false
    duplicateDetectionHistoryTimeWindow: 'PT10M'
    enableBatchedOperations: topic.?enableBatchedOperations ?? true
    status: 'Active'
    supportOrdering: false
    autoDeleteOnIdle: 'P10675199DT2H48M5.4775807S' // Max value
    enablePartitioning: false
  }
}]

// Create default subscription for each topic
resource serviceBusSubscriptions 'Microsoft.ServiceBus/namespaces/topics/subscriptions@2022-10-01-preview' = [for (topic, i) in topics: {
  parent: serviceBusTopics[i]
  name: 'default-subscription'
  properties: {
    lockDuration: 'PT1M'
    requiresSession: false
    defaultMessageTimeToLive: 'P14D'
    deadLetteringOnMessageExpiration: true
    maxDeliveryCount: 10
    status: 'Active'
    enableBatchedOperations: true
    autoDeleteOnIdle: 'P10675199DT2H48M5.4775807S'
  }
}]

// Get connection string (for backwards compatibility, prefer managed identity)
var connectionStringKey = 'RootManageSharedAccessKey'

output serviceBusNamespace string = serviceBusNamespace.name
output serviceBusNamespaceId string = serviceBusNamespace.id
output serviceBusFqdn string = '${serviceBusNamespace.name}.servicebus.windows.net'
output connectionStringKey string = connectionStringKey
output topicNames array = [for (topic, i) in topics: serviceBusTopics[i].name]
