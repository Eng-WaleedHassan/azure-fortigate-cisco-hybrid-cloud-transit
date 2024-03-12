# Verification & Troubleshooting Runbook
- **BGP Stuck in Active/Connect**: Verify `ebgp-enforce-multihop enable` on FortiGate and confirm `169.254.21.1/30` is reachable over `AZURE-HUB-TUN1` (`execute ping-options source 169.254.21.2`).
- **Spoke Subnet Missing on Cisco Core**: Confirm `allowGatewayTransit` on Hub peering and `useRemoteGateways: true` on Spoke peering, then check `get router info bgp neighbors 169.254.21.1 received-routes` on FortiGate.
- **Asymmetric Routing After HSRP Failover**: Ensure `standby 20 track 1 decrement 30` is active on `HQ-CORE-SW01` so if its FortiGate uplink drops, HSRP shifts cleanly to SW02.
