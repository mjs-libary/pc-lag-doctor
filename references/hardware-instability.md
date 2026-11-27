# Hardware instability: crashes, sudden shutdowns, freezes, TDRs

lag_scan's event-log section feeds this.

## Read the crash type first
- **Kernel-Power 41, bugcheck 0, no blue screen, the PC just turns off:**
  - Usually power delivery (PSU, loose cable, power strip), sometimes RAM.
  - Also logged when the user holds the power button after a freeze, so ask.
  - It isn't always the PSU: one forum case swapped it and the shutdowns continued.
- **Kernel-Power 41 with a non-zero bugcheck:** a blue screen. The code says what kind:
  - 0x133 DPC watchdog: drivers, often GPU or storage.
  - 0x124 / WHEA_UNCORRECTABLE: CPU, RAM or an overclock.
  - 0x116 VIDEO_TDR_FAILURE: the GPU didn't recover.
- **Display event 4101 "nvlddmkm stopped responding and has recovered"** (also LiveKernelEvent 141/117): the GPU missed Windows' 2-second timeout. Causes: driver, unstable GPU OC/undervolt, power, or a failing card.
- **WHEA-Logger warnings or errors:** unstable CPU/RAM tuning (PBO, Curve Optimizer, EXPO) or failing hardware.
- **Black screen then instant reboot under GPU load:** the PSU can't handle GPU power spikes, or the GPU power cable.
- **Artifacts or driver crashes:** more often the GPU itself.

## PSU and power
- Check PSU wattage and age vs the GPU's needs.
- With the power off, reseat the GPU power cable at both ends: 8-pin or 12VHPWR/12V-2x6, no sharp bend near the plug, no cheap adapters, try another PSU port.
  - In one case, reseating at the PSU end fixed random black screens while reseating at the card end didn't.
  - Melted or browned 12VHPWR plastic = stop using it.
- Test without the power strip. HWiNFO rail readings under load are rough but can show big drops.

## RAM / EXPO
1. Windows Memory Diagnostic (`mdsched`, reboots; ask first). Quick, but a pass doesn't prove stability.
2. MemTest86 from USB, 2-4 passes (download; ask first).
3. TestMem5 (anta777 config) or OCCT inside Windows for EXPO tuning.
- Errors with EXPO: raise DRAM voltage slightly (1.35 → 1.40 V), drop one speed step, or turn EXPO off. The same stick or slot failing every time = a bad stick.
- Go back to the last good setting before changing anything else.

## CPU (Ryzen PBO / Curve Optimizer undervolt)
- Can pass all-core stress tests and still crash, freeze or log WHEA in games (low and transient loads).
- Test per core with CoreCycler. OCCT's Linpack has shown false errors.
- Fix: back each core's offset off toward 0, or turn PBO/Curve Optimizer off.
- An unstable undervolt can freeze the PC before anything gets logged.

## GPU OC / undervolt
- Unstable curves show up as 4101 TDRs, stutter or freezes.
- Test: reset to stock (Afterburner / NVIDIA app). If stable, re-add the tune in ~50 MHz steps with long gaming runs, watching for 4101.

## General order
1. Everything stock: EXPO off, PBO off, GPU stock.
2. If stable, re-enable one item at a time.
3. Still crashing at stock: power and cables, then RAM test, then test parts in another PC.
4. Driver-type crashes: clean GPU driver install (fix-catalog.md, DDU).

BIOS changes: guide the user; they make them.

## Sources
- [Microsoft Q&A: Kernel-Power 41](https://learn.microsoft.com/en-us/answers/questions/5847895/how-to-fix-kernel-power-event-41)
- [Tom's Hardware: Kernel-Power 41 bugcheck 0](https://forums.tomshardware.com/threads/kernel-power-41-is-plaguing-me-bugcheck-0.3611982)
- [Seasonic: GPU and PSU failure symptoms](https://seasonic.com/insights/gpu-and-psu-failure-symptoms/)
- [Dell: Timeout Detection and Recovery](https://www.dell.com/support/kbdoc/en-us/000156216/troubleshooting-the-timeout-detection-and-recovery-feature-within-windows)
- [Tom's Hardware: how to test RAM](https://www.tomshardware.com/how-to/how-to-test-ram)
- [Overclock.net: CoreCycler](https://www.overclock.net/threads/corecycler-tool-for-testing-single-core-stability-e-g-curve-optimizer-settings.1777398/)
- [PCGH: OCCT false errors on Ryzen](https://www.pcgameshardware.de/Ryzen-7-9800X3D-CPU-280948/News/Tuning-Optimierung-Fehler-1554499/)
