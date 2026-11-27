---
name: pc-lag-doctor
description: Diagnose and fix Windows PC lag, stutter, FPS drops, freezes, ping spikes and slowdowns, including hidden crypto-miners, adware and other resource-stealing malware. Runs tested read-only PowerShell scans, matches the symptom to real-world cases, then applies fixes safest-first with the user's approval. Use this whenever someone says their PC or a game is laggy, stuttering, choppy, dropping frames, slow, freezing, overheating, randomly shutting down, rubber-banding, or asks to "optimize my PC", "make my game run better", check for miners/spyware/malware, or speed up Windows, even if they don't use the word "lag".
compatibility: Windows 10/11 with Windows PowerShell 5.1+. nvidia-smi (ships with NVIDIA drivers) is used when present. Some checks are richer in an elevated (admin) run.
---

# PC Lag Doctor

A field-tested workflow for finding what is actually slowing a Windows PC down and fixing it without breaking anything. The two scan scripts only read; every change goes through the user first.

## Why this order matters

Most lag has a boring cause: a background app, a full graphics memory, a Windows setting, Wi-Fi. Exotic fixes (registry tweaks, debloat scripts) rarely help and often break things. So: measure first, fix the cheapest proven cause, verify, and only then go deeper.

## 1. Classify the symptom

Infer from what the user said, or ask one short question. The pattern points to the cause:

| Symptom | Usually |
|---|---|
| Low FPS all the time | settings too high for the GPU, graphics memory (VRAM) full, game on the integrated GPU, power mode, overheating |
| Hitches with OK average FPS | background apps/recorders, VRAM overflow, shader compilation, driver latency (DPC), paging, frame pacing |
| Stutter at a **fixed interval** | something periodic in the background. Ask "how many seconds apart?" and see `references/real-cases.md` |
| Whole PC slow, desktop laggy too | RAM or disk full, startup bloat, malware, failing drive |
| Rubber-banding, teleporting, ping spikes | network, not the PC. See `references/network.md` |
| Gets worse the longer you play | heat, memory leak, overlay leak, Bluetooth controller |
| PC turns off / freezes / "display driver stopped responding" | hardware instability. See `references/hardware-instability.md` |
| Busy fans and CPU/GPU load with nothing open | crypto-miner suspect. See `references/malware-threats.md` |

## 2. Scan (read-only)

Run the scans from this skill's `scripts/` folder. They change nothing and need no admin rights. Write output to a temp/scratch folder and read it back.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill>/scripts/lag_scan.ps1" -Out "<scratch>/lag_scan.txt"
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill>/scripts/malware_scan.ps1" -Out "<scratch>/malware_scan.txt"
```

- **lag_scan.ps1** (~20-35 s; `-NoPing` skips the ping test) covers:
  - system specs and RAM channels
  - a 3-second CPU sample and RAM use by app
  - memory pressure
  - GPU load, clocks and limit reasons, PCIe link, per-app GPU load and VRAM
  - storage
  - known lag-causing software by category
  - startup entries with on/off state, scheduled tasks
  - Windows gaming settings: Game Mode, GPU scheduling (HAGS), Game Bar capture, VBS/Memory Integrity, power plan, virtualization features, MPO, inpoutx64
  - Defender status
  - event-log crashes and driver resets
  - network adapter, driver and Bluetooth, with a ping to the router vs the internet
- **malware_scan.ps1** (~20 s):
  - leftovers from known 2025-26 campaigns
  - miner and proxyware processes, Windows process names in the wrong folder
  - unsigned programs in user folders
  - connections to mining-pool ports
  - Defender tampering, scheduled tasks/autostarts/services with suspicious commands, IFEO hijacks, WMI persistence
  - hosts file, proxy, DNS, root certificates
  - browser policies and extensions
  - ClickFix traces
  - new unsigned files
  - Defender exclusions only appear in an elevated run. Offer it; the user approves the UAC prompt:
    `Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','"<script>"','-Out','"<file>"'`
- **default_audio.ps1** prints the default speaker and mic. Run it before closing any app that might provide a virtual audio device (NVIDIA Broadcast, Voicemod, voice changers, Discord tools). Closing the app behind the default device kills game sound or voice chat.

