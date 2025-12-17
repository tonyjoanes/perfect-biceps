# Perfect Biceps 💪

**Reusable Azure Function App Infrastructure-as-Code Templates**

This repository provides production-ready, reusable Bicep templates for deploying secure Azure Function Apps following Microsoft's best practices. The same templates can be used across **development, test, and production** environments with just parameter changes.

## 🎯 Why "Reusable"?

These templates demonstrate the **DRY principle** (Don't Repeat Yourself) for infrastructure:

- ✅ **Same code, multiple environments**: Deploy to dev, test, prod with different parameters
- ✅ **Same code, multiple applications**: Reuse for different projects/teams
- ✅ **Same code, multiple regions**: Deploy to different Azure regions
- ✅ **Modular architecture**: Mix and match components as needed

## 🚀 Quick Start

### 1. Choose Your Environment

The repository includes example parameter files for each environment:

```bash
bicep-templates/
├── main.bicep                          # Core template (reusable)
├── parameters/
│   ├── dev.parameters.json            # Development settings
│   ├── test.parameters.json           # Test/QA settings
│   └── prod.parameters.json           # Production settings
```

### 2. Deploy to Any Environment

**Development:**
```bash
az deployment sub create \
  --location eastus \
  --template-file bicep-templates/main.bicep \
  --parameters bicep-templates/parameters/dev.parameters.json
```

**Test:**
```bash
az deployment sub create \
  --location eastus \
  --template-file bicep-templates/main.bicep \
  --parameters bicep-templates/parameters/test.parameters.json
```

**Production:**
```bash
az deployment sub create \
  --location eastus \
  --template-file bicep-templates/main.bicep \
  --parameters bicep-templates/parameters/prod.parameters.json
```

**See? Same template file, different parameters!** 🎉

## 📊 Environment Comparison

Here's how the same templates adapt to different environments:

| Aspect | Development | Test | Production |
|--------|-------------|------|------------|
| **Resource Group** | `rg-myapp-dev` | `rg-myapp-test` | `rg-myapp-prod` |
| **Function Plan** | Consumption (Y1) | Consumption (Y1) | Premium (EP1) |
| **Storage** | Standard LRS | Standard LRS | Standard GRS |
| **Key Vault SKU** | Standard | Standard | Premium |
| **App Config SKU** | Free | Standard | Standard |
| **Soft Delete** | 7 days | 30 days | 90 days |
| **Purge Protection** | ❌ Disabled | ✅ Enabled | ✅ Enabled |
| **Estimated Cost** | ~$15/month | ~$30/month | ~$200/month |

## 📝 Parameter Files Explained

### Development Environment (`dev.parameters.json`)

**Purpose**: Fast iteration, low cost, easy cleanup

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    "resourceGroupName": { "value": "rg-myapp-dev" },
    "location": { "value": "eastus" },
    "environment": { "value": "dev" },
    "appName": { "value": "myapp" },
    "functionAppSkuName": { "value": "Y1" },
    "storageSkuName": { "value": "Standard_LRS" },
    "keyVaultSkuName": { "value": "standard" },
    "appConfigSkuName": { "value": "free" },
    "enablePurgeProtection": { "value": false },
    "softDeleteRetentionDays": { "value": 7 }
  }
}
```

**Key Characteristics**:
- Minimal cost (Consumption plan)
- Fast provisioning
- Easy to delete and recreate
- No purge protection (can fully delete quickly)

---

### Test Environment (`test.parameters.json`)

**Purpose**: Pre-production validation, QA testing

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    "resourceGroupName": { "value": "rg-myapp-test" },
    "location": { "value": "eastus" },
    "environment": { "value": "test" },
    "appName": { "value": "myapp" },
    "functionAppSkuName": { "value": "Y1" },
    "storageSkuName": { "value": "Standard_LRS" },
    "keyVaultSkuName": { "value": "standard" },
    "appConfigSkuName": { "value": "standard" },
    "enablePurgeProtection": { "value": true },
    "softDeleteRetentionDays": { "value": 30 }
  }
}
```

**Key Characteristics**:
- Similar to dev but with production-like features
- Purge protection enabled (prevents accidental deletion)
- Standard App Configuration (unlimited requests)
- Longer soft delete retention

---

### Production Environment (`prod.parameters.json`)

**Purpose**: Live workloads, high availability, enterprise features

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    "resourceGroupName": { "value": "rg-myapp-prod" },
    "location": { "value": "eastus" },
    "environment": { "value": "prod" },
    "appName": { "value": "myapp" },
    "functionAppSkuName": { "value": "EP1" },
    "storageSkuName": { "value": "Standard_GRS" },
    "keyVaultSkuName": { "value": "premium" },
    "appConfigSkuName": { "value": "standard" },
    "enablePurgeProtection": { "value": true },
    "softDeleteRetentionDays": { "value": 90 },
    "functionAppAlwaysOn": { "value": true },
    "functionAppMinimumElasticInstanceCount": { "value": 1 }
  }
}
```

**Key Characteristics**:
- Premium App Service Plan (always-on, VNet support)
- Geo-redundant storage (disaster recovery)
- Premium Key Vault (HSM-backed keys)
- Maximum retention periods
- Pre-warmed instances for performance

## 🔄 Reusability Scenarios

### Scenario 1: Multiple Projects

Use the same templates for different applications by changing `appName`:

```bash
# Project A
az deployment sub create --parameters appName=projecta environment=dev

