# Network lag (ping spikes, packet loss, rubber-banding)

## 1. Network or PC?
- **Network:** rubber-banding, teleporting, late hit registration, high ping in the game's network graph.
- **PC:** FPS stutter with normal ping.
- Speed tests don't measure packet loss or spikes.

## 2. Find where it breaks
- lag_scan pings the router and 1.1.1.1. For a longer test during the lag: `ping -n 100 <router>` vs `ping -n 100 1.1.1.1`.
  - Spikes or loss to the router = home Wi-Fi/LAN.
  - Router clean but the internet bad = ISP/upstream, or a bandwidth hog in the house.
- `pathping <game server or 1.1.1.1>` (built in, ~25 s per hop) or WinMTR (download, so ask first):
  - Loss that starts at hop 1-2 = home network.
  - Loss from a mid-route hop that continues to the end = ISP. Hand them pathping results from several times of day.
  - Loss only at one middle hop that doesn't carry on = harmless (routers deprioritize pings).
  - Loss only at the last hop = the game server.
- More than 1-2% sustained loss is a problem.

## 3. Bufferbloat (ping shoots up when someone downloads or uploads)
- Test: the Waveform bufferbloat test, on Ethernet with the house quiet. Grade by added latency: A+ <5 ms, A <30, B <60, C <200.
- Fix: router SQM/QoS with CAKE or FQ-CoDel, shaped to ~90% of measured speed. Skip vendor "gaming QoS boosters".
- With an ISP router in front (double NAT), SQM must run on the bottleneck router.

## 4. Wi-Fi
- Latency, best to worst: Ethernet, then MoCA (~1-3 ms), then powerline (~3-8 ms), then 5 GHz Wi-Fi, then 2.4 GHz (worst in PC Gamer's test).
- Use the 5 GHz band.
- **USB Wi-Fi dongles:** only Realtek/MediaTek make USB chipsets, and they're spike-prone.
  - The Windows Update Realtek driver 1030.52.731.2025 caused drops; 1030.52.1110.2025+ fixed it (lag_scan flags the bad one).
  - Try a USB 2.0 port or a short extension cable to get the dongle into the open.
  - Turn off adapter power saving.
  - Best fix: Ethernet, a USB-to-Ethernet adapter, or a PCIe Wi-Fi card.
- **Every-60-second spikes:** WLAN AutoConfig background scans. See real-cases.md.
- `netsh wlan show interfaces` needs Location permission on Windows 11 24H2+ and may print nothing.

## 5. Bluetooth interference
- Bluetooth hops across the whole 2.4 GHz band. BT headsets or controllers plus 2.4 GHz Wi-Fi = audio stutter and ping spikes.
- Fixes: Wi-Fi on 5 GHz, move the BT/USB dongle into line of sight with an extension cable, or go wired.

## 6. Other
- Pause downloads: Steam, Windows Update, OneDrive, torrents, launchers.
- Delivery Optimization peer upload off.
- Pick the right game server region.
- **DNS doesn't change in-game ping.** It only affects login and matchmaking lookups; most "best gaming DNS" articles are vendor marketing.
- Skip TCP/Nagle registry tweaks.

## Sources
- [OpenWrt: SQM](https://openwrt.org/docs/guide-user/network/traffic-shaping/sqm)
- [Intel: how to fix packet loss](https://intel.com/content/www/us/en/gaming/resources/how-to-fix-packet-loss.html)
- [PC Gamer: how Wi-Fi hurts your game](https://www.pcgamer.com/heres-how-playing-on-wi-fi-hurts-your-game)
- [Tom's Hardware: powerline vs MoCA vs Wi-Fi](https://www.tomshardware.com/reviews/powerline-wireless-networking,2470-10.html)
- [TP-Link community: Realtek USB driver drops](https://community.tp-link.com/en/home/forum/topic/852564)
- [SafeDNS: the gaming DNS myth](https://blog.safedns.com/debunking-the-dns-servers-for-gaming-myth-separating-fact-from-fiction/)
- [Microsoft Tech Community: Bluetooth stutter on 2.4 GHz Wi-Fi](https://techcommunity.microsoft.com/discussions/windows11/win11-bluetooth-audio-stutters-when-wi-fi-is-active-on-2-4-ghz-band/4547692)
- [SmallNetBuilder: Wi-Fi ping spikes](https://www.smallnetbuilder.com/wireless/wireless-features/wi-fi-ping-spikes-causes-and-fixes/)
