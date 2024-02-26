using '../main.bicep'

param location = 'uaecentral'
param orgPrefix = 'ent'
param env = 'prod'
param onPremGatewayPublicIp = '198.51.100.10'
param onPremBgpAsn = 65100
param onPremBgpPeerIp = '169.254.21.2'
param azureBgpAsn = 65515
param vpnSharedKey = 'REPLACE_WITH_KEYVAULT_OR_CLI_SECRET'
