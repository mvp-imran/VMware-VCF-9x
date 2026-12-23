# 04 — Production Backup/DR, Ransomware Resilience & VCP-VCF Quick Reference

A production VMware Cloud Foundation (VCF) deployment is incomplete without a tested **Backup, Disaster Recovery (DR), and Day-2 Operations** strategy. This guide covers enterprise resilience patterns and key **VCP-VCF** exam concepts.

---

## 1. The 3-2-1-1-0 Backup & Ransomware Resilience Rule for VCF

Protect both the **VCF Management Plane** and **Production Workloads** using the modern **3-2-1-1-0** architecture:
- **3** copies of data (Production + 2 backups)
- **2** different storage media types (e.g., NVMe/vSAN + Hardened Linux Repo / Object Storage)
- **1** copy stored **offsite** (DR site or S3-compatible cloud)
- **1** copy **immutable / air-gapped** (Object Lock / Hardened Linux XFS immutable repo — protects against ransomware credential theft)
- **0** errors verified via **automated recovery testing** (SureBackup / Isolated Recovery Environment)

### What Must Be Backed Up in VCF 9.x?
| Layer | Backup Method | Frequency | Critical Notes |
| :--- | :--- | :--- | :--- |
| **SDDC Manager** | Native SFTP Backup (configured in SDDC Manager) | Daily + Before/After every upgrade | Back up passphrase separately in Enterprise PAM/Vault |
| **vCenter Server** | VAMI File-Based Backup (`:5480`) to SFTP | Daily + Before/After upgrades | **Never** rely solely on VM snapshots for vCenter restore |
| **NSX Manager** | Native SFTP Backup (Cluster + Inventory) | Hourly/Daily + On Config Change | Required to restore DFW rules, Segments, Tier-0/1 routing |
| **VCF Operations / Automation** | Image-level backup (Veeam / Commvault / Rubrik) | Daily | Follow Broadcom quiescing/order guidelines |
| **Production Workloads** | Image-level immutable backup + **VCF Live Recovery** | Per Tier RPO (15m / 1h / 24h) | Test isolated DR failover quarterly |

---

## 2. Enterprise Day-2 Operations Best Practices

1. **Automated Password Rotation:** Use **SDDC Manager → Security → Password Management** to schedule periodic password rotation across ESXi, vCenter, NSX, and service accounts (prevents silent account lockouts before upgrades).
2. **Certificate Lifecycle Management:** Monitor certificate expiry in **VCF Operations / SDDC Manager** and automate CA renewals at least **60 days** before expiration.
3. **Configuration Drift & vLCM Images:** Enforce **single-image vSphere Lifecycle Manager (vLCM)** baselines across every cluster (including OEM Hardware Support Manager firmware integration) to eliminate host drift.
4. **Zero-Trust Micro-Segmentation (NSX DFW):**
   - Isolate Management, Backup/SFTP, and Domain Controller subnets with strict **NSX Distributed Firewall (DFW)** rules.
   - Block lateral East-West RDP/SSH/SMB between unrelated application tiers.
5. **Telemetry & Proactive Health:** Monitor **vSAN Skyline Health**, **VCF Operations Diagnostics**, and **NSX Edge CPU/BGP alarms** daily.

---

## 3. VCP-VCF Architect & Administrator Quick-Reference Cheat Sheet

Key exam & real-world design principles to master:

- **VCF 9.x Unified Architecture:** Understand how legacy Aria Operations/Lifecycle converge into **VCF Operations & Fleet Management**, central **Licensing**, and **VCF Identity Broker**.
- **Deployment Models:** Know when to use **Greenfield Bring-Up** (VCF Installer), **Infrastructure Convergence** (existing vSphere 8 → VCF 9.x), and **In-Place Upgrade** (VCF 5.2.x → 9.x).
- **Mandatory Upgrade Sequence:** `Aria Ops → VCF Ops` → `SDDC Manager` → `Mgmt Services & Identity Broker` → `NSX Manager/Hosts` → `vCenter Server` → `ESXi Rolling` → **`NSX Edges LAST`**.
- **Minimum Host Counts:** Management Domain = **4 hosts** (HA); VI Workload Domain = **3 hosts** (minimum).
- **Storage Design:** **vSAN ESA** (single-tier NVMe, 25GbE+, RAID-5/6 efficiency) vs **vSAN OSA** (cache + capacity disk groups). Always verify **MTU 9000** for vSAN and NSX GENEVE overlay.
- **Networking Design:** Separate **Host TEP** and **Edge TEP** VLANs; use **eBGP + ECMP + BFD** on NSX Tier-0 Gateways for fast North-South convergence.
- **Availability & DR:** Differentiate **RPO** (data loss tolerance) vs **RTO** (downtime tolerance), **vSphere HA** (host failure) vs **Stretched vSAN Cluster** (site failure, requires Witness) vs **VCF Live Recovery** (orchestrated DR + cyber recovery).
