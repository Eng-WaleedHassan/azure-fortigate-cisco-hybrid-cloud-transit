# Step-by-Step Multi-Vendor Deployment Guide
1. **Cisco Core Layer**: Apply `hq-core-sw01-ospf-hsrp.cfg` and `hq-core-sw02-ospf-hsrp.cfg`. Verify LACP `Po10` is `SU` and HSRP VIPs (`10.10.20.1`, `10.10.30.1`) are Active on SW01.
2. **FortiGate HA Perimeter**: Apply `hq-fgt-ha-and-sdwan.conf` on Primary and Secondary units, verify HA sync (`get system ha status`), then apply `hq-fgt-azure-bgp-ipsec.conf` and `hq-fgt-utm-policies.conf`.
3. **Azure Hub & Spoke**: Run `az deployment sub what-if` followed by `az deployment sub create` using `microsoft-azure/main.bicep`. Note the deployed VPN Gateway Public IP and update `remote-gw` on FortiGate.
4. **End-to-End Validation**: Confirm BGP state is `Established`, Cisco Core learns `10.20.0.0/16` and `10.21.0.0/16` as OSPF E2 routes, and run `Invoke-HybridTransitAudit.ps1`.
