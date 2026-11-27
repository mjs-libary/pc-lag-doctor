# Common causes of PC lag, and how to check each

Work top-down: most common and cheapest to check first. `lag_scan.ps1` covers most of these checks.

1. **Background apps, overlays, recorders.**
   - Usual suspects:
     - browsers (hardware acceleration, video tabs)
     - Discord/Steam/Epic/NVIDIA/Xbox overlays
     - clip recorders (Medal, Outplayed, OBS, Xbox Game Bar capture); two at once is common
     - NVIDIA Broadcast AI effects
     - animated wallpapers (Lively/mpv, Wallpaper Engine)
     - RGB/peripheral suites (Armoury Crate, iCUE, Synapse, SignalRGB)
   - Check: top processes by CPU/RAM, per-process GPU load and VRAM.
2. **VRAM overflow.** Settings exceed graphics memory and spill into system RAM over PCIe, causing hitches.
   - Check: VRAM used vs total with the game running. Above ~90% means frame-time spikes.
   - Fix: DLSS/FSR, textures one step down, ray tracing off, close GPU-using apps.
3. **RAM exhaustion, paging, memory config.**
   - Check: committed memory near its limit, hard faults/sec.
   - Single-channel RAM (one stick) or EXPO/XMP off: compare rated vs configured speed.
4. **Thermal throttling.**
   - Thresholds: CPU ~90-95°C or GPU 83°C+ under load.
   - Causes: dust, dead fans, bad fan curves, old paste.
   - Check: nvidia-smi temperature and limit reasons. CPU temps need an elevated sensor tool (HWiNFO, LibreHardwareMonitor).
5. **Drivers.**
   - Outdated or corrupt GPU driver, or stutter that began right after a driver update (roll back or clean install).
   - The AMD chipset driver matters on Ryzen.
6. **DPC/ISR latency.** Driver-level hitches from audio, Wi-Fi/network (ndis.sys, tcpip.sys), Bluetooth, USB, GPU, storage, RGB/monitoring tools, or several sensor-polling tools at once.
   - Tool: LatencyMon; the Drivers tab names the culprit.
   - Isolate with a clean boot, changing one variable at a time.
7. **Windows settings:**
   - Game Mode on.
   - HAGS on (required for DLSS Frame Generation).
   - Game Bar background capture off if another recorder runs.
   - VBS/Memory Integrity costs about 0-10% FPS (about 5% on average). Microsoft suggests turning it off for gaming, but it's a security trade-off, so only with the user's explicit OK.
   - Balanced power plan is fine for modern Ryzen desktops. On laptops, use "Best performance" while plugged in.
8. **VSync and frame pacing.** VSync with FPS just below refresh causes microstutter. Use G-Sync/FreeSync plus an FPS cap a few frames below refresh. Judge by frame times, not average FPS.
9. **Shader compilation stutter.** DX12/Unreal games hitch the first time an effect appears. Let shaders precompile. Driver updates reset the cache.
10. **Storage.**
    - System SSD nearly full (keep 15-20% free).
    - Drive health not "Healthy".
    - Game installed on an HDD.
11. **AMD fTPM stutter** (AMD PA-410). Fixed in BIOS with AGESA 1.2.0.7+. Mostly AM4/old-BIOS; AM5 BIOSes include the fix.
12. **Malware / PUPs / miners.**
    - Signs: high CPU/GPU at idle, unsigned processes in AppData/Temp, odd scheduled tasks.
    - See `malware-threats.md`.
13. **Network vs local.**
    - Rubber-banding and ping spikes = network (Wi-Fi, bandwidth hogs).
    - FPS stutter = local PC.

## Sources
- [PCGameCheck: fix stuttering & frame drops (2026)](https://pcgamecheck.com/blog/how-to-fix-stuttering-frame-drops-2026)
- [Wccftech: diagnosing high DPC latency](https://wccftech.com/how-to/how-to-diagnose-and-fix-high-dpc-latency-in-windows/)
- [Tom's Hardware: VBS performance hit](https://www.tomshardware.com/news/windows-vbs-harms-performance-rtx-4090)
- [AMD PA-410 (fTPM stutter)](https://www.amd.com/en/resources/support-articles/faqs/PA-410.html)
- [AWD-IT: why is my gaming PC stuttering](https://www.awd-it.co.uk/gaming-news/why-is-my-gaming-pc-stuttering.html)
- [HP: fix stuttering in games](https://www.hp.com/us-en/shop/tech-takes/fix-stuttering-in-games)
