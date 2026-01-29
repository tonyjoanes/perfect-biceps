@description('The name of the Service Bus namespace')
param serviceBusNamespace string

@description('The principal ID to grant access to')
param principalId string

@description('The type of principal (ServicePrincipal, User, Group)')
param principalType string = 'ServicePrincipal'

@description('Grant sender role (ability to send messages)')
param grantSenderRole bool = true

@description('Grant receiver role (ability to receive messages)')
param grantReceiverRole bool = true

// Service Bus Data Sender role definition ID
var serviceBusDataSenderRoleId = '69a216fc-b8fb-44d8-bc22-1f3c2cd27a39'

// Service Bus Data Receiver role definition ID
var serviceBusDataReceiverRoleId = '4f6d3b9b-027b-4f4c-9142-0e5a2a2247e0'

resource serviceBus 'Microsoft.ServiceBus/namespaces@2022-10-01-preview' existing = {
  name: serviceBusNamespace
}

// Grant Service Bus Data Sender role
resource senderRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (grantSenderRole) {
  name: guid(serviceBus.id, principalId, serviceBusDataSenderRoleId)
  scope: serviceBus
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', serviceBusDataSenderRoleId)
    principalId: principalId
    principalType: principalType
  }
}

// Grant Service Bus Data Receiver role
resource receiverRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (grantReceiverRole) {
  name: guid(serviceBus.id, principalId, serviceBusDataReceiverRoleId)
  scope: serviceBus
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', serviceBusDataReceiverRoleId)
    principalId: principalId
    principalType: principalType
  }
}

output senderRoleAssignmentId string = grantSenderRole ? senderRoleAssignment.id : ''
output receiverRoleAssignmentId string = grantReceiverRole ? receiverRoleAssignment.id : ''
