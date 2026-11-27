# Game-specific fixes

General causes come first (see causes-checklist.md). These are the per-game extras.

## Shader vs traversal stutter (explain this to users)
- **Shader compilation stutter:** the game compiles a shader right before drawing a new effect. It happens the first time each effect appears and after every driver update (which resets the cache).
  - Fixes: let the shader pre-compile step finish, NVIDIA shader cache at 10 GB or Unlimited, don't clear caches, install the game on an SSD.
  - New: Microsoft Advanced Shader Delivery (NVIDIA driver 621.01+) ships precompiled shaders for supported titles; UE 5.8 adds support.
- **Traversal stutter:** hitches when crossing map areas or entering dense zones. It's engine asset streaming (common in UE4/UE5), and no user setting fully fixes it.
  - A fast SSD, RAM/VRAM headroom, and lower texture and view distance help a little.
- Forcing DX11 doesn't avoid shader stutter (per Epic).

## Rocket League (modified UE3, DX11, no Reflex)
- Config file: `<Documents>\My Games\Rocket League\TAGame\Config\TASystemSettings.ini`. Documents may be inside OneDrive. Edit only with the game closed, after a backup.
- Display mode: fullscreen beats windowed/borderless for input lag. Windowed shows up as a ResY slightly under native (e.g. 2146 instead of 2160) with `Fullscreen=False`.
- V-Sync off. Either cap FPS a few below refresh with G-Sync (the cap is set in-game) or run high and uncapped.
- Motion blur, depth of field and lens flares off is the common competitive choice; it also frees GPU headroom at 4K.
- ini tweaks (anecdotal):
  - `OneFrameThreadLag=False`: less input lag, lower FPS.
  - `AllowPerFrameSleep=False`: removes the 250 FPS cap.
- NVIDIA: Low Latency Mode Ultra for RocketLeague.exe (DX11, no Reflex); Prefer maximum performance.
- Network: client and server send rate High, input buffer Default (per Epic, a higher buffer = more input lag). F10 shows performance and network graphs.
- Stutter sources reported: Game DVR, NVIDIA overlay, clip recorders. A background recorder's encoder took ~11% of the GPU in one measurement.
- A controller over Bluetooth adds latency and shares 2.4 GHz with Wi-Fi; a wired cable is better.

## Forza Horizon 5
- VRAM: at 4K on a 12 GB card use DLSS, textures Ultra rather than Extreme, ray tracing off.
- Turn off the NVIDIA overlay and Game Bar (the overlay leaks memory after ~1 h).
- G-Sync fullscreen only, plus exclusive fullscreen. Cap FPS.
- HUD "Player designs" off when stuttering online.
- Wired controller if FPS drops after a while.
- Restart the game in long sessions (known memory issue).

## Marvel's Spider-Man 2 (Nixxes)
- Very VRAM-hungry. Very High textures want 12 GB+ and look about the same as High.
- On 12 GB cards: textures High/Medium, ray-traced reflections off, HAGS on, close GPU-using apps.
- Keep the game patched (several crash and stability patches). Avoid DirectStorage DLL-swap "fixes".

## Call of Duty (MW4 / BO7 era)
- Let the in-menu shader preloading finish. It re-runs after every driver update.
- Texture streaming is the main stutter source: textures one step down, keep VRAM use within the card.
- Turn off On-Demand Texture Streaming to remove a variable. Must be on an SSD.

## Elden Ring
- NVIDIA shader cache Unlimited. Verify game files.
- Cap at 60 FPS (engine cap). Turn off overlays (Steam, Discord, Afterburner).
- Disabling Easy Anti-Cheat helps some but means offline only: a last resort and the user's choice.

## Roblox
- Shift+F5 shows FPS and ping. Low FPS with normal ping = the PC. High ping (>100-150 ms) = the network, and graphics settings won't help.
- Graphics mode Manual, lower quality. Set a Max Frame Rate the PC holds steadily.
- Vulkan vs D3D11 varies by PC; test both. Check Windows didn't switch to a power-saving mode.
- Beware "FPS unlockers/boosters" and executors from YouTube or Discord: a common infostealer lure.

