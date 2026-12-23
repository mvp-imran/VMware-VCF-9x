# vSAN ESA vs. OSA Architecture & Real-World Troubleshooting: Disk Health, Resyncs & Storage Policies

*Published: December 23, 2026 | Author: Mohammad Imran (`mvp-imran`) | Repository: [VMware-VCF-9x](https://github.com/mvp-imran/VMware-VCF-9x)*

---

## 1. Why Storage Architecture Matters Most in VCF 9.x

In **VMware Cloud Foundation (VCF) 9.x**, **vSAN** remains the primary principal storage engine for Management Domains and most VI Workload Domains. Choosing between **vSAN Express Storage Architecture (ESA)** and **vSAN Original Storage Architecture (OSA)**—and knowing how to troubleshoot resyncs, degraded disks, and policy compliance—is essential for both production uptime and **VCP-VCF** mastery.

```mermaid
flowchart LR
    subgraph OSA["vSAN OSA (Two-Tier Disk Groups)"]
        C1["Cache Tier (NVMe/SSD)<br/>Write Buffer + Read Cache"] --> CAP1["Capacity Tier (SSD/NVMe)<br/>1–7 Drives per Disk Group"]
    end

    subgraph ESA["vSAN ESA (Single-Tier All-NVMe Storage Pool)"]
        NVME["All-NVMe Storage Pool<br/>Every Drive Contributes Performance + Capacity<br/>New Log-Structured File System (LFS)"]
    end
```

---

## 2. vSAN ESA vs. vSAN OSA — Side-by-Side Comparison

| Feature | vSAN ESA (Recommended for Greenfield) | vSAN OSA (Supported Legacy) |
| :--- | :--- | :--- |
| **Disk Layout** | Single-tier **Storage Pool** (no cache/capacity split) | Two-tier **Disk Groups** (1 Cache + 1–7 Capacity drives) |
| **Failure Blast Radius** | **Single drive** (losing 1 drive only impacts that drive) | **Entire Disk Group** (if the Cache drive fails!) |
| **RAID-5 / RAID-6 Efficiency** | **RAID-5 (2+1) with only 3 hosts**; near-RAID-1 performance | RAID-5 requires min 4 hosts; noticeable write penalty |
| **Network Requirement** | **25 GbE minimum** + **MTU 9000** | 10 GbE minimum (25 GbE recommended) |
| **Native Snapshots** | Ultra-fast, scalable native vSAN ESA snapshots | Legacy redo-log / vSAN sparse snapshots |
| **Encryption & Compression** | Cluster-wide compression/encryption at top of stack (less CPU/network overhead) | Applied lower in stack (per-disk-group) |

---

## 3. Storage Policy Design Best Practices (FTT & Failure Domains)

| Cluster Size | Recommended Policy | Usable Overhead | Fault Tolerance |
| :--- | :--- | :---: | :--- |
| **3 Hosts (Min VI / Eco Lab)** | **vSAN ESA RAID-5 (2+1)** or **RAID-1 (FTT=1)** | 1.5x (ESA RAID-5) / 2.0x (RAID-1) | Tolerates 1 host/drive failure |
| **4 Hosts (Min Mgmt Domain)** | **RAID-5 (FTT=1)** | 1.33x (OSA) / 1.25–1.5x (ESA) | Tolerates 1 host failure + rebuild slack |
| **6+ Hosts (Enterprise Prod)** | **RAID-6 (FTT=2)** | 1.5x | Tolerates **2 simultaneous** host failures |

> **Golden Rule for Capacity Slack:** Always reserve **25–30% free capacity slack** so vSAN can automatically rebuild components during a host failure or rolling ESXi upgrade without hitting the 80% operational threshold.

---

## 4. Real-World vSAN Troubleshooting Playbook (CLI Commands)

When **vSAN Skyline Health** turns red or yellow, run these safe diagnostic commands via SSH on an ESXi host:

### Check Overall Cluster & Unicast Membership
```bash
esxcli vsan cluster get
esxcli vsan cluster unicastagent list
```
*What to look for:* Every host in the cluster must report the exact same `Sub-Cluster Member Count` and `Local Node State: MASTER/BACKUP`. Split-brain indicates a **VLAN/MTU 9000 mismatch** on physical ToR switches.

### Verify End-to-End Jumbo Frames (MTU 9000) on vSAN VMkernel
```bash
vmkping -I vmk2 <peer-vsan-vmk-ip> -d -s 8972 -c 5
```
*Fix if failing:* Check physical switch port MTU (must be >= 9000, ideally 9216) and vDS MTU (9000).

### Inspect Active Resyncs & Absent/Degraded Objects
```bash
esxcli vsan debug object overview
esxcli vsan debug resync summary get
esxcli vsan debug disk list
```
*Production Tip:* Never place a second ESXi host into Maintenance Mode while `esxcli vsan debug resync summary get` shows active bytes remaining—especially during **VCF 5.2 → 9.x rolling ESXi upgrades**!

### Common Maintenance Mode Failure (`Ensure Accessibility` Stalls)
- **Cause:** A VM has an `FTT=0` policy or an orphaned/inaccessible object, or insufficient free slack space exists on remaining hosts.
- **Fix:** Check **vCenter → Cluster → Monitor → vSAN → Virtual Objects** for `Noncompliant` or `Inaccessible` objects, remediate policy compliance, and re-run Maintenance Mode.

---

## 5. Practice This Hands-On
Deploy a **3-node nested ESXi vSAN lab** in one click (using only ~61 GB RAM!) with our companion repository: **[VMware-HomeLab](https://github.com/mvp-imran/VMware-HomeLab)**.
