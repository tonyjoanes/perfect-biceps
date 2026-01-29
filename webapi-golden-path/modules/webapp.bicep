@description('The location for the Web App')
param location string

@description('Environment name')
param environment string

@description('Application name')
param appName string

@description('App Service Plan resource ID')
param appServicePlanId string

@description('App Configuration endpoint')
param appConfigurationEndpoint string

@description('Key Vault name')
param keyVaultName string

@description('Service Bus namespace (optional)')
param serviceBusNamespace string = ''

@description('Enable Service Bus integration')
param enableServiceBus bool = false

@description('Tags to apply to the resource')
param tags object = {}

@description('Runtime stack')
@allowed([
  'DOTNETCORE|8.0'
  'DOTNETCORE|7.0'
  'DOTNETCORE|6.0'
  'NODE|20-lts'
  'NODE|18-lts'
  'PYTHON|3.11'
  'PYTHON|3.10'
])
param linuxFxVersion string = 'DOTNETCORE|8.0'

@description('Always On setting')
param alwaysOn bool = true

@description('Enable detailed error logging')
param detailedErrorLoggingEnabled bool = true

@description('Enable HTTP logging')
param httpLoggingEnabled bool = true

@description('Enable request tracing')
param requestTracingEnabled bool = true

var webAppName = 'app-${appName}-${environment}-${uniqueString(resourceGroup().id)}'
var applicationInsightsName = 'appi-${appName}-${environment}-${uniqueString(resourceGroup().id)}'

resource applicationInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: applicationInsightsName
  location: location
  tags: tags
  kind: 'web'
  properties: {
    Application_Type: 'web'
    Request_Source: 'rest'
  }
}

resource webApp 'Microsoft.Web/sites@2023-01-01' = {
  name: webAppName
  location: location
  tags: tags
  kind: 'app,linux'
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    serverFarmId: appServicePlanId
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: linuxFxVersion
      alwaysOn: alwaysOn
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      http20Enabled: true
      detailedErrorLoggingEnabled: detailedErrorLoggingEnabled
      httpLoggingEnabled: httpLoggingEnabled
      requestTracingEnabled: requestTracingEnabled
      appSettings: [
        {
          name: 'ASPNETCORE_ENVIRONMENT'
          value: environment == 'prod' ? 'Production' : (environment == 'test' ? 'Staging' : 'Development')
        }
        {
          name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
          value: applicationInsights.properties.ConnectionString
        }
        {
          name: 'ApplicationInsightsAgent_EXTENSION_VERSION'
          value: '~3'
        }
        {
          name: 'AppConfiguration__Endpoint'
          value: appConfigurationEndpoint
        }
        {
          name: 'KeyVault__VaultUri'
          value: 'https://${keyVaultName}${az.environment().suffixes.keyvaultDns}/'
        }
        {
          name: 'ServiceBus__Namespace'
          value: enableServiceBus ? '${serviceBusNamespace}.servicebus.windows.net' : ''
        }
        {
          name: 'ServiceBus__Enabled'
          value: string(enableServiceBus)
        }
      ]
      cors: {
        allowedOrigins: [
          'https://portal.azure.com'
        ]
        supportCredentials: false
      }
      healthCheckPath: '/health'
    }
  }
}

// Enable App Service Logs
resource webAppLogs 'Microsoft.Web/sites/config@2023-01-01' = {
  name: 'logs'
  parent: webApp
  properties: {
    applicationLogs: {
      fileSystem: {
        level: 'Warning'
      }
    }
    httpLogs: {
      fileSystem: {
        retentionInMb: 35
        retentionInDays: 7
        enabled: true
      }
    }
    failedRequestsTracing: {
      enabled: true
    }
    detailedErrorMessages: {
      enabled: true
    }
  }
}

output webAppName string = webApp.name
output webAppUrl string = 'https://${webApp.properties.defaultHostName}'
output webAppPrincipalId string = webApp.identity.principalId
output webAppId string = webApp.id
output applicationInsightsName string = applicationInsights.name
output applicationInsightsConnectionString string = applicationInsights.properties.ConnectionString