# Project B
az deployment sub create --parameters appName=projectb environment=dev

# Project C
az deployment sub create --parameters appName=projectc environment=dev
```

### Scenario 2: Multiple Regions

Deploy to different Azure regions for geo-distribution:

```bash
# East US
az deployment sub create --location eastus --parameters location=eastus

# West Europe
az deployment sub create --location westeurope --parameters location=westeurope

# Southeast Asia
az deployment sub create --location southeastasia --parameters location=southeastasia
```

### Scenario 3: Multiple Teams

Each team can use the same templates with their own resource groups:

```bash
# Team Alpha
--parameters resourceGroupName=rg-team-alpha-dev appName=alpha

# Team Beta
--parameters resourceGroupName=rg-team-beta-dev appName=beta

# Team Gamma
--parameters resourceGroupName=rg-team-gamma-dev appName=gamma
```

## 🏗️ What Gets Deployed

The templates create a complete, secure serverless infrastructure:

```mermaid
graph TB
    RG[Resource Group]
    KV[Key Vault + RBAC]
    AC[App Configuration + RBAC]
    SA[Storage Account]
    FA[Function App + Managed Identity]
    AI[Application Insights]

    RG --> KV
    RG --> AC
    RG --> SA
    RG --> FA
    RG --> AI
    FA -.Managed Identity.-> KV
    FA -.Managed Identity.-> AC
    FA --> SA
    FA --> AI
```

**Security Features**:
- 🔐 Managed Identity (no stored credentials)
- 🛡️ RBAC-based access control
- 🔒 HTTPS enforced, TLS 1.2 minimum
- 🔑 Key Vault for secrets
- ⚙️ App Configuration for settings

## 📚 Documentation

- **[Bicep Templates Documentation](./bicep-templates/README.md)** - Detailed technical documentation
- **[Module Reference](./bicep-templates/modules/)** - Individual component documentation
- **[Example Parameters](./bicep-templates/parameters/)** - Environment-specific configurations

## 🎓 Learning Path

**New to this repo?** Follow this order:

1. ✅ Read this README (you are here!)
2. ✅ Review the [Dev parameters file](./bicep-templates/parameters/dev.parameters.json)
3. ✅ Deploy to dev environment
4. ✅ Explore deployed resources in Azure Portal
5. ✅ Read the [detailed Bicep documentation](./bicep-templates/README.md)
6. ✅ Customize parameters for your needs
7. ✅ Deploy to test environment
8. ✅ Deploy to production environment

## 🛠️ Prerequisites

Before using these templates:

- ✅ Azure CLI installed ([Install Guide](https://docs.microsoft.com/cli/azure/install-azure-cli))
- ✅ Azure subscription with Contributor access
- ✅ Logged in: `az login`
- ✅ Correct subscription selected: `az account set --subscription "your-subscription-id"`

## 💡 Tips for Success

### Start Small
Begin with the dev environment. It's cheap, fast, and easy to delete if something goes wrong.

### Use What-If
Preview changes before deploying:
```bash
az deployment sub what-if \
  --location eastus \
  --template-file bicep-templates/main.bicep \
  --parameters bicep-templates/parameters/dev.parameters.json
```

### Validate First
Check your template syntax:
```bash
az bicep build --file bicep-templates/main.bicep
```

### Tag Everything
Use consistent tags for cost tracking:
```json
"tags": {
  "value": {
    "Environment": "dev",
    "Project": "myapp",
    "Owner": "team-alpha",
    "CostCenter": "engineering"
  }
}
```

### Save Outputs
Capture deployment outputs for later use:
```bash
az deployment sub create \
  --location eastus \
  --template-file bicep-templates/main.bicep \
  --parameters bicep-templates/parameters/dev.parameters.json \
  > deployment-output.json
```

## 🧹 Cleanup

### Delete an Environment
```bash
# Delete dev
az group delete --name rg-myapp-dev --yes --no-wait

# Delete test
az group delete --name rg-myapp-test --yes --no-wait

# Delete prod (be careful!)
az group delete --name rg-myapp-prod --yes --no-wait
```

**Note**: Resources with purge protection (test/prod) will be soft-deleted and require manual purging after the retention period.

## 🤝 Contributing

Have ideas to improve these templates? Contributions welcome!

1. Fork the repository
2. Create a feature branch
3. Test your changes in a dev environment
4. Submit a pull request

## 📖 Additional Resources

- [Azure Functions Documentation](https://docs.microsoft.com/azure/azure-functions/)
- [Bicep Language Reference](https://docs.microsoft.com/azure/azure-resource-manager/bicep/)
- [Azure Key Vault Best Practices](https://docs.microsoft.com/azure/key-vault/general/best-practices)
- [Managed Identity Overview](https://docs.microsoft.com/azure/active-directory/managed-identities-azure-resources/overview)

## 📄 License

This is a reference template - customize and use for your needs.

---

**Ready to deploy?** Start with the dev environment:

```bash
az deployment sub create \
  --location eastus \
  --template-file bicep-templates/main.bicep \
  --parameters bicep-templates/parameters/dev.parameters.json
```

**Questions?** Check the [detailed documentation](./bicep-templates/README.md) or open an issue.
