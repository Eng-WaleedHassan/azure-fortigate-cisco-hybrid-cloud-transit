param location string
param orgPrefix string
param env string
param hubVnetId string

resource appNsg 'Microsoft.Network/networkSecurityGroups@2023-11-01' = {
  name: 'nsg-${orgPrefix}-spoke-app-${env}'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-OnPrem-HTTPS-LDAPS'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRanges: ['443', '636']
          sourceAddressPrefix: '10.10.0.0/16'
          destinationAddressPrefix: '10.21.1.0/24'
        }
      }
      {
        name: 'Deny-Internet-RDP-SSH'
        properties: {
          priority: 4000
          direction: 'Inbound'
          access: 'Deny'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRanges: ['22', '3389', '445']
          sourceAddressPrefix: 'Internet'
          destinationAddressPrefix: '*'
        }
      }
    ]
  }
}

resource spokeVnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: 'vnet-${orgPrefix}-spoke-${env}'
  location: location
  properties: {
    addressSpace: { addressPrefixes: ['10.21.0.0/16'] }
    subnets: [
      {
        name: 'snet-prod-app'
        properties: {
          addressPrefix: '10.21.1.0/24'
          networkSecurityGroup: { id: appNsg.id }
        }
      }
      {
        name: 'snet-prod-pe'
        properties: {
          addressPrefix: '10.21.2.0/24'
          privateEndpointNetworkPolicies: 'Disabled'
        }
      }
    ]
  }
}

resource peerToHub 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2023-11-01' = {
  parent: spokeVnet
  name: 'peer-spoke-to-hub'
  properties: {
    remoteVirtualNetwork: { id: hubVnetId }
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
    useRemoteGateways: true
  }
}
