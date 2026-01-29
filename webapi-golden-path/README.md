# C# Web API Golden Path - Bicep Templates

A comprehensive, reusable Bicep template for deploying C# Web APIs on Azure with Service Bus messaging, App Configuration, and Key Vault following best practices.

## Architecture

This template deploys a production-ready Web API infrastructure with:

- **Resource Group**: Container for all resources
- **Key Vault**: Secure secrets storage with RBAC enabled
- **App Configuration**: Centralized configuration management
- **Storage Account**: For diagnostics and logging
- **App Service Plan**: Configurable hosting plan (Free to Premium)
- **Web App (App Service)**: Linux-based .NET Web API with:
  - System-assigned managed identity
  - Application Insights integration
  - Health check endpoint configured
  - Detailed logging enabled
- **Service Bus** (Optional): Enterprise messaging with:
  - Configurable topics and subscriptions
  - RBAC-based access
  - Support for pub/sub patterns

## Features

### Core Capabilities
- **Production-Ready**: Pre-configured with health checks, logging, and monitoring
- **Fully Parameterized**: Customize everything via parameters file
- **Managed Identity**: Zero credentials in code - pure RBAC
- **Optional Service Bus**: Enable/disable messaging as needed
- **Flexible Topics**: Define any number of Service Bus topics

### Security Best Practices
- HTTPS only with TLS 1.2 minimum
- RBAC-based access (no connection strings needed)
- System-assigned managed identity
- Soft delete enabled on Key Vault
- FTP disabled
- Detailed error logging for diagnostics

### Developer Experience
- Pre-configured ASPNETCORE_ENVIRONMENT settings
- Application Insights auto-instrumentation
- Health check endpoint at `/health`
- CORS pre-configured for Azure Portal
- Multiple runtime stack options (.NET, Node, Python)

## Prerequisites

- Azure CLI installed and authenticated
- Appropriate Azure subscription permissions
- .NET 8 SDK (or your preferred runtime)

## Quick Start

### 1. Review Template Structure

```bash
webapi-golden-path/
├── main.bicep                          # Main orchestration file
├── main.parameters.json                # Parameters template
├── README.md                           # This file
└── modules/
    ├── appserviceplan.bicep           # App Service Plan
    ├── webapp.bicep                   # Web App + App Insights
    ├── servicebus.bicep               # Service Bus + Topics
    └── servicebus-access.bicep        # Service Bus RBAC
```

### 2. Customize Parameters

Edit `main.parameters.json`:

```json
{
  "parameters": {
    "resourceGroupName": {
      "value": "rg-mywebapi-dev"
    },
    "appName": {
      "value": "mywebapi"
    },
    "environment": {
      "value": "dev"
    },
    "enableServiceBus": {
      "value": true
    },
    "serviceBusTopics": {
      "value": [
        {
          "name": "orders",
          "maxMessageSizeInKilobytes": 256,
          "requiresDuplicateDetection": false,
          "enableBatchedOperations": true
        }
      ]
    }
  }
}
```

### 3. Deploy

```bash
# Login to Azure
az login

# Set subscription
az account set --subscription "your-subscription-id"

# Deploy
az deployment sub create \
  --location eastus \
  --template-file main.bicep \
  --parameters main.parameters.json
```

## Parameters Reference

### Required Parameters

| Parameter | Type | Description | Example |
|-----------|------|-------------|---------|
| `resourceGroupName` | string | Resource group name | `rg-mywebapi-dev` |
| `appName` | string | Application name (3-10 chars) | `myapi` |

### Optional Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `location` | string | `eastus` | Azure region |
| `environment` | string | `dev` | Environment (dev/test/prod) |
| `enableServiceBus` | bool | `true` | Enable Service Bus deployment |
| `serviceBusTopics` | array | See file | Topics to create |
| `tags` | object | See file | Resource tags |

## Service Bus Topics Configuration

Define topics in your parameters file:

```json
"serviceBusTopics": {
  "value": [
    {
      "name": "orders",
      "maxMessageSizeInKilobytes": 256,
      "requiresDuplicateDetection": false,
      "enableBatchedOperations": true
    },
    {
      "name": "notifications",
      "maxMessageSizeInKilobytes": 256,
      "requiresDuplicateDetection": true,
      "enableBatchedOperations": true
    }
  ]
}
```

Each topic automatically gets a `default-subscription` with:
- 10 max delivery attempts
- Dead-letter queue enabled
- 14-day message TTL

