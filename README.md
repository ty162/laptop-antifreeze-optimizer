# Laptop Anti-Freeze & NVMe Pagefile Optimizer

A lightweight, reversible Windows 10/11 PowerShell utility designed to stop UI freezes during heavy local AI inference (LM Studio / `llama.cpp`), game development (Godot, Roblox Studio, Blender), and 100% CPU builds on 16 GB RAM laptops.

## What It Does
1. **Fixed NVMe Pagefile (`C:\pagefile.sys` → `32 GB`):** Locks the page file to a fixed size on your fast internal NVMe SSD to eliminate dynamic resize/fragmentation stalls under heavy memory pressure (and removes any unsafe page file on external USB drives).
2. **Foreground Scheduler Anti-Freeze (`Win32PrioritySeparation = 0x26`):** Configures Windows for short, variable, foreground-boosted CPU quanta so your mouse, taskbar, and active window stay responsive even at 100% CPU.
3. **Windows Defender Real-Time Scan Exclusions:** Excludes existing local LLM model folders (`D:\LMStudioModels`, `%USERPROFILE%\.lmstudio\models`) and your local coding projects folder from real-time scan I/O spikes.
4. **Background Sync Priority Trim:** Sets `OneDrive` to `BelowNormal` CPU priority so background syncing doesn't cause foreground stutters.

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
