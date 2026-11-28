# Laptop Anti-Freeze & NVMe Pagefile Optimizer

A lightweight, reversible Windows 10/11 PowerShell utility designed to stop UI freezes during heavy local AI inference (LM Studio / `llama.cpp`), game development (Godot, Roblox Studio, Blender), and 100% CPU builds on 16 GB RAM laptops.

## What It Does
1. **Fixes Intel Wi-Fi (`Netwtw14`) & USB Power-Saving Freezes:** Disables Wi-Fi adapter power-saving sleep (`PnPCapabilities = 24`) and disables USB Selective Suspend on the active power plan.
2. **Disables Windows HAGS (`HwSchMode = 1`):** Prevents desktop/mouse UI deadlocks when 8 GB laptop GPUs (e.g., RTX 4070 Laptop) hit VRAM limits during local AI inference.
3. **Safe ASUS Service Trim:** Stops and sets non-essential/crashing ASUS diagnostic & AURA services (`ASUSSystemAnalysis`, `ASUSSystemDiagnosis`, `ASUSSoftwareManager`, `AsusAppService`, `LightingService`) to `Manual` while keeping core fan/keyboard services intact.
4. **Fixed NVMe Pagefile (`C:\pagefile.sys` → `32 GB`):** Locks the page file to a fixed size on your fast internal NVMe SSD to eliminate dynamic resize/fragmentation stalls under heavy memory pressure (and removes any unsafe page file on external USB drives).
5. **Foreground Scheduler Anti-Freeze (`Win32PrioritySeparation = 0x26`) + Defender Exclusions + OneDrive Priority:** Keeps UI responsive at 100% CPU, excludes local model & coding folders from Defender real-time I/O spikes, and sets `OneDrive` to `BelowNormal`.

## Usage
1. Double-click **`Optimize_Laptop_AntiFreeze.bat`** (or run `Optimize_Laptop_AntiFreeze.ps1` in PowerShell).
2. Accept the Windows Administrator (UAC) prompt.
3. **Restart Windows once** so the fixed pagefile and scheduler settings take full effect.

### Optional Custom Parameters
```powershell
.\Optimize_Laptop_AntiFreeze.ps1 -PagefileGB 32 -ModelsPath "D:\LMStudioModels" -ProjectPath "C:\Dev"
```

## How to Revert
- **Pagefile:** `Win + R` → `sysdm.cpl` → *Advanced* → *Performance Settings* → *Advanced* → *Virtual Memory* → check **Automatically manage paging file size for all drives**.
- **Scheduler:** Set `HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl\Win32PrioritySeparation` back to `0x02` (Windows default).
- **Defender Exclusions:** Remove in *Windows Security → Virus & threat protection → Manage settings → Exclusions*.
