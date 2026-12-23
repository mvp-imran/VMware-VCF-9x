# VMware-VCP: Production VCF 9.x Architecture, Deployment, Upgrade & VCP Reference Guide

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![VMware Cloud Foundation](https://img.shields.io/badge/VMware%20Cloud%20Foundation-9.x%20%7C%205.2.x-0091DA.svg)](#)
[![Enterprise Production](https://img.shields.io/badge/Focus-Production%20%7C%20VCP--VCF-2E8B57.svg)](#)

An enterprise-grade, step-by-step **VMware Cloud Foundation (VCF) 9.x** Production Planning, Deployment, Upgrade (**VCF 5.2.x → 9.x**), and **Backup/DR** guide designed for Infrastructure Architects, Platform Engineers, and **VCP-VCF** certification candidates.

> **Companion Repository:** Want to practice these exact production architectures (3-node HA/DRS/vSAN, NSX eBGP ToR peering, VCF 9.x Bring-Up & Upgrades) on a **128 GB RAM / 1 TB Disk Home Lab** using a **One-Click Terraform Script + Single Admin Input File**? Check out [VMware-HomeLab](https://github.com/mvp-imran/VMware-HomeLab).

---

## Enterprise Production VCF 9.x Architecture

```mermaid
flowchart TB
    subgraph Core["Enterprise Physical Network (ToR Leaf-Spine | BGP ECMP | MTU 9000)"]
        TOR["ToR Switches (Redundant Pair)<br/>VLANs: Mgmt | vMotion | vSAN | Host TEP | Edge TEP | Uplinks"]
    end

    subgraph Mgmt["VCF 9.x Management Domain (Min 4x ESXi Hosts | vSAN ESA/OSA HA)"]
        VC_M["vCenter Server<br/>(Mgmt Domain)"]
        NSX_M["NSX Manager Cluster<br/>(3-Node HA + VIP)"]
        SDDC["SDDC Manager &<br/>VCF Fleet Management"]
        OPS["VCF Operations + Fleet Mgr +<br/>Identity Broker + Central Licensing"]
        AUT["VCF Automation<br/>(Optional HA Cluster)"]
    end

    subgraph VI["VI Workload Domain(s) (Min 3x ESXi Hosts per Cluster)"]
        VC_W["vCenter Server<br/>(Workload Domain)"]
        NSX_W["NSX Manager Cluster<br/>+ NSX Edge Cluster (BGP)"]
        WLD["Production VMs / Tanzu /<br/>VKS Kubernetes Clusters"]
    end

    subgraph DR["Backup, DR & Ransomware Resilience"]
        SFTP["SFTP Backup Target<br/>(vCenter, NSX, SDDC Mgr)"]
        IMM["Immutable 3-2-1-1-0 Backup &<br/>VCF Live Recovery / DR Site"]
    end

    Core <--> Mgmt
    Core <--> VI
    Mgmt --> VI
    Mgmt --> DR
    VI --> DR
```

---

## Choosing Your Production Path: Greenfield vs. Convergence vs. Upgrade

| Motion | Starting State | Tool / Mechanism Used | Best For |
| :--- | :--- | :--- | :--- |
| **1. Greenfield Deployment** | Bare-metal HCL-certified ESXi hosts (no existing VCF) | **VCF Installer** (Bring-Up Appliance) | Net-new private cloud datacenters or fresh VCF 9.x clusters |
| **2. Infrastructure Convergence** | Existing standalone vSphere 8 (with optional vSAN / NSX) | **VCF Installer Convergence Workflow** | Bringing brownfield vSphere clusters under VCF 9.x management without rebuilding workloads |
| **3. In-Place Upgrade** | Existing **VCF 5.2.x** environment | **SDDC Manager + VCF Operations Fleet Management** | Upgrading established VCF 5.2.x production fleets to VCF 9.x |

---

## Home Lab vs. Enterprise Production Comparison

| Dimension | Home Lab (`SuperComputer`) | Enterprise Production (`VMware-VCP`) |
| :--- | :--- | :--- |
| **Management Domain Hosts** | 1 Host (Unsupported lab override) | **Minimum 4 Hosts** (N+1 HA, FTT=1/2 vSAN) |
| **RAM / Storage** | 128 GB RAM / 1 TB Thin NVMe | **256–512+ GB RAM per host** / Certified vSAN ESA (NVMe) or OSA |
| **NSX Manager** | 1 Node (Simple Mode) | **3-Node HA Cluster** with Virtual IP (VIP) |
| **VCF Automation** | Skipped (saves 96 GB RAM) | Deployed in HA if self-service private cloud is required |
| **Certificates** | Self-signed / Lab CA | **Enterprise Microsoft/Internal PKI CA-signed** |
| **Network Uplinks** | Virtual Router (VyOS/pfSense) | **Redundant Physical ToR Switches** with BGP/ECMP & MTU 9000 |
| **Supportability** | Learning & Skills Sharing Only | **100% Broadcom GSS Supported** |

---

## Repository Contents

| Guide / Script | Description |
| :--- | :--- |
| [01-production-planning-and-prerequisites.md](01-production-planning-and-prerequisites.md) | Complete Production Planning Workbook: HCL/vSAN ESA vs OSA checks, 4-host Management Domain sizing, VLAN/BGP/MTU 9000 network design, DNS/NTP/CA certificates, Broadcom core licensing, and security baselines. |
| [02-vcf-9-production-deployment-guide.md](02-vcf-9-production-deployment-guide.md) | Step-by-step Production Deployment: Greenfield VCF Installer Bring-Up, Infrastructure Convergence from vSphere 8, VI Workload Domain creation, and NSX Edge Cluster + BGP North-South routing. |
| [03-vcf-5.2-to-9.x-production-upgrade-guide.md](03-vcf-5.2-to-9.x-production-upgrade-guide.md) | Enterprise change-controlled **VCF 5.2.x → VCF 9.x Upgrade Runbook**: rollback readiness, Broadcom Depot Token, Aria → VCF Ops transition, SDDC Manager, Identity Broker, NSX, vCenter, rolling ESXi, and NSX Edges. |
| [04-backup-dr-and-day2-operations.md](04-backup-dr-and-day2-operations.md) | Production **Backup/DR & Ransomware Resilience** (3-2-1-1-0 immutable design, SDDC/vCenter/NSX SFTP backups, VCF Live Recovery), Day-2 Password/Cert rotation, and **VCP-VCF Exam Quick Reference**. |
| [scripts/vcf-prod-readiness-audit.ps1](scripts/vcf-prod-readiness-audit.ps1) | Enterprise pre-deployment & pre-upgrade PowerShell readiness audit script checking DNS A/PTR, TLS certificate expiry, Jumbo Frames (MTU 9000), and NTP reachability. |

---

## Contributing
Contributions, production lessons learned, and VCP-VCF study notes are welcome! Star ⭐ this repository to support the VMware community.