**Scan while the problem is happening.** For game lag, have the game running (alt-tabbed) so VRAM, GPU share and CPU reflect reality. For miner checks, run with nothing open.

**Reading gotchas** (each one learned from a false alarm):
- **Kernel-Power 41 with bugcheck 0** = power cut, held power button or hard freeze, not a blue screen. Ask if they held the button.
- **Event IDs 129/153 from Hyper-V or Kernel-Boot** are harmless boot messages. lag_scan only counts storage drivers.
- **dwm.exe using 2-3 GB VRAM at 4K** is normal. mpv.exe is often an animated-wallpaper renderer (Lively).
- **nvidia-smi limit reasons:**
  - "Reliability" or "SW Power Cap" under load = normal boost limits.
  - Thermal or HW slowdown = a real problem.
- **Startup entries:** [OFF] doesn't mean not running. Users often launch Medal, Broadcast and the like by hand.
- **Legit apps live in AppData too** (Discord, Spotify, game launchers). Judge by signature and publisher, not location.
- **A malware_scan CHECK is a lead, not proof.**

## 3. Propose, get approval, fix

Present findings as a short list ranked by impact, each with what it costs the user (for example, "closing Medal = no instant replays until you reopen it"). Ask before acting. Close-app and settings choices work well as a multi-select question.

**Permission levels:**
- Closing apps, disabling an app's autostart: propose, act on an OK. Never kill the game, its launcher or anti-cheat, the user's voice-chat app, or security software.
- Windows, power, security, Device Manager or firewall changes: explicit yes per change. Record the old value so it can be undone.
- A game's own settings or config files: optional, only on an explicit yes. Many users want their in-game look untouched. Edit config files only with the game closed, after a backup.
- Downloads (LatencyMon, DDU, Autoruns, second-opinion scanners, drivers): ask first with name and official source.
- Deleting anything, uninstalling, Defender exclusions, turning off security features: confirm explicitly and explain the trade-off.
- BIOS changes (EXPO, PBO, PCIe Gen): guide the user; they do it.

Work safest-first:
1. Close or disable background hogs.
2. Windows settings.
3. Game/driver settings.
4. Network.
5. Hardware tests.
6. Malware cleanup.

The fix catalog with exact registry values and procedures is in `references/fix-catalog.md`.

## 4. Verify

Re-measure the same thing under the same conditions: re-run the scan, or the relevant nvidia-smi / per-app GPU sample while the game runs. Report before and after in a small table (VRAM used, the game's GPU share, CPU, ping). Tell the user to judge in-game by smoothness and 1% lows, not average FPS.

## 5. Don'ts (explain if asked)

- Debloat scripts, "game booster", "PC optimizer", "driver updater" and registry-cleaner apps: many are PUPs, and they break Windows Update or Defender.
- Disabling the page file, Defender, Windows Update or SysMain.
- HPET/bcdedit, Nagle/TCP registry and core-parking tweaks, Realtime priority.
- "Best gaming DNS" for ping (DNS doesn't change in-game ping).

## Reference map (read only what the case needs)

| File | Read when |
|---|---|
| `references/causes-checklist.md` | You need the full list of common causes and how to check each |
| `references/fix-catalog.md` | Applying a fix: registry values, NVIDIA settings, DDU steps, FPS limiters, VBS, laptops |
| `references/real-cases.md` | Matching a symptom to solved forum cases (fixed-interval stutter, second monitor, drops after 30 min, RTX 50, AM5, Windows updates, DPC) |
| `references/game-fixes.md` | Game-specific tips: Rocket League, Forza Horizon 5, Spider-Man 2, Call of Duty, Elden Ring, Roblox, Valorant, NFS Heat, Minecraft Java, UE5; shader vs traversal stutter |
| `references/network.md` | Ping, packet loss, rubber-banding, Wi-Fi, bufferbloat, Bluetooth interference |
| `references/hardware-instability.md` | Crashes, sudden shutdowns, TDRs, WHEA, PSU/RAM/CPU/GPU stability testing |
| `references/malware-threats.md` | What miners, proxyware, adware and stealers do, how they reach gamers and hide |
| `references/malware-removal.md` | Removing malware safely, infostealer aftermath, when to reset Windows, prevention |
