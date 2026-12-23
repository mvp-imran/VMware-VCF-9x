<#
.SYNOPSIS
    Enterprise VMware Cloud Foundation (VCF) 9.x Production Readiness Audit Script.
.DESCRIPTION
    Performs non-invasive pre-deployment and pre-upgrade validation for enterprise VCF
    environments: Forward/Reverse DNS (A & PTR), TLS Certificate expiry check,
    Jumbo Frame (MTU 9000) ping test, and NTP reachability.
.EXAMPLE
    .\vcf-prod-readiness-audit.ps1 -DnsServer "10.10.10.10" -NtpServer "10.10.10.10" -Endpoints @("vc01.corp.local","sddc01.corp.local","nsx-vip.corp.local")
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$DnsServer,

    [Parameter(Mandatory = $true)]
    [string]$NtpServer,

    [Parameter(Mandatory = $false)]
    [string[]]$Endpoints = @(
        "esxi01.corp.local",
        "esxi02.corp.local",
        "esxi03.corp.local",
        "esxi04.corp.local",
        "vc01.corp.local",
        "nsx-vip.corp.local",
        "sddc01.corp.local",
        "vcfops01.corp.local"
    ),

    [Parameter(Mandatory = $false)]
    [string]$MtuTestTarget = "",

    [Parameter(Mandatory = $false)]
    [int]$CertMinDaysRemaining = 60
)

Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "  VMware Cloud Foundation (VCF) 9.x Production Readiness Auditor" -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

$AuditReport = @()

foreach ($Fqdn in $Endpoints) {
    $ResolvedIP = "N/A"
    $ForwardOK  = $false
    $ReverseOK  = $false
    $CertDays   = "N/A"
    $CertStatus = "SKIP"

    # 1. Forward DNS (A)
    try {
        $A = Resolve-DnsName -Name $Fqdn -Type A -Server $DnsServer -ErrorAction Stop | Select-Object -First 1
        if ($A.IPAddress) {
            $ResolvedIP = $A.IPAddress
            $ForwardOK  = $true
        }
    } catch { $ForwardOK = $false }

    # 2. Reverse DNS (PTR)
    if ($ForwardOK) {
        try {
            $PTR = Resolve-DnsName -Name $ResolvedIP -Type PTR -Server $DnsServer -ErrorAction Stop | Select-Object -First 1
            if ($PTR.NameHost -match "^$([regex]::Escape($Fqdn))\.?$") {
                $ReverseOK = $true
            }
        } catch { $ReverseOK = $false }
    }

    # 3. HTTPS TLS Certificate Expiry Check (Port 443)
    try {
        $Tcp = New-Object System.Net.Sockets.TcpClient
        $Async = $Tcp.BeginConnect($Fqdn, 443, $null, $null)
        if ($Async.AsyncWaitHandle.WaitOne(2000, $false)) {
            $Tcp.EndConnect($Async)
            $SslStream = New-Object System.Net.Security.SslStream($Tcp.GetStream(), $false, ({ $true }))
            $SslStream.AuthenticateAsClient($Fqdn)
            $Cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($SslStream.RemoteCertificate)
            $DaysLeft = [math]::Round(($Cert.NotAfter - (Get-Date)).TotalDays)
            $CertDays = "$DaysLeft d"
            $CertStatus = if ($DaysLeft -ge $CertMinDaysRemaining) { "PASS" } else { "WARN (<$CertMinDaysRemaining d)" }
            $SslStream.Close()
        }
        $Tcp.Close()
    } catch {
        $CertStatus = "UNREACHABLE"
    }

    $Overall = if ($ForwardOK -and $ReverseOK) { "PASS" } else { "FAIL" }
    $Color   = if ($Overall -eq "PASS") { "Green" } else { "Red" }

    Write-Host ("[{0}] {1,-26} IP:{2,-15} A:{3,-5} PTR:{4,-5} Cert:{5} ({6})" -f $Overall, $Fqdn, $ResolvedIP, $ForwardOK, $ReverseOK, $CertDays, $CertStatus) -ForegroundColor $Color

    $AuditReport += [PSCustomObject]@{
        Endpoint   = $Fqdn
        IP         = $ResolvedIP
        ForwardDNS = $ForwardOK
        ReversePTR = $ReverseOK
        CertDays   = $CertDays
        CertStatus = $CertStatus
        Overall    = $Overall
    }
}

# 4. Optional Jumbo Frame (MTU 9000) Check
if (-not [string]::IsNullOrWhiteSpace($MtuTestTarget)) {
    Write-Host "`nTesting Jumbo Frames (MTU 9000 / 8972-byte DF ping) to $MtuTestTarget..." -ForegroundColor Yellow
    $PingOut = ping -f -l 8972 -n 2 $MtuTestTarget 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[PASS] MTU 9000 end-to-end verified to $MtuTestTarget." -ForegroundColor Green
    } else {
        Write-Host "[FAIL] MTU 9000 fragmentation detected to $MtuTestTarget! Check physical switch & vDS MTU." -ForegroundColor Red
    }
}

# 5. NTP Reachability Check
Write-Host "`nChecking NTP Source ($NtpServer)..." -ForegroundColor Yellow
w32tm /stripchart /computer:$NtpServer /dataonly /samples:2 2>&1 | ForEach-Object { Write-Host $_ -ForegroundColor Gray }

$Failures = ($AuditReport | Where-Object { $_.Overall -eq "FAIL" }).Count
Write-Host "`n==================================================================" -ForegroundColor Cyan
if ($Failures -eq 0) {
    Write-Host "  READINESS AUDIT PASSED: 0 DNS failures detected." -ForegroundColor Green
} else {
    Write-Host "  READINESS AUDIT FAILED: $Failures endpoint(s) need remediation." -ForegroundColor Red
}
Write-Host "==================================================================" -ForegroundColor Cyan
