# 02 — Step-by-Step Production VCF 9.x Deployment Guide (Greenfield & Convergence)

This runbook covers **enterprise-grade, Broadcom-supported deployment** of **VMware Cloud Foundation (VCF) 9.x**, including **Greenfield Bring-Up**, **Infrastructure Convergence**, and **VI Workload Domain + NSX Edge Cluster** onboarding.

---

## Part A: Greenfield Production Deployment (VCF Installer Bring-Up)

### Step 1: Bare-Metal ESXi Preparation (All 4 Management Hosts)
1. Install the exact **VCF 9.x BOM-certified ESXi ISO** on all 4 Management Domain hosts.
2. Configure Management VMkernel (`vmk0`) with static IP, VLAN ID, Subnet Mask, Gateway, Primary/Secondary DNS, and FQDN.
3. Configure **NTP** on all 4 hosts (`Start and stop with host`) and verify time sync (`ntpq -p` / `chronyc tracking`).
4. Ensure all 4 hosts have **clean, unclaimed storage drives** (no leftover VMFS/vSAN partitions on vSAN disks).
5. Regenerate host certificates so Subject Alternative Names (SANs) match each host's exact FQDN.
6. Run our automated pre-flight audit from a management jump host:
   ```powershell
   .\scripts\vcf-prod-readiness-audit.ps1 -DnsServer "10.10.10.10" -NtpServer "10.10.10.10"
   ```

### Step 2: Deploy the VCF Installer Appliance
1. Deploy the **VCF 9.x Installer OVA** onto a temporary jump/bootstrap ESXi host (or management host 1 on local temporary datastore) attached to the Management VLAN.
2. Configure static IP, FQDN, DNS, NTP, and compliant 15+ character credentials.
3. Access `https://<vcf-installer-fqdn>` and authenticate with `admin@local`.
4. Connect **Depot Settings**:
   - **Online:** Enter your **Broadcom Download Token** (configure corporate proxy if outbound internet requires one).
   - **Air-Gapped / Dark Site:** Point to your internal **VCF Offline Depot** HTTPS server.
5. Download the complete **VCF 9.x Production BOM Binaries**.

### Step 3: Configure & Validate the Production Management Domain
1. Launch **Deploy VMware Cloud Foundation → New VCF Fleet**.
2. Select **High Availability (Production)** deployment model:
   - Deploys **3-Node NSX Manager Cluster** with Virtual IP (VIP).
   - Deploys **VCF Operations + Fleet Manager + Identity Broker + Central Licensing**.
   - Optionally deploys **VCF Automation** (only if required by your cloud operating model).
3. Enter your validated **DNS, NTP, and Network Pool** details (Management, vMotion, vSAN, Host Overlay VLANs and MTU 9000).
4. Add all **4 Management ESXi hosts** and verify SSH thumbprints.
5. Select **vSAN ESA** (preferred) or **vSAN OSA** and validate storage disk claiming.
6. **Run Pre-Validation:** Do **not** ignore warnings—resolve 100% of DNS, NTP, MTU, and hardware checks.
7. Export/save the **Deployment JSON Spec** to Git/change-management for disaster rebuild documentation.
8. Click **Deploy** and monitor Bring-Up (~2.5–4 hours for full HA production stack).

---

## Part B: Infrastructure Convergence (Brownfield vSphere 8 → VCF 9.x)

If you already operate standalone **vSphere 8.x** clusters (with or without vSAN/NSX) and want to bring them into VCF 9.x without migrating workloads off:
1. Deploy the **VCF 9.x Installer** appliance and connect your Broadcom Depot Token.
2. Select **Converge Existing vSphere Infrastructure** instead of Greenfield Bring-Up.
3. Point the installer to your existing **vCenter Server** and target cluster.
4. The workflow validates cluster compatibility, deploys **SDDC Manager / VCF Operations / NSX Manager** alongside your existing vCenter, and converts the cluster into a managed **VCF 9.x Management Domain** non-disruptively.

---

## Part C: Post-Bring-Up Production Hardening & Workload Domain Onboarding

### Step 1: Replace Self-Signed Certificates with Enterprise CA
1. In **SDDC Manager → Security → Certificate Authority**, configure your **Microsoft CA (MSCA)** or **OpenSSL CA**.
2. Generate CSRs and replace certificates across **SDDC Manager, vCenter, NSX Manager, and VCF Operations**.

### Step 2: Configure Automated Backups Immediately
1. In **SDDC Manager → Administration → Backup**, configure your redundant **SFTP server**, encryption passphrase, and daily schedule.
2. Enable **vCenter VAMI File-Based Backup** (`:5480`) to the same protected SFTP target.

### Step 3: Deploy NSX Edge Cluster & BGP North-South Routing
1. In **SDDC Manager → Workload Domains → Management Domain → Actions → Add Edge Cluster**:
   - Deploy **2x Large NSX Edge Nodes** across separate ESXi hosts (anti-affinity rules enforced automatically).
   - Configure **Tier-0 Gateway** in Active/Active ECMP mode.
   - Peer **eBGP** over dual Uplink VLANs (`Uplink-A` and `Uplink-B`) to your physical ToR switches with **BFD (Bidirectional Forwarding Detection)** enabled for sub-second failover.

### Step 4: Commission Hosts & Deploy Your First VI Workload Domain
1. **Commission** 3+ clean ESXi hosts in **SDDC Manager → Inventory → Hosts → Commission Hosts** (validate network pool assignment and storage type).
2. Navigate to **Workload Domains → + Workload Domain → VI Workload Domain**:
   - Assign dedicated vCenter, NSX Manager cluster (or share existing NSX where appropriate), storage (vSAN ESA/OSA, NFS, or FC/VMFS), and commissioned hosts.
3. Apply **Broadcom VCF Core Licenses** centrally via VCF Operations / Fleet Management.
