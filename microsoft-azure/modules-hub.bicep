param location string
param orgPrefix string
param env string
param onPremGatewayPublicIp string
param onPremBgpAsn int
param onPremBgpPeerIp string
param azureBgpAsn int
@secure()
param vpnSharedKey string

resource hubVnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: 'vnet-${orgPrefix}-hub-${env}'
  location: location
  properties: {
    addressSpace: { addressPrefixes: ['10.20.0.0/16'] }
    subnets: [
      { name: 'GatewaySubnet', properties: { addressPrefix: '10.20.0.0/27' } }
      { name: 'AzureBastionSubnet', properties: { addressPrefix: '10.20.1.0/26' } }
      { name: 'snet-hub-dns', properties: { addressPrefix: '10.20.10.0/24' } }
    ]
  }
}

resource vpnPip 'Microsoft.Network/publicIPAddresses@2023-11-01' = {
  name: 'pip-vpngw-${orgPrefix}-${env}'
  location: location
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
}

resource vpnGw 'Microsoft.Network/virtualNetworkGateways@2023-11-01' = {
  name: 'vpngw-${orgPrefix}-hub-${env}'
  location: location
  properties: {
    gatewayType: 'Vpn'
    vpnType: 'RouteBased'
    enableBgp: true
    sku: { name: 'VpnGw2AZ', tier: 'VpnGw2AZ' }
    bgpSettings: {
      asn: azureBgpAsn
      bgpPeeringAddresses: [
        {
          ipconfigurationId: resourceId('Microsoft.Network/virtualNetworkGateways/ipConfigurations', 'vpngw-${orgPrefix}-hub-${env}', 'default')
          customBgpIpAddresses: ['169.254.21.1']
        }
      ]
    }
    ipConfigurations: [
      {
        name: 'default'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: { id: '${hubVnet.id}/subnets/GatewaySubnet' }
          publicIPAddress: { id: vpnPip.id }
        }
      }
    ]
  }
}

resource localGw 'Microsoft.Network/localNetworkGateways@2023-11-01' = {
  name: 'lgw-hq-fortigate-ha'
  location: location
  properties: {
    gatewayIpAddress: onPremGatewayPublicIp
    localNetworkAddressSpace: { addressPrefixes: ['10.10.0.0/16'] }
    bgpSettings: {
      asn: onPremBgpAsn
      bgpPeeringAddress: onPremBgpPeerIp
    }
  }
}

resource s2sConn 'Microsoft.Network/connections@2023-11-01' = {
  name: 'conn-azure-to-hq-fortigate'
  location: location
  properties: {
    connectionType: 'IPsec'
    connectionProtocol: 'IKEv2'
    enableBgp: true
    sharedKey: vpnSharedKey
    virtualNetworkGateway1: { id: vpnGw.id, properties: {} }
    localNetworkGateway2: { id: localGw.id, properties: {} }
  }
}

output hubVnetId string = hubVnet.id