## Module Customization

### App Service Plan (`modules/appserviceplan.bicep`)

```bicep
skuName: 'B1' | 'S1' | 'P1v3' | etc.
skuCapacity: 1-30
operatingSystem: 'Windows' | 'Linux'
```

### Web App (`modules/webapp.bicep`)

```bicep
linuxFxVersion: 'DOTNETCORE|8.0' | 'NODE|20-lts' | etc.
alwaysOn: true | false
detailedErrorLoggingEnabled: true | false
```

### Service Bus (`modules/servicebus.bicep`)

```bicep
skuName: 'Basic' | 'Standard' | 'Premium'
topics: array of topic configurations
```

## Outputs

After deployment:

```bash
# Get outputs
az deployment sub show \
  --name <deployment-name> \
  --query properties.outputs
```

Available outputs:
- `webAppName`: Web App name
- `webAppUrl`: Web App HTTPS URL
- `serviceBusNamespace`: Service Bus namespace name
- `keyVaultName`: Key Vault name
- `appConfigurationEndpoint`: App Configuration endpoint

## Usage in Your C# Web API

### 1. Add NuGet Packages

```bash
dotnet add package Azure.Identity
dotnet add package Azure.Messaging.ServiceBus
dotnet add package Azure.Extensions.AspNetCore.Configuration.Secrets
dotnet add package Azure.Data.AppConfiguration.AspNetCore
```

### 2. Configure App Settings (Program.cs)

```csharp
var builder = WebApplication.CreateBuilder(args);

// Add App Configuration
var appConfigEndpoint = builder.Configuration["AppConfiguration__Endpoint"];
if (!string.IsNullOrEmpty(appConfigEndpoint))
{
    builder.Configuration.AddAzureAppConfiguration(options =>
    {
        options.Connect(new Uri(appConfigEndpoint), new DefaultAzureCredential());
    });
}

// Add Key Vault
var keyVaultUri = builder.Configuration["KeyVault__VaultUri"];
if (!string.IsNullOrEmpty(keyVaultUri))
{
    builder.Configuration.AddAzureKeyVault(
        new Uri(keyVaultUri),
        new DefaultAzureCredential());
}

// Add Application Insights
builder.Services.AddApplicationInsightsTelemetry();
```

### 3. Use Service Bus

```csharp
// Register Service Bus client
builder.Services.AddSingleton(sp =>
{
    var config = sp.GetRequiredService<IConfiguration>();
    var fullyQualifiedNamespace = config["ServiceBus__Namespace"];
    return new ServiceBusClient(fullyQualifiedNamespace, new DefaultAzureCredential());
});

// Send messages
public class OrderService
{
    private readonly ServiceBusClient _serviceBusClient;

    public OrderService(ServiceBusClient serviceBusClient)
    {
        _serviceBusClient = serviceBusClient;
    }

    public async Task PublishOrderAsync(Order order)
    {
        var sender = _serviceBusClient.CreateSender("orders");
        var message = new ServiceBusMessage(JsonSerializer.Serialize(order));
        await sender.SendMessageAsync(message);
    }
}
```

### 4. Add Health Check Endpoint

```csharp
builder.Services.AddHealthChecks()
    .AddAzureServiceBusTopic(/* config */);

var app = builder.Build();

app.MapHealthChecks("/health");
```

## Deployment Scenarios

### Simple API without Service Bus

```json
{
  "enableServiceBus": {
    "value": false
  }
}
```

### API with Multiple Topics

```json
{
  "enableServiceBus": {
    "value": true
  },
  "serviceBusTopics": {
    "value": [
      { "name": "orders", "maxMessageSizeInKilobytes": 256 },
      { "name": "inventory", "maxMessageSizeInKilobytes": 256 },
      { "name": "shipping", "maxMessageSizeInKilobytes": 256 },
      { "name": "notifications", "maxMessageSizeInKilobytes": 256 }
    ]
  }
}
```

### Production Deployment

Create `prod.parameters.json`:

```json
{
  "parameters": {
    "resourceGroupName": { "value": "rg-mywebapi-prod" },
    "environment": { "value": "prod" },
    "appName": { "value": "myapi" },
    "location": { "value": "eastus" }
  }
}
```

Deploy with different App Service Plan SKU by modifying the module parameter.

## Environment-Specific Configuration

The Web App automatically sets `ASPNETCORE_ENVIRONMENT`:
- `dev` → `Development`
- `test` → `Staging`
- `prod` → `Production`

