# PC Lag Doctor: a Claude skill for Windows lag, stutter and hidden malware

A [Claude Code](https://docs.claude.com/en/docs/claude-code) / Agent Skill that turns Claude into a careful Windows performance technician. Tell it "my game stutters" or "my PC is slow" and it will:

1. **Classify the symptom.** Constant low FPS, hitches, stutter at a fixed interval, ping spikes, crashes and idle CPU/GPU load each point somewhere different.
2. **Scan the PC with read-only PowerShell scripts.** The scans change nothing and need no admin rights.
3. **Match the findings** against common causes and real, solved forum cases.
4. **Propose fixes safest-first, and ask before every change.** Old values are recorded so changes can be undone.
5. **Verify** with a before/after measurement.

It also covers resource-stealing malware: crypto-miners, proxyware, adware and malicious extensions, infostealers, the Steam-forum and fake-CAPTCHA "ClickFix" attacks, how they hide, and how to remove them safely.

## What's inside

```
pc-lag-doctor/
├── SKILL.md                      workflow, permission rules, reading gotchas
├── scripts/
│   ├── lag_scan.ps1              read-only performance scan (~20-35 s)
│   ├── malware_scan.ps1          read-only malware/miner/adware scan (~20 s)
│   └── default_audio.ps1         shows default speaker/mic before closing audio apps
└── references/
    ├── causes-checklist.md       13 most common causes and how to check each
    ├── fix-catalog.md            exact registry values, NVIDIA settings, DDU, DPC latency, VBS
    ├── real-cases.md             solved forum cases by symptom (fixed-interval stutter, 2nd monitor, RTX 50, AM5, Windows updates)
    ├── game-fixes.md             Rocket League, Forza Horizon 5, Spider-Man 2, CoD, Elden Ring, Roblox, Valorant, NFS Heat, Minecraft
    ├── network.md                ping vs FPS, pathping, bufferbloat, Wi-Fi, Bluetooth, DNS myth
    ├── hardware-instability.md   Kernel-Power 41, TDRs, WHEA, PSU/RAM/CPU/GPU testing
    ├── malware-threats.md        miners, proxyware, adware, stealers: spread, hiding, indicators
    └── malware-removal.md        removal order, infostealer aftermath, when to reset, prevention
```

## Install

**Claude Code (personal, all projects):** copy the `pc-lag-doctor` folder to `~/.claude/skills/` (on Windows: `%USERPROFILE%\.claude\skills\`).

**Claude Code (one project):** copy it to `<project>/.claude/skills/`.

Then just describe the problem: "my game keeps stuttering", "optimize my PC for Rocket League", "is there a miner on my PC?". The skill triggers on lag, stutter, FPS-drop, slow-PC and malware-check requests.

## Running the scans yourself

From PowerShell (Windows 10/11, PowerShell 5.1+):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\lag_scan.ps1 -Out "$env:TEMP\lag_scan.txt"
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\malware_scan.ps1 -Out "$env:TEMP\malware_scan.txt"
```

- Use `-NoPing` with `lag_scan.ps1` to skip the ping test.
- Run `malware_scan.ps1` from an elevated PowerShell to also see Defender exclusions and all WMI subscriptions.
- For game lag, run the scan while the game is open. For miner checks, run it with nothing open.

The scripts **only read**. They don't change settings, delete files, upload anything or contact any server except the ping test (your router and 1.1.1.1). Read them first; they're plain PowerShell.

## Safety design

- Every change requires your approval. Windows, security and driver changes are confirmed one by one, and downloads are named with their official source.
- It never kills your game, its launcher or anti-cheat, your security software, or the app providing your default audio device.
- It refuses known-harmful "optimizations": debloat scripts, registry cleaners, disabling Defender, Windows Update or the page file, and DNS "ping boosts".
- A malware-scan hit is treated as a lead, not proof, and confirmed with Defender, the Defender Offline scan and a second-opinion scanner before anything is removed.

## Limitations

- Windows only. Some checks are NVIDIA-specific (via `nvidia-smi`); AMD and Intel GPUs still get the per-process GPU and VRAM numbers from Windows counters.
- The checks are English-locale tested; most use locale-independent WMI/CIM classes.
- Forum-sourced fixes are marked as such. Hardware, games and drivers change, so verify before relying on any single tip.
- Not a replacement for an antivirus or professional incident response.

## Sources

Every reference file lists its sources (Microsoft, NVIDIA, AMD, Epic, Blur Busters, BleepingComputer, Kaspersky, Huntress, Malwarebytes, Tom's Hardware, Steam Community and others). Research current as of late 2026.

## License

MIT. See [LICENSE](LICENSE).
