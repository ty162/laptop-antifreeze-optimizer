# Windows Laptop Anti-Freeze & NVMe Pagefile Optimizer
# Safe, reversible Windows 10/11 tuning for heavy local AI (LM Studio / llama.cpp),
# game development, and high-CPU multitasking on 16 GB RAM laptops with an internal NVMe SSD.
#
# What it does:
#   1. Locks C:\pagefile.sys to a fixed size (default 32 GB) on your fast internal NVMe SSD
#      (eliminating mid-load resize stalls and removing any accidental slow USB HDD pagefile).
#   2. Tunes Windows foreground scheduler responsiveness (Win32PrioritySeparation = 0x26)
#      so your mouse, taskbar, and active window stay responsive even at 100% CPU.
#   3. Excludes local GGUF model & coding project folders from Windows Defender real-time I/O spikes.
#   4. Lowers OneDrive background CPU priority to BelowNormal immediately.

param(
    [int]$PagefileGB = 32,
    [string]$ModelsPath = "D:\LMStudioModels",
    [string]$ProjectPath = "$env:USERPROFILE\Desktop\my coding projects"
)

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "Requesting Administrator privileges..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -PagefileGB $PagefileGB -ModelsPath `"$ModelsPath`" -ProjectPath `"$ProjectPath`""
    exit 0
}

$pagefileMB = $PagefileGB * 1024

Write-Host "=== 1. Optimizing Page File on Internal NVMe SSD (C:\) ===" -ForegroundColor Cyan
$cs = Get-CimInstance Win32_ComputerSystem
if ($cs.AutomaticManagedPagefile) {
    Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $false }
}

# Remove any unsafe pagefile on external USB D:\
$dPf = Get-CimInstance Win32_PageFileSetting -Filter "Name='d:\\pagefile.sys'" -ErrorAction SilentlyContinue
if ($dPf) {
    Remove-CimInstance -InputObject $dPf
    Write-Host "Removed unsafe external-drive pagefile on D:\" -ForegroundColor Yellow
}

# Set fixed pagefile on fast internal NVMe C:\ (eliminates dynamic resize stalls)
$cPf = Get-CimInstance Win32_PageFileSetting -Filter "Name='c:\\pagefile.sys'" -ErrorAction SilentlyContinue
if ($cPf) {
    Set-CimInstance -InputObject $cPf -Property @{ InitialSize = $pagefileMB; MaximumSize = $pagefileMB }
} else {
    New-CimInstance -ClassName Win32_PageFileSetting -Property @{ Name = 'C:\pagefile.sys'; InitialSize = $pagefileMB; MaximumSize = $pagefileMB } | Out-Null
}
Write-Host "Set C:\pagefile.sys -> Fixed $pagefileMB MB ($PagefileGB GB) on NVMe SSD" -ForegroundColor Green

Write-Host "`n=== 2. Tuning Windows Foreground Scheduler (Anti-Freeze at 100% CPU) ===" -ForegroundColor Cyan
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" -Name "Win32PrioritySeparation" -Type DWord -Value 0x26
Write-Host "Set Win32PrioritySeparation = 0x26 (short, variable, foreground-boosted quanta)" -ForegroundColor Green

Write-Host "`n=== 3. Adding Windows Defender Real-Time Scan Exclusions ===" -ForegroundColor Cyan
$exclusions = @(
    $ModelsPath,
    "$env:USERPROFILE\.lmstudio\models",
    $ProjectPath
)
foreach ($p in $exclusions) {
    if ($p -and (Test-Path $p)) {
        Add-MpPreference -ExclusionPath $p -ErrorAction SilentlyContinue
        Write-Host "Excluded: $p" -ForegroundColor Green
    }
}

Write-Host "`n=== 4. Lowering Live Background Priority for OneDrive (Immediate) ===" -ForegroundColor Cyan
Get-Process OneDrive -ErrorAction SilentlyContinue | ForEach-Object {
    try {
        $_.PriorityClass = 'BelowNormal'
        Write-Host "Set OneDrive (PID $($_.Id)) -> BelowNormal" -ForegroundColor Green
    } catch {}
}

Write-Host "`n=== Final Page File Configuration (Active After Reboot) ===" -ForegroundColor Cyan
Get-CimInstance Win32_PageFileSetting | Format-Table Name, InitialSize, MaximumSize -AutoSize
Write-Host "All optimizations applied! Restart Windows once for the fixed NVMe pagefile and scheduler tuning to take full effect." -ForegroundColor Yellow
Pause
