<#
.SYNOPSIS
    Audits Azure VPN Gateway BGP peer status, learned on-premises routes, and IPsec connection health.
.NOTES
    Author: Waleed Abdel Wanis Hassan (Eng-WaleedHassan)
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ResourceGroupName,
    [Parameter(Mandatory = $true)][string]$GatewayName,
    [string]$OutputJson = "./reports/hybrid-transit-audit.json"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$peers = Get-AzVirtualNetworkGatewayBGPPeerStatus -ResourceGroupName $ResourceGroupName -VirtualNetworkGatewayName $GatewayName
$routes = Get-AzVirtualNetworkGatewayLearnedRoute -ResourceGroupName $ResourceGroupName -VirtualNetworkGatewayName $GatewayName
$conns = Get-AzVirtualNetworkGatewayConnection -ResourceGroupName $ResourceGroupName

$report = [PSCustomObject]@{
    GeneratedUtc = (Get-Date).ToUniversalTime().ToString('o')
    GatewayName  = $GatewayName
    BgpPeers     = $peers | Select-Object Neighbor, Asn, State, ConnectedDuration, RoutesReceived
    Connections  = $conns | Select-Object Name, ConnectionStatus, IngressBytesTransferred, EgressBytesTransferred
    LearnedOnPremPrefixes = @($routes | Where-Object { $_.Network -like '10.10.*' } | Select-Object Network, NextHop, AsPath)
}

$outDir = Split-Path -Path $OutputJson -Parent
if ($outDir -and -not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
$report | ConvertTo-Json -Depth 5 | Set-Content -Path $OutputJson -Encoding UTF8
Write-Output "Hybrid transit audit saved to $OutputJson"
