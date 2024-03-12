# Hybrid Cloud Transit: Microsoft Azure + Fortinet FortiGate HA + Cisco Core

Production-tested end-to-end architecture integrating **Microsoft Azure (Hub-Spoke VNets, RouteBased BGP VPN Gateway, Private DNS, Entra ID)**, **Fortinet FortiGate Active-Passive HA (Dual-ISP SD-WAN, IKEv2 IPsec BGP, UTM/IPS)**, and **Cisco Catalyst Enterprise Core Switching (OSPF Area 0, HSRP Active/Standby, LACP EtherChannel, VLAN Segmentation)**.

In enterprise migrations, cloud networking never lives in isolation—routing breaks at the seams between the Cisco core switches, the perimeter FortiGate cluster, and the Azure VPN Gateway. This repository contains the exact matching configurations across all three vendors so routes, subnets, MTU/TCP-MSS clamping, BGP ASNs, and Hybrid Identity sync line up cleanly on day one.

## Reference Architecture

![Hybrid Cloud Transit Architecture](docs/images/architecture.png)

## End-to-End Addressing & Routing Matrix

| Layer / Site | Device / Resource | Subnet / Transit IP | Routing Protocol / ASN | Role |
| :--- | :--- | :--- | :--- | :--- |
| On-Prem Core | `HQ-CORE-SW01 / SW02` | `10.10.10-30.0/24` | OSPF Area 0 + HSRP v2 | Internal Gateways & VLAN Core |
| On-Prem Transit | Core <-> FortiGate | `10.10.99.0/29` | OSPF Point-to-Point | L3 Firewall Handoff |
| Perimeter NGFW | `HQ-FGT-01 / 02` (HA) | BGP Peer `169.254.21.2` | eBGP AS `65100` | Dual-ISP SD-WAN & IPsec Termination |
| Azure Hub | `vnet-ent-hub-prod` | `10.20.0.0/16` (`GatewaySubnet` `/27`) | eBGP AS `65515` | Azure VPN Gateway & Bastion |
| Azure Spoke | `vnet-ent-spoke-prod` | `10.21.0.0/16` | VNet Peering (Remote GW) | App Tier & Private Endpoints |

## Implementation Workflow

![Phased Deployment Flow](docs/images/deployment-flow.png)

## Repository Structure

```text
azure-fortigate-cisco-hybrid-cloud-transit/
├── microsoft-azure/
│   ├── main.bicep                          # Hub & Spoke VNets, Peering, Private DNS, VPN Gateway (BGP)
│   ├── parameters/prod.bicepparam          # Production CIDR & ASN parameters
│   ├── scripts/Invoke-HybridTransitAudit.ps1 # Audits Azure BGP peers, VPN tunnel status & Entra Connect
│   └── scripts/Test-HybridDNSAndRouting.ps1  # Validates split-horizon DNS & TCP reachability to Azure
├── fortinet-fortigate/
│   ├── hq-fgt-ha-and-sdwan.conf            # Active-Passive HA cluster, session pickup, Dual-ISP SD-WAN
│   ├── hq-fgt-azure-bgp-ipsec.conf         # IKEv2 AES256-GCM tunnel to Azure + eBGP AS 65100 + OSPF redist
│   └── hq-fgt-utm-policies.conf            # East-West & Cloud-bound firewall policies with IPS & logging
├── cisco-networking/
│   ├── hq-core-sw01-ospf-hsrp.cfg          # Primary Core Switch: STP Root, HSRP Active, OSPF Area 0
│   └── hq-core-sw02-ospf-hsrp.cfg          # Secondary Core Switch: HSRP Standby, LACP Po10, OSPF Area 0
└── docs/
    ├── deployment-guide.md
    ├── verification-and-troubleshooting.md
    └── images/
        ├── architecture.png
        └── deployment-flow.png
```

## Quick Deployment & Verification Commands

