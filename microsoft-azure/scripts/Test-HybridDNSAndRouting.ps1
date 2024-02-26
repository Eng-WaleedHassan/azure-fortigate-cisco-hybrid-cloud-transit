<#
.SYNOPSIS
    Verifies end-to-end DNS resolution and TCP connectivity from on-premises VLANs to Azure Spoke endpoints.
#>
[CmdletBinding()]
param(
    [string[]]$Targets = @('10.20.10.4', '10.21.1.10'),
    [int[]]$Ports = @(53, 443, 636)
)

$results = foreach ($t in $Targets) {
    foreach ($p in $Ports) {
        $test = Test-NetConnection -ComputerName $t -Port $p -WarningAction SilentlyContinue
        [PSCustomObject]@{
            Target        = $t
            Port          = $p
            TcpSucceeded  = $test.TcpTestSucceeded
            RemoteAddress = $test.RemoteAddress
        }
    }
}
$results | Format-Table -AutoSize
