<div align="center">

# 🏢 VMware-VCF-9x
### Enterprise Production VCF 9.x Architecture, Deployment, Upgrade & VCP-VCF Reference
**Greenfield Bring-Up • vSphere 8 Convergence • VCF 5.2 → 9.x Upgrades • Ransomware-Resilient Backup/DR**

[![GitHub Stars](https://img.shields.io/github/stars/mvp-imran/VMware-VCF-9x?style=for-the-badge&logo=github&color=gold)](https://github.com/mvp-imran/VMware-VCF-9x/stargazers)
[![GitHub Forks](https://img.shields.io/github/forks/mvp-imran/VMware-VCF-9x?style=for-the-badge&logo=github&color=blue)](https://github.com/mvp-imran/VMware-VCF-9x/network/members)
[![License: MIT](https://img.shields.io/badge/License-MIT-success?style=for-the-badge)](LICENSE)
[![VCF 9.x](https://img.shields.io/badge/VMware%20Cloud%20Foundation-9.x%20%7C%205.2.x-0091DA?style=for-the-badge&logo=vmware)](https://github.com/mvp-imran/VMware-VCF-9x)
[![Production Ready](https://img.shields.io/badge/Focus-Enterprise%20Production%20%7C%20VCP--VCF-2E8B57?style=for-the-badge)](#)

[🗺️ Decision Matrix](#-choose-your-production-path) • [🏗️ Architecture](#️-enterprise-production-vcf-9x-architecture) • [📚 Runbooks](#-enterprise-runbooks--readiness-scripts) • [🧪 One-Click Home Lab](https://github.com/mvp-imran/VMware-HomeLab)

</div>

---

> **Want hands-on practice first?** Spin up a **production-feel 3-node lab** with **one-click Terraform** (reusing your existing AD/CA/DHCP and using only ~61 GB RAM!) in our companion repo 👉 **[VMware-HomeLab](https://github.com/mvp-imran/VMware-HomeLab)**.

---

## 🏗️ Enterprise Production VCF 9.x Architecture

```mermaid
flowchart TB
    subgraph Core["Enterprise Physical Network (Redundant ToR Leaf-Spine | eBGP ECMP | MTU 9000)"]
        TOR["ToR Switches (Active/Active)<br/>VLANs: Mgmt | vMotion | vSAN | Host TEP | Edge TEP | Uplinks A & B"]
    end

    subgraph Mgmt["VCF 9.x Management Domain (Min 4x HCL ESXi Hosts | vSAN ESA/OSA HA)"]
        VC_M["vCenter Server<br/>(Mgmt Domain)"]
        NSX_M["NSX Manager Cluster<br/>(3-Node HA + VIP)"]
        SDDC["SDDC Manager &<br/>VCF Fleet Management"]
        OPS["VCF Operations + Fleet Mgr +<br/>Identity Broker + Central Licensing"]
        AUT["VCF Automation<br/>(Optional HA Cluster)"]
    end

    subgraph VI["VI Workload Domain(s) (Min 3x ESXi Hosts per Cluster)"]
        VC_W["vCenter Server<br/>(Workload Domain)"]
        NSX_W["NSX Manager Cluster<br/>+ NSX Edge Cluster (eBGP + BFD)"]
        WLD["Production VMs / Tanzu /<br/>VKS Kubernetes Clusters"]
    end

    subgraph DR["3-2-1-1-0 Backup, DR & Cyber Resilience"]
        SFTP["Redundant SFTP Target<br/>(vCenter, NSX, SDDC Mgr)"]
        IMM["Immutable Air-Gapped Repo &<br/>VCF Live Recovery / DR Site"]
    end

    Core <--> Mgmt
    Core <--> VI
    Mgmt --> VI
    Mgmt --> DR
    VI --> DR
```

---

## 🗺️ Choose Your Production Path

| Production Motion | Starting State | Broadcom Mechanism | Go To Runbook |
| :--- | :--- | :--- | :--- |
| 🟢 **1. Greenfield Bring-Up** | Bare-metal HCL-certified ESXi 9.x hosts | **VCF Installer** (Bring-Up Appliance) | [02-vcf-9-production-deployment-guide.md](02-vcf-9-production-deployment-guide.md) |
| 🔵 **2. Infrastructure Convergence** | Standalone **vSphere 8.x** (optional vSAN/NSX) | **VCF Installer Convergence Workflow** | [02-vcf-9-production-deployment-guide.md](02-vcf-9-production-deployment-guide.md) |
| 🟣 **3. In-Place Upgrade** | Existing **VCF 5.2.x** production fleet | **SDDC Manager + VCF Fleet Management** | [03-vcf-5.2-to-9.x-production-upgrade-guide.md](03-vcf-5.2-to-9.x-production-upgrade-guide.md) |

---

## 📚 Enterprise Runbooks & Readiness Scripts

| Document / Tool | Key Topics Covered |
| :--- | :--- |
| 📋 [01-production-planning-and-prerequisites.md](01-production-planning-and-prerequisites.md) | 4-host Mgmt HA sizing, **vSAN ESA vs. OSA**, ToR **eBGP/ECMP & MTU 9000**, Enterprise PKI CA certificates, Broadcom core licensing & 15+ char password policy |
| 🚀 [02-vcf-9-production-deployment-guide.md](02-vcf-9-production-deployment-guide.md) | End-to-end **Greenfield Bring-Up**, **vSphere 8 Convergence**, Enterprise CA replacement, **NSX Edge Cluster + BGP/BFD**, and **VI Workload Domain** creation |
| 🔄 [03-vcf-5.2-to-9.x-production-upgrade-guide.md](03-vcf-5.2-to-9.x-production-upgrade-guide.md) | Change-controlled **VCF 5.2.x → 9.x Upgrade Runbook**: Depot Token, `Aria Ops → VCF Ops`, SDDC Mgr, Identity Broker, NSX, vCenter, Rolling ESXi & **NSX Edges LAST** |
| 🛡️ [04-backup-dr-and-day2-operations.md](04-backup-dr-and-day2-operations.md) | **3-2-1-1-0 Ransomware-Resilient Backup/DR**, VCF Live Recovery, Day-2 password/cert rotation, NSX DFW Zero-Trust & **VCP-VCF Exam Cheat Sheet** |
| ✅ [scripts/vcf-prod-readiness-audit.ps1](scripts/vcf-prod-readiness-audit.ps1) | Non-invasive PowerShell pre-flight auditor validating **DNS (A + PTR)**, **TLS Certificate expiry (<60d warning)**, **MTU 9000 Jumbo Frames**, and **NTP** |
| 💾 [blog/02-vsan-esa-vs-osa-architecture-and-troubleshooting.md](blog/02-vsan-esa-vs-osa-architecture-and-troubleshooting.md) | **Article:** vSAN ESA vs. OSA Architecture & Real-World Troubleshooting (Disk Health, Resyncs & Policies) |
| 🛡️ [blog/03-ransomware-resilient-backup-dr-for-vcf.md](blog/03-ransomware-resilient-backup-dr-for-vcf.md) | **Article:** Designing 3-2-1-1-0 Ransomware-Resilient Backup & DR for vSphere and VCF 9.x |
| 🔄 [blog/04-vcf-5.2-to-9.x-upgrade-pitfalls-and-prechecks.md](blog/04-vcf-5.2-to-9.x-upgrade-pitfalls-and-prechecks.md) | **Article:** VCF 5.2 to VCF 9.x Upgrade Pitfalls, Broadcom Depot Tokens & Pre-Check Automation |

---

## ⚡ Quick Pre-Flight Readiness Check (Run Before Any Deployment or Upgrade)

<details>
<summary><b>🖥️ Click to copy: Run Enterprise Pre-Flight Audit Script</b></summary>

```powershell
git clone https://github.com/mvp-imran/VMware-VCF-9x.git
cd VMware-VCF-9x

.\scripts\vcf-prod-readiness-audit.ps1 `
  -DnsServer "10.10.10.10" `
  -NtpServer "10.10.10.10" `
  -MtuTestTarget "10.10.30.1" `
  -Endpoints @("esxi01.corp.local","esxi02.corp.local","vc01.corp.local","sddc01.corp.local","nsx-vip.corp.local")
```

</details>

<details>
<summary><b>⚖️ Click to compare: Home Lab vs. Enterprise Production Standards</b></summary>

| Dimension | Home Lab ([VMware-HomeLab](https://github.com/mvp-imran/VMware-HomeLab)) | Enterprise Production (`VMware-VCF-9x`) |
| :--- | :--- | :--- |
| **Management Hosts** | 3x Nested ESXi Eco (61 GB RAM) or 1x Single-Host | **Min 4 Physical HCL Hosts** (N+1 HA, FTT=1/2) |
| **NSX Manager** | 1-Node Simple Mode | **3-Node HA Cluster + VIP** |
| **Certificates** | Existing Lab ADCS / Self-signed | **Enterprise PKI CA-Signed** |
| **Uplink Routing** | VyOS Simulated ToR (`192.168.1.1` WAN + eBGP) | **Redundant Physical ToR Leaf-Spine (eBGP + BFD)** |
| **Supportability** | Learning, VCP Practice & Skill Sharing | **100% Broadcom GSS Supported** |

</details>

---

<div align="center">

### 🧪 Practice Everything Hands-On in One Click!
Deploy the companion Terraform Home Lab on your own machine 👉 **[VMware-HomeLab](https://github.com/mvp-imran/VMware-HomeLab)**

**Preparing for VCP-VCF or planning a Production VCF 9.x rollout?**
⭐ **Star this repo** • 🍴 **Fork for your team** • 🤝 **PRs & production lessons learned welcome!**

</div>