```bash
# 1. Dry-run Azure Hub-Spoke & BGP VPN Gateway Bicep deployment
az deployment sub what-if --location uaecentral --template-file ./microsoft-azure/main.bicep --parameters ./microsoft-azure/parameters/prod.bicepparam

# 2. Verify BGP peering & Azure VPN Gateway health via PowerShell
pwsh ./microsoft-azure/scripts/Invoke-HybridTransitAudit.ps1 -ResourceGroupName "rg-ent-hub-prod" -GatewayName "vpngw-ent-hub-prod"
```

```text
# 3. Verify on FortiGate CLI
get router info bgp summary
diagnose vpn tunnel list name AZURE-HUB-TUN1

# 4. Verify on Cisco Core Switch CLI
show ip ospf neighbor
show standby brief
show ip route 10.21.0.0
```

## Field Notes & Production Pitfalls

- **TCP-MSS Clamping is mandatory**: Set `set tcp-mss 1350` on the FortiGate Azure IPsec interface. Without it, RDP, SMB, and LDAPS sessions to Azure VMs connect and immediately stall on large packets.
- **Avoid OSPF-to-BGP routing loops**: On FortiGate, advertise only explicit on-premises summary prefixes (`10.10.0.0/16`) into BGP toward Azure, and tag/filter redistributed Azure prefixes (`10.20.0.0/15`) into OSPF toward the Cisco Core.
- **Keep `GatewaySubnet` free of NSGs**: Azure manages control-plane traffic for VPN Gateways internally; attaching a restrictive NSG breaks BGP keepalives.

## Real-World Enterprise Context (Saudi Arabia & Egypt)

End-to-end multi-vendor enterprise blueprint integrating Microsoft (Azure / Entra ID / AD CS / Intune / M365) with Fortinet FortiGate HA perimeter/SD-WAN and Cisco Catalyst/Edge switching & routing—reflecting real KSA & Egypt corporate infrastructure.

## Prerequisites & Target Environment

| Requirement | Specification |
|---|---|
| **Microsoft Stack** | Azure Subscription (UAE North/West Europe), Entra ID P1/P2, Windows Server 2022 AD/NPS/PKI |
| **Fortinet Stack** | FortiGate HA pair (FortiOS 7.2/7.4) with SD-WAN, IPsec, SAML/LDAPS/FSSO |
| **Cisco Stack** | Cisco Catalyst 9500/9300 (IOS-XE 17.9+) for Core OSPF/HSRP, 802.1X NAC, QoS, L2 Security |
| **Ports** | TCP 443 (Azure/SAML), UDP 500/4500 (IPsec), TCP 179 (BGP), TCP 636 (LDAPS), UDP 1812/1813 (RADIUS) |

## Quick-Start Implementation Steps

1. **Clone & Review Parameters:**
   ```bash
   git clone https://github.com/Eng-WaleedHassan/azure-fortigate-cisco-hybrid-cloud-transit.git
   cd azure-fortigate-cisco-hybrid-cloud-transit
   ```
2. **Validate & Deploy Azure Infrastructure (Bicep):**
   ```bash
   az deployment group what-if --resource-group rg-prod-mena-01 --template-file microsoft-azure/main.bicep --parameters microsoft-azure/parameters/prod.bicepparam
   az deployment group create  --resource-group rg-prod-mena-01 --template-file microsoft-azure/main.bicep --parameters microsoft-azure/parameters/prod.bicepparam
   ```
3. **Stage & Apply Network/Firewall Configurations:**
   Take a full configuration backup first, update site IPs/ASNs/PSKs in `cisco-networking/hq-core-sw01-ospf-hsrp.cfg`, `cisco-networking/hq-core-sw02-ospf-hsrp.cfg`, `fortinet-fortigate/hq-fgt-azure-bgp-ipsec.conf`, and apply during the Friday 02:00–05:00 maintenance window.
4. **Run PowerShell Automation & Compliance Audits:**
   ```powershell
   .\microsoft-azure\scripts\Invoke-HybridTransitAudit.ps1
   .\microsoft-azure\scripts\Test-HybridDNSAndRouting.ps1
   ```

