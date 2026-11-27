# Fix catalog

Exact values and procedures. Ask before each change (see the permission levels in SKILL.md), and record old values so they can be undone.

## Contents
- Background apps
- Windows settings (registry values)
- NVIDIA settings
- FPS limiters
- Wrong GPU, laptops
- Thermal, RAM, storage, drivers
- Clean GPU driver install (DDU)
- DPC latency
- VBS / virtualization
- Overlays, audio add-ons, laptop maker utilities

## Background apps
- **Close:** `Stop-Process -Name <name>`.
  - For apps with a watchdog (e.g. Lively.Watchdog), stop the watchdog first or it relaunches the app.
  - Browsers: call `CloseMainWindow()` first so tabs restore, then end leftovers.
  - Don't touch `msedgewebview2`; other apps use it.
- **Before closing anything that may provide a virtual audio device** (NVIDIA Broadcast, Voicemod, voice changers), run `scripts/default_audio.ps1`.
- **Disable autostart the way Task Manager does:**
  - Run-key apps: `HKCU/HKLM\...\Explorer\StartupApproved\Run` value. Byte 0 = 0x03 means disabled (0x02 enabled); keep the FILETIME bytes.
  - Store apps: `HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\<pkg>\<task>`, `State` = 1 (2 = enabled).
  - Never delete Run keys; disabling is reversible.
- **Recorders:** keep only one (Medal, OBS, NVIDIA, or Game Bar). A background clip recorder can take 10%+ of the GPU.
- **Animated wallpapers:** enable "pause when a fullscreen app runs", or use a static wallpaper.

## Windows settings (per-user unless noted; take effect immediately unless noted)
| Setting | Key | Value |
|---|---|---|
| Game Mode on | `HKCU\Software\Microsoft\GameBar` `AutoGameModeEnabled` | 1 (DWORD) |
| Game Bar background recording off | `HKCU\System\GameConfigStore` `GameDVR_Enabled` | 0 |
| | `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR` `AppCaptureEnabled` | 0 |
| Hardware-accelerated GPU scheduling (admin, reboot) | `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers` `HwSchMode` | 2 = on, 1 = off |
| Disable MPO (last resort for multi-monitor/video stutter; reboot) | `HKLM\SOFTWARE\Microsoft\Windows\Dwm` `OverlayTestMode` | 5 (delete the value to undo) |

All of these can also be changed in the Settings app (Gaming > Game Mode; System > Display > Graphics). Delivery Optimization peer uploads: Settings > Windows Update > Advanced > Delivery Optimization.

## NVIDIA (guide the user in NVIDIA Control Panel / NVIDIA app)
- **Power management:** "Prefer maximum performance", per game, not globally. This fixed several periodic-stutter and DPC cases.
- **Low Latency Mode:**
  - Off when the game has Reflex (Reflex overrides it).
  - Ultra for DX9/DX11 games without Reflex when not otherwise frame-capped.
- **Shader cache size:** 10 GB or Unlimited on an SSD.
- **G-Sync:** on; V-Sync on in the control panel with in-game V-Sync off; cap FPS ~3 below refresh (Reflex caps automatically).
- **RTX 50 + frame generation:** don't force V-Sync in the driver (reported stutter).

## FPS limiters (Blur Busters tests)
1. In-game limiter, or Reflex's own cap: no added latency.
2. RTSS: ~1 frame or less, excellent pacing.
3. NVIDIA driver cap: ~2 frames in older tests.

## Wrong GPU, laptops
- Systems with an integrated plus a dedicated GPU: games set to "Power saving" (UserGpuPreferences `GpuPreference=1`) run on the iGPU. Set them to High performance in Settings > Display > Graphics. New Java/emulator runtimes may need adding.
- Laptops:
  - Stay plugged in, power mode Best performance.
  - Dedicated GPU per game, or a MUX/dGPU-only mode if available.
  - Battery throttles CPU and GPU hard.

## Thermal, RAM, storage, drivers
- **Thermal:** clean dust, check that fans spin, sensible fan curves (FanControl, BIOS), re-paste old coolers. Watch temps over a full session, not at idle.
- **RAM:**
  - EXPO/XMP on in BIOS (the user does it); two sticks in A2/B2.
  - Keep the page file system-managed; never disable it.
