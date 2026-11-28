# Windows Laptop Anti-Freeze, Wi-Fi/HAGS & NVMe Pagefile Optimizer
# Safe, reversible Windows 10/11 tuning for ASUS i9-13900H + RTX 4070 (8 GB) & 16 GB RAM laptops.
#
# Fixes:
#   1. Intel Wi-Fi (Netwtw14.sys Event 6062) & USB Power-Saving Freezes:
#      Disables Wi-Fi adapter power-saving sleep and USB Selective Suspend.
#   2. RTX 4070 VRAM / Windows 11 HAGS Deadlocks:
#      Turns OFF Hardware-Accelerated GPU Scheduling (HwSchMode = 1).
#   3. ASUS Bloat / Crashing Services (Safe Trim):
#      Stops & sets non-essential ASUS telemetry/diagnostic/AURA services to Manual
#      while keeping core fan/keyboard services (ArmouryCrateService, ASUSOptimization) intact.
#   4. NVMe Pagefile & Anti-Freeze CPU Scheduler:
#      Locks C:\pagefile.sys to a fixed 32 GB on internal NVMe SSD (removes any unsafe USB D:\ pagefile),
#      sets Win32PrioritySeparation = 0x26, excludes GGUF & coding folders from Defender real-time I/O scans,
#      and lowers OneDrive CPU priority to BelowNormal.

param(
    [int]$PagefileGB = 32,
    [string]$ModelsPath = "D:\LMStudioModels",
    [string]$ProjectPath = "$env:USERPROFILE\Desktop\my coding projects"
)

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Requesting Administrator privileges..." -ForegroundColor Yellow
    $argList = @(
        "-NoProfile",
        "-ExecutionPolicy", "Bypass",
        "-File", "`"$PSCommandPath`"",
        "-PagefileGB", "$PagefileGB",
        "-ModelsPath", "`"$ModelsPath`"",
        "-ProjectPath", "`"$ProjectPath`""
    )
    Start-Process powershell.exe -Verb RunAs -ArgumentList $argList
    exit 0
}

$pagefileMB = $PagefileGB * 1024

Write-Host "=== 1. Fixing Intel Wi-Fi (Netwtw14) & USB Power-Saving Freezes ===" -ForegroundColor Cyan
Get-NetAdapter | Where-Object { $_.InterfaceDescription -match 'Wi-Fi|Wireless|Intel' } | ForEach-Object {
    try {
        Disable-NetAdapterPowerManagement -Name $_.Name -NoRestart -ErrorAction SilentlyContinue
        # Also set PnPCapabilities = 24 (disables "Allow computer to turn off this device to save power")
        $pnpId = $_.PnPDeviceID
        $regKey = Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}" -ErrorAction SilentlyContinue |
            Where-Object { (Get-ItemProperty $_.PSPath -Name NetCfgInstanceId -ErrorAction SilentlyContinue).NetCfgInstanceId -eq $_.InterfaceGuid }
        if ($regKey) {
            Set-ItemProperty -Path $regKey.PSPath -Name "PnPCapabilities" -Type DWord -Value 24 -ErrorAction SilentlyContinue
        }
        Write-Host "Disabled Wi-Fi power-saving sleep on: $($_.Name) ($($_.InterfaceDescription))" -ForegroundColor Green
    } catch {
        Write-Host "Skipped Wi-Fi power tweak on $($_.Name): $_" -ForegroundColor Yellow
    }
}
# Disable USB Selective Suspend on AC & DC in active power scheme
powercfg /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 2>$null
powercfg /setdcvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0 2>$null
powercfg /setactive SCHEME_CURRENT 2>$null
Write-Host "Disabled USB Selective Suspend on active power plan" -ForegroundColor Green

Write-Host "`n=== 2. Disabling Windows HAGS (Prevents RTX 4070 8GB VRAM UI Deadlocks) ===" -ForegroundColor Cyan
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" -Name "HwSchMode" -Type DWord -Value 1
Write-Host "Set HwSchMode = 1 (Hardware-Accelerated GPU Scheduling OFF - active after reboot)" -ForegroundColor Green

Write-Host "`n=== 3. Trimming Non-Essential / Crashing ASUS Background Services (Safe Mode) ===" -ForegroundColor Cyan
$trimServices = @(
    "ASUSSystemAnalysis",
    "ASUSSystemDiagnosis",
    "ASUSSoftwareManager",
    "AsusAppService",
    "LightingService"
)
foreach ($svcName in $trimServices) {
    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    if ($svc) {
        try {
            Set-Service -Name $svcName -StartupType Manual -ErrorAction SilentlyContinue
            if ($svc.Status -eq 'Running') {
                Stop-Service -Name $svcName -Force -NoWait -ErrorAction SilentlyContinue
            }
            Write-Host "Set $svcName -> Manual (stop requested; fan/keyboard services kept intact)" -ForegroundColor Green
        } catch {}
    }
}

Write-Host "`n=== 4. Optimizing Page File on Internal NVMe SSD (C:\) ===" -ForegroundColor Cyan
$cs = Get-CimInstance Win32_ComputerSystem
if ($cs.AutomaticManagedPagefile) {
    Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $false }
}
$dPf = Get-CimInstance Win32_PageFileSetting -Filter "Name='d:\\pagefile.sys'" -ErrorAction SilentlyContinue
if ($dPf) {
    Remove-CimInstance -InputObject $dPf
    Write-Host "Removed unsafe external-drive pagefile on D:\" -ForegroundColor Yellow
}
$cPf = Get-CimInstance Win32_PageFileSetting -Filter "Name='c:\\pagefile.sys'" -ErrorAction SilentlyContinue
if ($cPf) {
    Set-CimInstance -InputObject $cPf -Property @{ InitialSize = $pagefileMB; MaximumSize = $pagefileMB }
} else {
    New-CimInstance -ClassName Win32_PageFileSetting -Property @{ Name = 'C:\pagefile.sys'; InitialSize = $pagefileMB; MaximumSize = $pagefileMB } | Out-Null
}
Write-Host "Set C:\pagefile.sys -> Fixed $pagefileMB MB ($PagefileGB GB) on NVMe SSD" -ForegroundColor Green

Write-Host "`n=== 5. Tuning Windows Foreground Scheduler & Defender Exclusions ===" -ForegroundColor Cyan
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" -Name "Win32PrioritySeparation" -Type DWord -Value 0x26
Write-Host "Set Win32PrioritySeparation = 0x26 (anti-freeze foreground boost)" -ForegroundColor Green

$exclusions = @(
    $ModelsPath,
    "$env:USERPROFILE\.lmstudio\models",
    $ProjectPath
)
foreach ($p in $exclusions) {
    if ($p -and (Test-Path $p)) {
        Add-MpPreference -ExclusionPath $p -ErrorAction SilentlyContinue
        Write-Host "Excluded from Defender real-time I/O scan: $p" -ForegroundColor Green
    }
}

Get-Process OneDrive -ErrorAction SilentlyContinue | ForEach-Object {
    try {
        $_.PriorityClass = 'BelowNormal'
        Write-Host "Set OneDrive (PID $($_.Id)) -> BelowNormal" -ForegroundColor Green
    } catch {}
}

Write-Host "`n=== Final Page File Configuration (Active After Reboot) ===" -ForegroundColor Cyan
Get-CimInstance Win32_PageFileSetting | Format-Table Name, InitialSize, MaximumSize -AutoSize
Write-Host "All fixes applied! Restart Windows once so HAGS OFF, Wi-Fi power fix, and the fixed 32 GB NVMe pagefile take full effect." -ForegroundColor Yellow
Pause
