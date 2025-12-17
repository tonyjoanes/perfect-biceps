# Azure Function App Golden Path - Bicep Templates

A reusable, parameterized Bicep template for deploying Azure Function Apps with App Configuration and Key Vault access following best practices.

## Architecture

This template deploys the following Azure resources:

- **Resource Group**: Container for all resources
- **Key Vault**: Secure secrets storage with RBAC enabled
- **App Configuration**: Centralized configuration management
- **Storage Account**: Required for Azure Functions runtime
- **Function App**: Serverless compute with:
  - System-assigned managed identity
  - Linux-based hosting
  - Application Insights integration
  - Secure access to Key Vault and App Configuration via RBAC

## Features

- **Fully Parameterized**: Customize deployments via parameters file
- **Managed Identity**: No credentials stored in code - uses Azure RBAC
- **Security Best Practices**:
  - HTTPS only
  - TLS 1.2 minimum
  - RBAC-based access (no access keys)
  - Soft delete enabled on Key Vault
  - No public blob access on storage
- **Multi-Environment Support**: dev, test, prod configurations
- **Modular Design**: Reusable modules for each resource type

## Prerequisites

- Azure CLI installed and authenticated
- Appropriate Azure subscription permissions
- Bicep CLI (comes with Azure CLI)

## Quick Start

### 1. Clone or copy the template structure

```bash
bicep-templates/
├── main.bicep                              # Main orchestration file
├── main.parameters.json                    # Parameters template
└── modules/
    ├── appconfiguration.bicep             # App Configuration module
    ├── appconfiguration-access.bicep      # App Config RBAC
    ├── functionapp.bicep                  # Function App module
    ├── keyvault.bicep                     # Key Vault module
    ├── keyvault-access.bicep              # Key Vault RBAC
    └── storage.bicep                      # Storage Account module
```

### 2. Customize Parameters

Edit `main.parameters.json`:

```json
{
  "parameters": {
    "resourceGroupName": {
      "value": "rg-myapp-dev"
    },
    "location": {
      "value": "eastus"
    },
    "environment": {
      "value": "dev"
    },
    "appName": {
      "value": "myapp"
    }
  }
}
```

### 3. Deploy

```bash
# Login to Azure
az login

# Set your subscription (if needed)
az account set --subscription "your-subscription-id"

# Deploy at subscription scope
az deployment sub create \
  --location eastus \
  --template-file main.bicep \
  --parameters main.parameters.json
```

## Parameters Reference

### Required Parameters

| Parameter | Type | Description | Example |
|-----------|------|-------------|---------|
| `resourceGroupName` | string | Name of the resource group to create | `rg-myapp-dev` |
| `appName` | string | Application name (3-10 chars) | `myapp` |

### Optional Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `location` | string | `eastus` | Azure region for resources |
| `environment` | string | `dev` | Environment (dev/test/prod) |
| `tags` | object | See file | Resource tags |

## Module-Specific Customization

Each module has additional optional parameters for fine-tuning:

### Key Vault (`modules/keyvault.bicep`)
- `skuName`: standard or premium
- `enableSoftDelete`: true/false
- `softDeleteRetentionInDays`: 7-90 days
- `enablePurgeProtection`: true/false
- `enableRbacAuthorization`: true/false

### App Configuration (`modules/appconfiguration.bicep`)
- `skuName`: free or standard
- `disableLocalAuth`: true/false

### Storage Account (`modules/storage.bicep`)
- `skuName`: Standard_LRS, Standard_GRS, etc.
- `kind`: Storage, StorageV2, BlobStorage

### Function App (`modules/functionapp.bicep`)
- `runtime`: dotnet, dotnet-isolated, node, python, java
- `runtimeVersion`: e.g., "8.0" for .NET
- `appServicePlanSku`: Y1 (Consumption), EP1-EP3 (Premium)

## Outputs

After deployment, you'll get these outputs:

- `resourceGroupName`: Created resource group name
- `keyVaultName`: Key Vault name
- `keyVaultUri`: Key Vault URI
- `appConfigurationName`: App Configuration name
- `appConfigurationEndpoint`: App Configuration endpoint
- `functionAppName`: Function App name
- `functionAppUrl`: Function App URL
- `functionAppPrincipalId`: Managed identity principal ID
- `storageAccountName`: Storage account name

## Usage Examples

### Deploy to Development Environment

```bash
az deployment sub create \
  --location eastus \
  --template-file main.bicep \
  --parameters \
    resourceGroupName=rg-myapp-dev \
    appName=myapp \
    environment=dev \
    location=eastus
```

### Deploy to Production with Premium Plan

Create `prod.parameters.json`:

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    "resourceGroupName": { "value": "rg-myapp-prod" },
    "location": { "value": "eastus" },
    "environment": { "value": "prod" },
    "appName": { "value": "myapp" }
  }
}
```

Then deploy:

```bash
az deployment sub create \
  --location eastus \
  --template-file main.bicep \
  --parameters prod.parameters.json
```

## Accessing Resources from Function App

Your Function App is pre-configured with managed identity access:

### Reading from App Configuration

```csharp
// The endpoint is already configured in app settings
var configEndpoint = Environment.GetEnvironmentVariable("AppConfiguration__Endpoint");
// Use Azure.Identity and Azure.Data.AppConfiguration SDK
```

### Reading from Key Vault

```csharp
// The vault URI is already configured in app settings
var vaultUri = Environment.GetEnvironmentVariable("KeyVault__VaultUri");
// Use Azure.Identity and Azure.Security.KeyVault.Secrets SDK
```

## Best Practices

1. **Never commit secrets**: Use parameters files for non-sensitive values only
2. **Use RBAC**: All access is via managed identity - no connection strings needed
3. **Tag resources**: Use consistent tagging strategy for cost management
4. **Environment separation**: Use separate resource groups per environment
5. **Naming conventions**: Resources use consistent naming with unique suffixes

## Cleanup

To delete all resources:

```bash
az group delete --name rg-myapp-dev --yes --no-wait
```

## Customization Guide

### Adding a New Module

1. Create `modules/myresource.bicep`
2. Add module reference in `main.bicep`
3. Wire up dependencies and outputs
4. Update this README

### Modifying Existing Resources

Edit the relevant module file in `modules/` directory. The main orchestration file will automatically use your changes.

## Troubleshooting

### Deployment Fails with Name Conflicts

Resource names include `uniqueString(resourceGroup().id)` to avoid conflicts. If deploying to a new resource group, this will generate new unique names.

### RBAC Permissions Not Working

Role assignments can take a few minutes to propagate. Wait 5-10 minutes and retry.

### Function App Can't Access Key Vault

Ensure:
1. Key Vault has RBAC enabled (`enableRbacAuthorization: true`)
2. The `keyvault-access.bicep` module is deployed
3. Function App has system-assigned managed identity enabled

## Contributing

To improve this template:
1. Test changes in a dev environment
2. Update parameter documentation
3. Follow existing naming conventions
4. Update this README

## License

This is a reference template - customize for your needs.
