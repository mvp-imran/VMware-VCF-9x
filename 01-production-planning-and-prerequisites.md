# 01 — Production Planning, Architecture & Prerequisites Workbook (VCF 9.x)

90% of VMware Cloud Foundation (VCF) deployment and upgrade failures happen because of missed prerequisites—specifically **DNS PTR records, NTP drift, MTU 9000 mismatches, or HCL/firmware gaps**. Use this production planning workbook before touching a single production host.

---

## 1. Hardware & Storage Requirements (Broadcom HCL Mandatory)

- **Management Domain Minimum:** **4 physical ESXi hosts** (provides N+1 redundancy during patching/upgrades and satisfies vSAN FTT=1 with rebuild capacity).
- **VI Workload Domain Minimum:** **3 physical ESXi hosts** per cluster (4 recommended for zero-degradation maintenance).
- **Hardware Compatibility List (HCL):** Verify every server model, BIOS, NIC firmware/driver, and NVMe/HBA controller against the **Broadcom Compatibility Guide (BCG)** for your exact target VCF 9.x / ESXi 9.x build.

### vSAN ESA vs. vSAN OSA Decision Matrix
| Criteria | vSAN ESA (Express Storage Architecture) — *Recommended* | vSAN OSA (Original Storage Architecture) |
| :--- | :--- | :--- |
| **Drive Architecture** | Single-tier all-NVMe storage pool (no cache/capacity split) | Two-tier Disk Groups (Cache tier + Capacity tier) |
| **Network Requirement** | **25 GbE+ minimum** (MTU 9000 mandatory) | 10 GbE minimum (25 GbE recommended) |
| **Performance & Efficiency** | Up to 4x better RAID-5/6 space efficiency with near-RAID-1 performance | Proven legacy architecture for existing hardware |
| **VCF 9.x Support** | Fully supported (preferred for greenfield) | Fully supported (verify HCL firmware for ESXi 9.x) |

---

## 2. Production Network & VLAN Design (Zero-Error Baseline)

Configure redundant physical Top-of-Rack (ToR) switches with active/active uplinks (no LACP required for vSphere/NSX—Route Based on Physical NIC Load + NSX Multi-TEP is Broadcom's best practice).

| Network | VLAN | MTU | Routing | Purpose |
| :--- | :---: | :---: | :--- | :--- |
| **Management** | Dedicated | 1500 | Routed (L3) | ESXi Mgmt, vCenter, NSX Mgr (3-Node + VIP), SDDC Mgr, VCF Ops |
| **vMotion** | Dedicated | **9000** | L2 or Routed | Live VM migration across hosts |
| **vSAN** | Dedicated | **9000** | L2 or Routed (L3) | High-throughput vSAN storage replication |
| **Host Overlay (GENEVE)** | Dedicated | **9000** | Routed (L3) | NSX Host Tunnel Endpoints (TEPs) — DHCP or Static Pool |
| **Edge Overlay (GENEVE)** | Dedicated | **9000** | Routed (L3) | Separate VLAN/subnet from Host Overlay (best practice) |
| **Edge Uplinks (A & B)** | 2x Dedicated | **9000** | **BGP ECMP** | North-South peering between NSX Tier-0 Gateway and ToR switches |

> **Critical MTU Validation:** Always test Jumbo Frames end-to-end before Bring-Up using `vmkping -I vmkX <gateway> -d -s 8972`. If fragmentation occurs, fix physical switch port MTU before proceeding!

---

## 3. Core Infrastructure Services Checklist

- [ ] **Forward & Reverse DNS (A + PTR):** Every ESXi host, vCenter, NSX Manager (all 3 nodes + Cluster VIP), SDDC Manager, VCF Operations, Fleet Manager, Collector, and Edge node must resolve cleanly forward and reverse.
- [ ] **Redundant NTP Sources:** Minimum 2–3 stratum-1/2 internal NTP servers. Clock skew > 5 seconds can cause SSO/certificate failures.
- [ ] **Enterprise PKI / CA-Signed Certificates:** Prepare Microsoft ADCS or OpenSSL Enterprise CA templates (SHA-256+, SAN entries matching both FQDN and shortname/IP where required).
- [ ] **Broadcom Download Token:** Generate an active download token from `support.broadcom.com` (or stage a Broadcom **Offline Depot** server in air-gapped/regulated networks).
- [ ] **Broadcom Core Licensing:** Verify your VCF core license entitlement covers total physical CPU cores (minimum 16 cores per CPU socket per Broadcom licensing policy).
- [ ] **Password Compliance:** Enforce **15+ character complex passwords** across all service/root/admin accounts and store in an enterprise PAM/Vault.
- [ ] **SFTP Backup Target:** Dedicated, redundant SFTP server with sufficient storage for automated vCenter, NSX, and SDDC Manager configuration backups.

---

## 4. Production Management Domain Sizing Summary (HA Mode)

| Component | Deployment Topology | vCPU (Total) | RAM (Total) |
| :--- | :--- | :---: | :---: |
| **vCenter Server** | Medium/Large HA-protected | 8–16 | 28–48 GB |
| **NSX Manager Cluster** | **3-Node HA Cluster + VIP** | 18–36 | 72–144 GB |
| **SDDC Manager** | Single Appliance (vSphere HA) | 4–8 | 16–32 GB |
| **VCF Operations + Fleet Mgr + Collectors** | HA Analytics Cluster | 24–48 | 96–192 GB |
| **VCF Automation (Optional)** | HA 3-Node Cluster | 48–72 | 192–288 GB |
| **NSX Edge Cluster (Mgmt)** | 2x Large Edge VMs (Active/Active) | 16 | 64 GB |
