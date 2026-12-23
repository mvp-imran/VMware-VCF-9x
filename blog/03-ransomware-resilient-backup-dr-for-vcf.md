# Designing 3-2-1-1-0 Ransomware-Resilient Backup & DR for vSphere and VCF 9.x

*Published: December 23, 2026 | Author: Mohammad Imran (`mvp-imran`) | Repository: [VMware-VCF-9x](https://github.com/mvp-imran/VMware-VCF-9x)*

---

## 1. Why Traditional VM Backups Fail Against Modern Ransomware

Modern ransomware doesn't just encrypt guest VMs—attackers compromise Active Directory or vCenter credentials, **delete backup repositories**, wipe ESXi datastores, and destroy management appliances (**SDDC Manager, vCenter, NSX Manager**).

Protecting a **VMware Cloud Foundation (VCF) 9.x** private cloud requires **two coordinated protection layers**:
1. **Management Plane File-Based Backups** (SDDC Manager, vCenter, NSX Manager)
2. **Workload Plane Immutable 3-2-1-1-0 Backups & Orchestrated DR** (Veeam / Commvault / Rubrik / VCF Live Recovery)

```mermaid
flowchart LR
    subgraph Prod["Production VCF 9.x Site"]
        MGMT["Management Plane<br/>SDDC Mgr • vCenter • NSX"]
        WLD["Production Workloads<br/>Tier-0 / Tier-1 VMs & K8s"]
    end

    subgraph Primary["On-Premises Hardened Tier"]
        SFTP["Dedicated SFTP Server<br/>(Non-Domain Joined!)"]
        IMM["Hardened Linux XFS Repo<br/>(Immutability Lock Enabled)"]
    end

    subgraph Offsite["Offsite / Cyber Recovery Tier"]
        S3["S3 Object-Lock Bucket<br/>(Air-Gapped Immutable)"]
        DR["DR Site / VCF Live Recovery<br/>(Isolated Cleanroom Test)"]
    end

    MGMT -- "Daily Encrypted SFTP" --> SFTP
    WLD -- "Image Backup" --> IMM
    IMM -- "Offsite Copy" --> S3
    WLD -- "Replication (RPO 15m)" --> DR
```

---

## 2. The 3-2-1-1-0 Rule Applied to VMware Cloud Foundation

| Digit | Standard | Concrete VCF 9.x Implementation |
| :---: | :--- | :--- |
| **3** | **3 Copies of Data** | Production vSAN + On-Premises Backup + Offsite Copy |
| **2** | **2 Different Media Types** | Production NVMe vSAN + Hardened Linux XFS Server / S3 Object Storage |
| **1** | **1 Copy Offsite** | Replicated to secondary DR datacenter or immutable S3 cloud vault |
| **1** | **1 Copy Immutable / Air-Gapped** | Linux `chattr +i` Hardened Repository or **S3 Object Lock (Compliance Mode)** — even a stolen admin credential cannot delete backups! |
| **0** | **0 Recovery Errors** | Automated quarterly/monthly isolated cleanroom restore tests (e.g., SureBackup / VCF Live Recovery) |

---

## 3. Critical Management Plane Backup Rules (Don't Make These Mistakes!)

| Appliance | Supported Backup Method | Critical Gotcha to Avoid |
| :--- | :--- | :--- |
| **vCenter Server** | **VAMI File-Based Backup (`:5480`)** to SFTP | **Never** rely on VM snapshots/image backups alone for vCenter—file-based restore is the only guaranteed clean recovery path for embedded Postgres + SSO state. |
| **SDDC Manager** | **Native SDDC Manager SFTP Backup** | Store the **encryption passphrase** in an offline PAM/Vault—without it, SDDC Manager backups are unreadable. |
| **NSX Manager** | **Native NSX SFTP Cluster Backup** | Schedule **on every config change** + daily; always back up **Cluster + Inventory** together. |
| **Backup Infrastructure** | **Non-Domain-Joined Linux / Separate Identity** | **Never** join your SFTP or Backup server to the same Active Directory domain as your production VMs! Use separate MFA-protected credentials. |

---

## 4. Defining Tiered RPO & RTO SLAs

| Workload Tier | Target RPO (Max Data Loss) | Target RTO (Max Downtime) | Recommended Technology |
| :--- | :---: | :---: | :--- |
| **Tier 0 (Mission Critical)** | **0 – 15 minutes** | **< 30 minutes** | Stretched vSAN Cluster (Zero RPO) or **VCF Live Recovery / Replication** |
| **Tier 1 (Core Business Apps)** | **1 – 4 hours** | **< 4 hours** | Continuous Replication + Instant VM Recovery from Hardened Repo |
| **Tier 2 (Standard / Dev-Test)** | **24 hours** | **< 24 hours** | Daily Immutable Backup + S3 Object Lock Offsite Copy |

---

## 5. Monthly DR Readiness & Cleanroom Verification Checklist
- [ ] Verify **vCenter, SDDC Manager, and NSX SFTP backup timestamps** are < 24 hours old.
- [ ] Verify **zero lingering VM snapshots** (>72 hours old) that cause backup consolidation failures.
- [ ] Perform an **isolated cleanroom restore** of 1 Tier-0 database VM and 1 Domain Controller into a fenced NSX segment—verify boot, app integrity, and zero malware indicators.
- [ ] Review **NSX DFW rules** blocking East-West traffic from workload subnets to the SFTP/Backup VLAN.

Explore the full production VCF architecture and readiness audit script in **[VMware-VCF-9x](https://github.com/mvp-imran/VMware-VCF-9x)**.