## Post-Deployment Verification Commands

```bash
Azure/Windows: Verify Bicep what-if/deployment, AD/Entra sync, and PowerShell audit scripts
FortiGate: get router info bgp summary && diagnose vpn ike gateway list && diagnose sys sdwan health-check
Cisco: show ip ospf neighbor && show authentication sessions && show policy-map interface
```

## KSA & Egypt Multi-Site Topology & IP Plan

![azure-fortigate-cisco-hybrid-cloud-transit Topology](docs/images/topology-and-matrix.png)

## Enterprise IP Addressing & VLAN Allocation Plan (KSA & Egypt)

| Site / Segment | Subnet / CIDR | VLAN | Purpose & Security Zone |
|---|---|---|---|
| **Riyadh HQ — Core Servers & AD** | `10.10.10.0/24` | VLAN 10 | Domain Controllers, AD CS PKI, DNS/DHCP, Management |
| **Riyadh HQ — ERP & App Tier** | `10.10.20.0/24` | VLAN 20 | SQL Always On, VMware vCenter, ERP/SharePoint/RDS |
| **Riyadh HQ — Backup & Storage** | `10.10.30.0/24` | VLAN 30 | Veeam v12 Hardened Linux Immutable Repo, iSCSI/vSAN |
| **Cairo Operations / DR Site** | `10.20.10.0/24` | VLAN 10 | Cairo Local DC, Branch File Sync, Secondary Firewall |
| **Regional Branches (Jeddah/Dammam/Alex)** | `10.30.0.0/16` | VLAN 40 | Branch Users, POS/Kiosk, Branch Switching & Wi-Fi |
| **Azure UAE North Hub & Spokes** | `10.100.0.0/16` | Cloud VNet | GatewaySubnet, Azure Firewall, Private Endpoints, AVD |
| **Isolated OT / Medical IoT / Quarantine** | `10.90.0.0/24` | VLAN 90/999 | Zero-Trust Isolated Zone (No Direct Internet Egress) |


## Notion Workspace Integration

Import the bundled `notion/` folder (`notion/Notion-Project-Hub.md` + `notion/implementation-tasks.csv`) directly into **Notion** (*Settings → Import → Markdown & CSV*) for an interactive project hub and task board.

## Author, Services & Direct Contact

**Waleed Abdel Wanis Hassan Hassanin** — *Senior IT Infrastructure & Systems Engineer | Founder of ServaSpace*  
12+ years of hands-on enterprise experience across **Saudi Arabia (Riyadh — Council of Cooperative Societies, 2015–2024; Al Sabiqat Technical Consultant, 2024–Present)** and **Egypt (Cairo — Independent Senior Consultant & Founder of ServaSpace)**.

- **Personal CV & Portfolio Website:** [https://waleedhassan.servaspace.com](https://waleedhassan.servaspace.com) *(Official ATS Executive CV & PDF)*
- **Enterprise IT & Cloud Services:** [https://servaspace.com](https://servaspace.com)
- **WhatsApp (Primary):** [+20 103 7777 823](https://wa.me/201037777823)
- **WhatsApp (Secondary):** [+20 155 44 82 882](https://wa.me/201554482882)
- **LinkedIn:** [https://www.linkedin.com/in/Eng-WaleedHassan](https://www.linkedin.com/in/Eng-WaleedHassan)
- **GitHub:** [https://github.com/Eng-WaleedHassan](https://github.com/Eng-WaleedHassan)
- **Email:** [eng.waleedhassan12@gmail.com](mailto:eng.waleedhassan12@gmail.com)
- **Certifications:** Fortinet NSE 4 FortiOS (2026) | Microsoft SC-300, AZ-104, MD-102 (2026) | Cisco CCNP Enterprise | MCSE (Cloud, Productivity, SharePoint, Server) | MCSA | Veeam & VMware Enterprise Specialist