Use this in your `appsettings.{Environment}.json` files.

## Monitoring and Diagnostics

### Application Insights

Pre-configured connection string is available in app settings. Telemetry flows automatically.

### App Service Logs

Logs are enabled with 7-day retention:
- HTTP logs
- Failed request tracing
- Detailed error messages
- Application logs (Warning level)

Access logs:

```bash
az webapp log tail --name <webapp-name> --resource-group <rg-name>
```

## Best Practices

### Security
1. Use managed identity for all Azure service connections
2. Store secrets in Key Vault, configuration in App Configuration
3. Never commit connection strings or keys
4. Enable Advanced Threat Protection on Service Bus (Premium tier)

### Scalability
1. Use Premium App Service Plan for production (auto-scale support)
2. Consider Service Bus Premium for high throughput
3. Implement proper retry policies and circuit breakers
4. Use Service Bus sessions for ordered message processing

### Development Workflow
1. Use separate resource groups per environment
2. Tag resources consistently
3. Use Infrastructure as Code (this template!)
4. Implement CI/CD with Azure DevOps or GitHub Actions

## Troubleshooting

### Web App Can't Access Key Vault

**Issue**: 403 Forbidden when accessing secrets

**Solution**:
1. Verify managed identity is enabled
2. Check RBAC role assignment (Key Vault Secrets User)
3. Wait 5-10 minutes for role propagation

### Service Bus Connection Fails

**Issue**: UnauthorizedAccessException

**Solution**:
1. Verify Service Bus RBAC roles are assigned
2. Use correct namespace format: `{namespace}.servicebus.windows.net`
3. Ensure `DefaultAzureCredential` is used, not connection strings

### Deployment Name Conflicts

**Issue**: Resource names already exist

**Solution**: Resources use `uniqueString(resourceGroup().id)` - deploy to a new resource group or change `appName` parameter.

## Advanced Customization

### Adding Custom Topics via Bicep

Edit the `serviceBusTopics` parameter in your deployment:

```bicep
param serviceBusTopics array = [
  {
    name: 'custom-topic'
    maxMessageSizeInKilobytes: 1024  // Larger messages
    requiresDuplicateDetection: true  // Enable dedup
    enableBatchedOperations: true
  }
]
```

### Enabling CORS for Specific Origins

Edit `modules/webapp.bicep`:

```bicep
cors: {
  allowedOrigins: [
    'https://yourdomain.com'
    'https://app.yourdomain.com'
  ]
  supportCredentials: true
}
```

### Adding Custom App Settings

Edit `modules/webapp.bicep` and add to `appSettings` array:

```bicep
{
  name: 'MyCustomSetting'
  value: 'MyValue'
}
```

## Sample Project Structure

Your C# Web API project should follow this structure:

```
MyWebApi/
├── Controllers/
│   ├── OrdersController.cs
│   └── HealthController.cs
├── Services/
│   ├── OrderService.cs
│   └── ServiceBusPublisher.cs
├── Models/
│   └── Order.cs
├── Program.cs
├── appsettings.json
├── appsettings.Development.json
└── MyWebApi.csproj
```

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Deploy Web API

on:
  push:
    branches: [ main ]

jobs:
  deploy-infra:
    runs-on: ubuntu-latest
    steps:
      - uses: azure/login@v1
        with:
          creds: ${{ secrets.AZURE_CREDENTIALS }}

      - name: Deploy Bicep
        run: |
          az deployment sub create \
            --location eastus \
            --template-file webapi-golden-path/main.bicep \
            --parameters webapi-golden-path/main.parameters.json
```

## Cost Optimization

- **Dev**: Use B1 App Service Plan + Standard Service Bus
- **Test**: Use S1 App Service Plan + Standard Service Bus
- **Prod**: Use P1v3 App Service Plan + Premium Service Bus (if high throughput needed)

Estimated monthly costs (East US):
- Dev: ~$13-30/month
- Prod (Basic): ~$70-100/month
- Prod (Premium): ~$150-400/month

## Cleanup

Remove all resources:

```bash
az group delete --name rg-mywebapi-dev --yes --no-wait
```

## Contributing

To extend this template:
1. Add new modules to `modules/` directory
2. Reference them in `main.bicep`
3. Document parameters in this README
4. Test in dev environment first

## Support

For issues or questions:
1. Review the troubleshooting section
2. Check Azure documentation
3. Review Service Bus best practices

## License

This is a reference template - customize for your needs.
