targetScope = 'subscription'

param location string = 'uaecentral'
param orgPrefix string = 'ent'
param env string = 'prod'
param onPremGatewayPublicIp string
param onPremBgpAsn int = 65100
param onPremBgpPeerIp string = '169.254.21.2'
param azureBgpAsn int = 65515
@secure()
param vpnSharedKey string

resource rgHub 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-${orgPrefix}-hub-${env}'
  location: location
}

resource rgSpoke 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-${orgPrefix}-spoke-${env}'
  location: location
}

module hubNet './modules-hub.bicep' = {
  name: 'deploy-hub-transit'
  scope: rgHub
  params: {
    location: location
    orgPrefix: orgPrefix
    env: env
    onPremGatewayPublicIp: onPremGatewayPublicIp
    onPremBgpAsn: onPremBgpAsn
    onPremBgpPeerIp: onPremBgpPeerIp
    azureBgpAsn: azureBgpAsn
    vpnSharedKey: vpnSharedKey
  }
}

module spokeNet './modules-spoke.bicep' = {
  name: 'deploy-spoke-workload'
  scope: rgSpoke
  params: {
    location: location
    orgPrefix: orgPrefix
    env: env
    hubVnetId: hubNet.outputs.hubVnetId
  }
}
