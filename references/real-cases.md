# Real-world cases: symptom → cause → fix that worked

Collected from forum threads (Steam Community, Tom's Hardware, Linus Tech Tips, NVIDIA, Intel, Guru3D, Microsoft Q&A) and tech news. Most cases are single-user reports, so try the cheapest fix first and change one thing at a time. "Confirmed" means a vendor, Microsoft or many users confirmed it.

## Stutter at a fixed interval: ask how many seconds apart
- **~2 s:**
  - NVIDIA power management set to "Prefer maximum performance" fixed it (RTX 4080).
  - A monitor overclocked above native refresh also causes it; set native.
- **~10 s:**
  - ASUS Armoury Crate; removing it with ASUS's uninstall tool fixed it.
  - Another case: Power Options > PCI Express > Link State Power Management off.
- **~30 s on the dot:**
  - AVG antivirus service; uninstalling fixed it.
  - Norton's "game optimization" feature caused the same; turning the feature off fixed it.
- **~60 s, Wi-Fi ping spike to ~1 s:** WLAN AutoConfig background network scans (confirmed by many).
  - Fixes: Ethernet; on Intel adapters, "Global BG Scan Blocking"; or `netsh wlan set autoconfig enabled=no interface="<name>"` while gaming (re-enable it to change networks).
  - Some cheap routers hop channels every minute; test on 5 GHz or wired.
- **~60 s:** desktop wallpaper slideshow; turning it off fixed it.
- **Every few seconds, robotic audio or USB dropouts:** a cheap or faulty USB device (webcam, DAC, wheel/shifter HID).
  - Unplug devices one at a time.
  - Turn off USB selective suspend and USB power management.
  - Put the mouse and keyboard on USB 2.0 ports.
- **Rhythmic stutter after KB5077181 (Feb 2026):** one user's fix was turning off Fullscreen Optimizations for the game (exe > Properties > Compatibility). Not confirmed by Microsoft.

## Only with a second monitor or a video playing
- **Mixed refresh rates (e.g. 144 + 60 Hz):**
  - Set both monitors to the same refresh rate.
  - G-Sync off on the second monitor, or G-Sync fullscreen-only.
  - Second monitor on the motherboard/iGPU output for videos.
  - Last resort: disable MPO (see fix-catalog).
- **Discord, Chrome or Brave hardware acceleration:** turning it off in Discord (Settings > Advanced) removed "95%" of the stutter for one user. Not everyone is helped.

## FPS drops after 20-60 minutes
- Overheating from a dusty cooler (thread marked solved). Watch temps for a full session.
- **Forza Horizon 5:** the NVIDIA overlay leaks memory after ~1 h; turn it off along with Game Bar. Microsoft lists FH5 performance degrading in long sessions as a known issue; restarting the game helps.
- **Forza Horizon 6:**
  - Shader cache set to Unlimited fixed it.
  - Verifying game files fixed it.
  - A Bluetooth controller was the cause for several users; a wired cable fixed it.
- **Drivers:** a Studio driver or rollback fixed some cases; a BIOS update fixed one.
- **VRAM above 90%:** frame-time spikes.

## DPC latency (audio crackle plus stutter)
- `rspLLL64.sys` is LatencyMon itself; ignore it.
- `wdf01000.sys`: disable controllers one at a time to find the real driver.
- `nvlddmkm`/`dxgkrnl`: Prefer maximum performance, DDU, rollback, disable unused NVIDIA HD Audio, BIOS update.
- Nahimic / Sonic Studio caused stutter and crashes; disabling them fixed it (they reinstall unless the driver is removed).
- One-offs: lowering RAM speed; fixing the page file when hard faults were high.

## RTX 50 series (2025 threads)
- Frame generation plus driver-forced V-Sync = stutter.
- Some fixed stutter by turning G-Sync off or HAGS off. That conflicts with frame generation needing HAGS, so test it.
- Driver regressions: roll back with DDU to the last stable driver.
- PCIe link stuck at Gen1/x1 (boot stutter, black screens, audio crackle):
  - Check with nvidia-smi `pcie.link.*` (lag_scan shows it) or the GPU-Z render test.
  - Fixes: slot set to Gen4 in BIOS, Spread Spectrum on, BIOS update (Gigabyte shipped fixes), reseat the card, no riser.

## AM5 / Ryzen
- EXPO instability: raise DRAM voltage from 1.35 to 1.40 V, or lower the speed one step.
- Toggle Memory Context Restore.
- After a BIOS update, fully power off and clear CMOS.
- Install the chipset driver from AMD (one user said it made things worse).
- Last resort: C-states off.

## Windows updates
- **Oct 2025, KB5066835** (confirmed): FPS drop on NVIDIA; NVIDIA fixed it with a hotfix driver.
- **Aug 2026, KB5121003 and later** (confirmed): games crash or freeze (ARC Raiders, The Finals, MARVEL Tōkon) when the RGB-tool driver `inpoutx64.sys` is installed.
  - Microsoft's workaround: `HKLM\SYSTEM\CurrentControlSet\Services\inpoutx64` `Start` = 4 (breaks RGB control).
  - A permanent fix rolled out later. lag_scan flags the driver.
- **General:** stutter starting right after an update → look for a GPU hotfix driver, then uninstall that update (with a yes).

## Disk at 100%
- Find the process in Resource Monitor > Disk.
- Search indexer: rebuild it, or delete its database.
- Update SSD firmware with the vendor tool and check SMART. An overheating SSD died in one case.

## Defender (MsMpEng) high CPU while gaming
- A narrow exclusion for the game folder only (never a whole drive, Downloads or MsMpEng). Security trade-off, so it needs a yes.
- Move scheduled scans to idle.
- Defender Performance Analyzer (`New-MpPerformanceRecording`, admin).
- Never turn Defender off.

## Research notes
- WebSearch can't reach reddit.com (it blocks crawlers).
- NVIDIA GeForce forum threads often fail in web-fetch (JS-only page).
- These load fine: Steam Community, Tom's Hardware forums, LTT, Microsoft Q&A, BleepingComputer, Notebookcheck.

## Sources
- [Steam: micro stutter every 10 s](https://steamcommunity.com/discussions/forum/0/3801650943416088985/)
- [LTT: stutter every 10 s (Armoury Crate)](https://linustechtips.com/topic/1377644-hardware-or-software-causing-stutter-every-10-seconds/)
- [Tom's Hardware: stutter every 30 s](https://forums.tomshardware.com/threads/game-stuttering-every-30-seconds-on-the-dot.3706231/)
- [NVIDIA forum: wallpaper slideshow stutter](https://www.nvidia.com/en-us/geforce/forums/geforce-graphics-cards/5/403457/frequent-stutteringhitching-in-games-rtx-3080-fe/)
- [Intel community: 60-second latency spike](https://community.intel.com/t5/Wireless/60-second-latency-spike/td-p/320925)
- [Tom's Hardware: 60 Hz second monitor](https://forums.tomshardware.com/threads/60-hz-second-monitor-causing-stutters-on-144-hz-main-monitor.3620264)
- [Tom's Hardware: Discord hardware acceleration](https://forums.tomshardware.com/threads/if-you-use-discord-and-facing-fps-stuttering-turn-this-option-off.3711630)
- [Steam FH5: G-Sync/VRR stutter](https://steamcommunity.com/app/1551360/discussions/0/3193611175985978582/)
- [Steam FH6: FPS drop after 30 min](https://steamcommunity.com/app/2483190/discussions/0/839502402944033935/)
- [HWCooling: Gigabyte PCIe fix for RTX 50](https://www.hwcooling.net/en/gigabyte-fixes-pcie-lanes-issue-on-boards-with-geforce-rtx-50/)
- [BleepingComputer: Microsoft's temporary fix (inpoutx64)](https://bleepingcomputer.com/news/microsoft/microsoft-shares-temporary-fix-for-windows-11-gaming-issues)
- [Notebookcheck: KB5077181 rhythmic stutter](https://www.notebookcheck.net/Reddit-erupts-over-KB5077181-New-update-triggers-rhythmic-gaming-stutter.1228602.0.html)
- [Windows Latest: frame drops after Windows 11 update](https://www.windowslatest.com/2025/12/01/gamers-confirm-frame-drops-after-windows-11-update-that-microsoft-wont-acknowledge-but-nvidia-has-fixed-it)
- [Microsoft Q&A: search indexer disk load](https://learn.microsoft.com/en-us/answers/questions/5607013/windows-11-search-indexer-causes-high-workload-and)
