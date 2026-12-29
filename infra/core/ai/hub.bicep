@description('The Azure AI Foundry Hub Resource name')
param name string
@description('The display name of the Azure AI Foundry Hub Resource')
param displayName string = name
@description('The storage account ID to use for the Azure AI Foundry Hub Resource')
param storageAccountId string
@description('The key vault ID to use for the Azure AI Foundry Hub Resource')
param keyVaultId string
@description('The application insights ID to use for the Azure AI Foundry Hub Resource')
param applicationInsightsId string = ''
@description('The container registry ID to use for the Azure AI Foundry Hub Resource')
param containerRegistryId string = ''
@description('The OpenAI Cognitive Services account name to use for the Azure AI Foundry Hub Resource')
param openAiName string
@description('The OpenAI Cognitive Services account connection name to use for the Azure AI Foundry Hub Resource')
param openAiConnectionName string
@description('The Azure Cognitive Search service name to use for the Azure AI Foundry Hub Resource')
param aiSearchName string = ''
@description('The Azure Cognitive Search service connection name to use for the Azure AI Foundry Hub Resource')
param aiSearchConnectionName string

@description('The SKU name to use for the Azure AI Foundry Hub Resource')
param skuName string = 'Basic'
@description('The SKU tier to use for the Azure AI Foundry Hub Resource')
@allowed(['Basic', 'Free', 'Premium', 'Standard'])
param skuTier string = 'Basic'
@description('The public network access setting to use for the Azure AI Foundry Hub Resource')
@allowed(['Enabled','Disabled'])
param publicNetworkAccess string = 'Enabled'

param location string = resourceGroup().location
param tags object = {}

resource hub 'Microsoft.MachineLearningServices/workspaces@2024-10-01' = {
  name: name
  location: location
  tags: tags
  sku: {
    name: skuName
    tier: skuTier
  }
  kind: 'Hub'
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    friendlyName: displayName
    storageAccount: storageAccountId
    keyVault: keyVaultId
    applicationInsights: !empty(applicationInsightsId) ? applicationInsightsId : null
    containerRegistry: !empty(containerRegistryId) ? containerRegistryId : null
    hbiWorkspace: false
    managedNetwork: {
      isolationMode: 'Disabled'
    }
    v1LegacyMode: false
    publicNetworkAccess: publicNetworkAccess
  }

  resource contentSafetyDefaultEndpoint 'endpoints' = {
    name: 'Azure.ContentSafety'
    properties: {
      name: 'Azure.ContentSafety'
      endpointType: 'Azure.ContentSafety'
      associatedResourceId: openAi.id
    }
  }

  resource openAiConnection 'connections' = {
    name: openAiConnectionName
    properties: {
      category: 'AzureOpenAI'
      authType: 'ApiKey'
      isSharedToAll: true
      target: openAi.properties.endpoints['OpenAI Language Model Instance API']
      metadata: {
        ApiVersion: '2024-10-21'
        ApiType: 'azure'
        ResourceId: openAi.id
      }
      credentials: {
        key: openAi.listKeys().key1
      }
    }
  }

  resource searchConnection 'connections' =
    if (!empty(aiSearchName)) {
      name: aiSearchConnectionName
      properties: {
        category: 'CognitiveSearch'
        authType: 'ApiKey'
        isSharedToAll: true
        target: 'https://${search.name}.search.windows.net/'
        credentials: {
          key: !empty(aiSearchName) ? search.listAdminKeys().primaryKey : ''
        }
      }
    }
}

resource openAi 'Microsoft.CognitiveServices/accounts@2024-10-01' existing = {
  name: openAiName
}

resource search 'Microsoft.Search/searchServices@2025-05-01' existing =
  if (!empty(aiSearchName)) {
    name: aiSearchName
  }

output name string = hub.name
output id string = hub.id
output principalId string = hub.identity.principalId