## Valorant / Riot
- Riot's official step: run the Riot Client as admin.
- If it started after a Windows update: reinstall Vanguard, reboot, and wait for the Vanguard tray icon before launching.
- Very high mouse polling rates can cause drops.

## Need for Speed Heat (Frostbite)
- High CPU use and stutter: community fixes are the Frostbite thread-limit `user.cfg`, CPU affinity, or the Octanium91 NFS_Heat_CPU_Load_FIX (GitHub; download only with the user's OK).
- Lock to 60 FPS for stable pacing. The EA app overlay can stutter.

## Minecraft Java (vanilla and modded)
- **FPS lag vs tick lag:** F3 shows FPS, memory % and the GPU in use. "Can't keep up!" in `logs/latest.log` = server/tick lag (entities, farms, chunk generation), not GPU.
- **RAM:**
  - Vanilla 2-4 GB, light mods 4-6 GB, heavy packs 6-8 GB; rarely more than 10 GB.
  - Too much RAM lengthens garbage-collection pauses.
  - Set it in the launcher's JVM args (`-Xmx8G`) or the launcher's memory slider.
- **Performance mods** (never mix OptiFine with Sodium-type mods):
  - Fabric: Sodium, Lithium, FerriteCore, ImmediatelyFast, EntityCulling, ModernFix.
  - Forge 1.20.1: Embeddium, FerriteCore, ModernFix, EntityCulling, ImmediatelyFast.
  - NeoForge: recent Sodium.
  - Shaders: Iris is lighter than OptiFine.
- **Settings:** render distance 8-12, simulation distance lower; with shaders at 4K, lower the shader profile first.
- **Periodic freezes = GC:**
  - Java 21: `-XX:+UseZGC -XX:+ZGenerational`. Generational ZGC is the default on Java 23+.
  - Older Java: G1 with Aikar's flags.
  - Benchmarks: github.com/brucethemoose/Minecraft-Performance-Flags-Benchmarks.
- **GPU:** on PCs with an iGPU, javaw.exe must be on High performance (Settings > Display > Graphics). A new Java runtime path may default to the iGPU; check F3.
- Unofficial/cracked launchers often bundle adware offers; prefer official or reputable launchers.

## Epic Games Store titles
- The EOS overlay (`EOSOverlayRenderer`) can't be disabled per Epic. One report says it stutters badly with 8000 Hz mice; lower the polling rate.
- Renaming EOS files is a risky workaround; avoid it.

## Sources
- [Epic: Rocket League input buffering](https://www.epicgames.com/help/en-US/rocket-league-c5719357623323/gameplay-c7262179951387/rocket-league-input-buffering-settings-a5720166699547)
- [Epic: Rocket League performance and network graphs](https://www.epicgames.com/help/c-37599050/a11386071)
- [Tier1Settings: Rocket League lowest input lag](https://tier1settings.com/rocket-league-lowest-input-lag-settings/)
- [Steam: OneFrameThreadLag discussion](https://steamcommunity.com/app/252950/discussions/0/3192489717248185958)
- [Epic: game engines and shader stuttering](https://www.unrealengine.com/en-US/tech-blog/game-engines-and-shader-stuttering-unreal-engines-solution-to-the-problem)
- [PCWorld: Advanced Shader Delivery](https://www.pcworld.com/article/3266248/nvidia-and-microsoft-want-to-kill-pc-gamings-shader-stutter-nightmare.html)
- [Riot: micro-freezing in Valorant](https://support.riotgames.com/valorant/performance/micro-freezing-or-stuttering-in-valorant)
- [Roblox DevForum: D3D11/Vulkan](https://devforum.roblox.com/t/d3d11-vulkan-cause-fps-to-drop-to-30/3050723)
- [Tom's Guide: Elden Ring PC fixes](https://www.tomsguide.com/news/elden-ring-pc-issues)
- [EA forums: NFS high CPU fix](https://forums.ea.com/discussions/need-for-speed-franchise-discussion-en/working-fix-for-high-cpu-usage-what-caused-low-fps-stuttering-freezes-/9418774)
- [Online Tech Tips: Minecraft performance 2026](https://www.online-tech-tips.com/minecraft-performance-optimization-guide/)
- [Minecraft performance flags benchmarks](https://github.com/brucethemoose/Minecraft-Performance-Flags-Benchmarks)