- **Storage:** keep 15-20% free (Storage Sense, %TEMP%, move games). Health via `Get-PhysicalDisk` or CrystalDiskInfo. SSD firmware via the vendor tool.
- **Drivers:**
  - Roll back if stutter started after an update.
  - Clean install only for crashes, TDRs or a broken install.
  - Chipset driver from AMD/Intel.
  - After a Windows update causes trouble, look for a GPU hotfix driver first.

## Clean GPU driver install (DDU)
1. Download the new driver first.
2. Extract DDU to `C:\DDU`, not a user folder (it may not load in Safe Mode otherwise).
3. Disconnect the internet so Windows Update doesn't push a driver mid-way (DDU also has an option to block this).
4. Boot into Safe Mode (recommended).
5. In DDU: GPU, then the vendor, then "Clean and restart".
6. Install the downloaded driver, reconnect, reboot.
7. Device Manager should not show "Microsoft Basic Display Adapter".

## DPC latency (audio crackle plus stutter)
- Run LatencyMon for 10-15 minutes while the problem happens.
- Ignore `rspLLL64.sys`; it is LatencyMon's own driver.
- What the culprit points to:
  - `ndis`/`tcpip`/Wi-Fi driver: update the driver, use Ethernet or a PCIe Wi-Fi card.
  - `nvlddmkm`/`dxgkrnl`: NVIDIA "Prefer maximum performance", DDU clean install or rollback, disable unused NVIDIA HD Audio, BIOS update.
  - `HDAudBus`/USB audio: audio driver; remove audio enhancers.
  - `ACPI.sys`: BIOS or power settings.
  - `storport`/`stornvme`: storage driver or firmware.
  - `wdf01000.sys`: a framework many drivers use. Disable network, audio and USB controllers one at a time to find the real one.
- Disable devices only with a yes, and re-enable them after testing.

## VBS / virtualization
- Check why VBS runs with `Win32_OptionalFeature` (lag_scan does). Any of these keep the hypervisor on: Hyper-V, Virtual Machine Platform, Windows Hypervisor Platform, WSL2, Sandbox, Memory Integrity.
- Android emulators (BlueStacks Hyper-V build) and WSL2 need them. BlueStacks says Hyper-V gives no gameplay benefit.
- Turning these off is a security and feature trade-off; explicit yes only.

## Overlays, audio add-ons, laptop maker utilities
- **Overlays:**
  - Steam, Discord, NVIDIA (Alt+Z), EA app and Xbox overlays can be turned off; do so while testing.
  - The Epic Online Services overlay can't be disabled (per Epic). It reportedly stutters with 8000 Hz mice, so lower the polling rate.
- **Audio enhancers:** Nahimic and Sonic Studio (ASUS/MSI) are frequent stutter and crash suspects.
  - Disable the service, or remove the driver with "attempt to remove the driver" ticked, or it reinstalls every boot.
  - The user loses EQ features.
- **Virtual audio cables** (voice changers, Broadcast): DPC/crackle suspects; check in LatencyMon.
- **Laptop maker utilities** (HP OMEN Gaming Hub, Dell SupportAssist, Lenovo Vantage, MSI Center, Armoury Crate):
  - Test with the utility closed.
  - Some laptops need the utility for fan/performance modes; warn the user before uninstalling.
- **8000 Hz mice:** stutter in CPU-bound or older games. Use 1000-2000 Hz.

## Sources
- [Blur Busters: in-game vs external FPS limiters](https://www.blurbusters.com/gsync/gsync101-input-lag-tests-and-settings/11/)
- [NZXT: clean GPU driver install with DDU](https://nzxt.com/blogs/news/clean-install-gpu-drivers-ddu)
- [BlueStacks: Hyper-V](https://www.bluestacks.com/blog/bluestacks-exclusives/bluestacks-hyper-v-enabled-en.html)
- [Epic: EOS overlay can't be disabled](https://www.epicgames.com/help/epic-games-store-c-202300000001639/tutorials-c-202300000001731/can-i-disable-the-epic-online-services-overlay-a202300000014211)
- [Guru3D: nvlddmkm DPC latency](https://forums.guru3d.com/threads/extremely-high-dpc-latency-in-nvlddmkm-sys.460736/)
- [How-To Geek: NVIDIA Ultra Low Latency](https://www.howtogeek.com/437761/how-to-enable-ultra-low-latency-mode-for-nvidia-graphics)
