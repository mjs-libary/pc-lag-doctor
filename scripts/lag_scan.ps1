param([string]$Out = "$env:TEMP\lag_scan.txt", [int]$SampleSeconds = 3, [switch]$NoPing)
# Read-only lag/stutter diagnostic for Windows 10/11 (PowerShell 5.1). Changes nothing.
# Runs without admin; a few lines (CPU temp, some Defender history) need an elevated run to show anything.
$ErrorActionPreference = 'SilentlyContinue'
$sb = New-Object System.Text.StringBuilder
function W($s) { [void]$sb.AppendLine($s) }
function Section($t) { W ''; W "=== $t ===" }
function RegVal($key, $name) { (Get-ItemProperty -Path $key -Name $name -ErrorAction SilentlyContinue).$name }

# --- System -------------------------------------------------------------------------------
Section 'System'
$os  = Get-CimInstance Win32_OperatingSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$cs  = Get-CimInstance Win32_ComputerSystem
$logical = [int]$cs.NumberOfLogicalProcessors
W "OS: $($os.Caption) build $($os.BuildNumber)   Uptime: $([math]::Round(((Get-Date) - $os.LastBootUpTime).TotalHours, 1)) h"
W "CPU: $($cpu.Name.Trim())  ($($cpu.NumberOfCores)C/$logical T)  current clock $($cpu.CurrentClockSpeed) / max $($cpu.MaxClockSpeed) MHz"
W "Machine: $($cs.Manufacturer) $($cs.Model)   Type: $(if ($cs.PCSystemType -eq 2) {'LAPTOP'} else {'desktop'})"
foreach ($g in Get-CimInstance Win32_VideoController) {
  $dd = if ($g.DriverDate) { $g.DriverDate.ToString('yyyy-MM-dd') } else { '?' }
  $disp = if ($g.CurrentHorizontalResolution) { "  $($g.CurrentHorizontalResolution)x$($g.CurrentVerticalResolution) @ $($g.CurrentRefreshRate) Hz" } else { '  (no display attached)' }
  W "GPU: $($g.Name)  driver $($g.DriverVersion) ($dd)$disp"
}
$mods = @(Get-CimInstance Win32_PhysicalMemory)
W "RAM: $([math]::Round(($mods | Measure-Object Capacity -Sum).Sum / 1GB)) GB in $($mods.Count) stick(s)  (1 stick = single channel)"
foreach ($m in $mods) { W "  $($m.BankLabel) $($m.DeviceLocator) = $([math]::Round($m.Capacity / 1GB)) GB  rated $($m.Speed) MT/s  running $($m.ConfiguredClockSpeed) MT/s" }
$bat = Get-CimInstance Win32_Battery
if ($bat) { W "Battery: $($bat.EstimatedChargeRemaining)%  $(if ($bat.BatteryStatus -eq 1) {'ON BATTERY (laptops throttle)'} else {'on AC power'})" }

# --- Processes ----------------------------------------------------------------------------
Section "Top processes by CPU (sampled over $SampleSeconds s, % of whole CPU)"
$before = @{}
foreach ($p in Get-Process) { if ($p.TotalProcessorTime) { $before[$p.Id] = $p.TotalProcessorTime.TotalMilliseconds } }
Start-Sleep -Seconds $SampleSeconds
$rows = foreach ($p in Get-Process) {
  $cpuPct = 0
  if ($before.ContainsKey($p.Id) -and $p.TotalProcessorTime) { $cpuPct = ($p.TotalProcessorTime.TotalMilliseconds - $before[$p.Id]) / ($SampleSeconds * 10 * $logical) }
  [pscustomobject]@{ Name = $p.ProcessName; Id = $p.Id; CPU = [math]::Round($cpuPct, 1); RAM = [math]::Round($p.WorkingSet64 / 1MB); Path = $p.Path }
}
$busy = @($rows | Where-Object CPU -gt 0 | Sort-Object CPU -Descending | Select-Object -First 15)
foreach ($r in $busy) { W ('{0,6}%  {1,7} MB  {2} ({3})' -f $r.CPU, $r.RAM, $r.Name, $r.Id) }
if (-not $busy.Count) { W '(CPU idle)' }

Section 'Top apps by RAM (all processes with the same name added up)'
$rows | Group-Object Name | ForEach-Object {
  [pscustomobject]@{ Name = $_.Name; Count = $_.Count; RAM = ($_.Group | Measure-Object RAM -Sum).Sum; CPU = ($_.Group | Measure-Object CPU -Sum).Sum }
} | Sort-Object RAM -Descending | Select-Object -First 15 | ForEach-Object { W ('{0,7} MB  {1,5}% CPU  {2} x{3}' -f $_.RAM, [math]::Round($_.CPU, 1), $_.Name, $_.Count) }

# --- Memory -------------------------------------------------------------------------------
Section 'Memory'
$mem = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory
W "Physical: $([math]::Round($os.FreePhysicalMemory / 1MB, 1)) GB free of $([math]::Round($os.TotalVisibleMemorySize / 1MB, 1)) GB"
W "Committed: $([math]::Round($mem.CommittedBytes / 1GB, 1)) GB of $([math]::Round($mem.CommitLimit / 1GB, 1)) GB limit   Hard faults (pages/s): $($mem.PagesPersec)"
foreach ($pf in Get-CimInstance Win32_PageFileUsage) { W "Page file: $($pf.Name)  $($pf.AllocatedBaseSize) MB allocated, $($pf.CurrentUsage) MB in use, peak $($pf.PeakUsage) MB" }

# --- GPU ----------------------------------------------------------------------------------
Section 'GPU'
$smi = (Get-Command nvidia-smi -ErrorAction SilentlyContinue).Source
if ($smi) {
  & $smi --query-gpu=name,driver_version,utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw,power.limit,clocks.gr,clocks.max.gr,pstate,clocks_event_reasons.active --format=csv 2>$null | ForEach-Object { W $_ }
  # gen.max is the best link the slot+card agreed on (current gen drops at idle, that's normal)
  $pcie = @((& $smi --query-gpu=pcie.link.gen.max,pcie.link.gen.gpumax,pcie.link.width.current,pcie.link.width.max --format=csv,noheader 2>$null) -split ',\s*')
  if ($pcie.Count -ge 4) {
    $slow = ([int]$pcie[2] -lt [int]$pcie[3]) -or ([int]$pcie[0] -lt 3)
    W "PCIe link: Gen $($pcie[0]) (card supports Gen $($pcie[1])), x$($pcie[2]) of x$($pcie[3])$(if ($slow) {'  <-- below full speed: reseat card, check slot/riser, set slot Gen in BIOS'})"
  }
}
# Per-process GPU load and dedicated VRAM from Windows counters (works for NVIDIA, AMD and Intel)
$eng = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine
$vram = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUProcessMemory
$byPid = @{}
foreach ($e in $eng) { if ($e.Name -match '^pid_(\d+)_') { $id = [int]$matches[1]; if (-not $byPid[$id]) { $byPid[$id] = @{ Load = 0; Vram = 0 } }; $byPid[$id].Load += [double]$e.UtilizationPercentage } }
foreach ($v in $vram) { if ($v.Name -match '^pid_(\d+)_') { $id = [int]$matches[1]; if (-not $byPid[$id]) { $byPid[$id] = @{ Load = 0; Vram = 0 } }; $byPid[$id].Vram += [double]$v.DedicatedUsage } }
W 'Apps using the GPU (engine load %, dedicated VRAM):'
$byPid.GetEnumerator() | Where-Object { $_.Value.Vram -gt 50MB -or $_.Value.Load -ge 1 } | Sort-Object { $_.Value.Vram } -Descending | Select-Object -First 15 | ForEach-Object {
  $n = ($rows | Where-Object Id -eq $_.Key | Select-Object -First 1).Name
  W ('  {0,5}%  {1,6} MB  {2} ({3})' -f [math]::Round($_.Value.Load), [math]::Round($_.Value.Vram / 1MB), $n, $_.Key)
}

# --- Storage ------------------------------------------------------------------------------
Section 'Storage'
foreach ($d in Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3') {
  $pct = [math]::Round($d.FreeSpace / $d.Size * 100)
  W "$($d.DeviceID) $([math]::Round($d.FreeSpace / 1GB)) GB free of $([math]::Round($d.Size / 1GB)) GB ($pct% free)$(if ($pct -lt 10) {'  <-- LOW'} elseif ($pct -lt 20) {'  <-- getting full (keep 15-20% free)'})"
}
foreach ($pd in Get-PhysicalDisk) { W "Disk: $($pd.FriendlyName)  $($pd.MediaType)  $($pd.BusType)  health: $($pd.HealthStatus)" }
$dk = Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk | Where-Object Name -ne '_Total'
foreach ($x in $dk) { W "Disk $($x.Name) busy: $(100 - [int]$x.PercentIdleTime)%   queue: $($x.CurrentDiskQueueLength)" }

# --- Known lag-related software -----------------------------------------------------------
Section 'Known stutter/lag-related software running now'
$known = [ordered]@{
  'Clip recorders / overlays'       = 'Medal','MedalEncoder','Outplayed','Overwolf','OverwolfBrowser','obs64','obs32','Streamlabs OBS','XSplit.Core','GameBar','GameBarFTServer','EOSOverlayRenderer-Win64-Shipping','Insights','Plays'
  'Chat / launcher overlays'        = 'Discord','GameOverlayUI','NVIDIA Overlay'
  'AI audio/video effects'          = 'NVIDIA Broadcast','NVIDIA Broadcast UI','krisp','VoiceMod','VoicemodDesktop'
  'Audio enhancers (Nahimic/Sonic Studio)' = 'NahimicSvc64','NahimicSvc32','Nahimic3','SS3Svc64','SS3Svc32','SonicStudio3','SonicRadar3'
  'Third-party antivirus (scans, "game booster")' = 'AvastSvc','AvastUI','AVGSvc','AVGUI','NortonSvc','Norton','mcshield','mfemms','McAfee','bdservicehost','bdagent','avp','avpui','ekrn','egui'
  'RGB / peripheral suites'         = 'iCUE','Corsair.Service','LightingService','ArmouryCrate','ArmouryCrate.Service','ArmourySocketServer','RazerAppEngine','Razer Synapse 3','RazerCentralService','SignalRgb','SignalRgbLauncher','OpenRGB','NZXT CAM','MSI.CentralServer','MSI_Center','GigabyteControlCenter','lghub','lghub_agent','lghub_system_tray','SteelSeriesGG','SteelSeriesEngine','AlienFXSubAgent','AWCC'
  'Sensor monitors (DPC risk if several)' = 'HWiNFO64','HWiNFO32','aida64','MSIAfterburner','RTSS','FanControl','LibreHardwareMonitor','OpenHardwareMonitor','HWMonitor','CoreTemp','ZenMaster'
  'Animated wallpapers'             = 'wallpaper32','wallpaper64','webwallpaper32','Lively','Livelywpf','mpv'
  'Desktop customization'           = 'Rainmeter','TranslucentTB','CustomCursor','StartAllBackX64','ExplorerPatcher','Stardock','Fences','WindowBlinds'
  'Laptop maker utilities'          = 'OmenCommandCenterBackground','HP.OMEN.OMENCommandCenter','SupportAssistAgent','Dell.TechHub','LenovoVantageService','ImController.Service','AsusOptimization'
  'Emulators / background services' ='BlueStacksServices','HD-Player','BstkSVC','MEmu','Nox','LdVBoxHeadless'
  'Cloud sync'                      = 'OneDrive','GoogleDriveFS','Dropbox','iCloudDrive','MEGAsync'
  'Torrents / downloaders'          = 'qbittorrent','uTorrent','BitTorrent','Deluge','IDMan','FDM'
  'Browsers (hardware accel + tabs)' = 'chrome','msedge','firefox','opera','brave','vivaldi'
  '"Optimizers" / PUPs (often junk)' = 'WaveBrowser','OneLaunch','Shift','WebCompanion','ByteFence','DriverBooster','ASC','RazerCortex','PCAppStore','MyPCBackup','ReimageRepair','SystweakPCCleaner','CCleaner','CCleaner64'
}
$any = $false
foreach ($cat in $known.Keys) {
  $hits = $rows | Where-Object { $known[$cat] -contains $_.Name } | Group-Object Name
  if ($hits) {
    $any = $true
    $txt = ($hits | ForEach-Object { '{0} x{1} ({2} MB, {3}% CPU)' -f $_.Name, $_.Count, ($_.Group | Measure-Object RAM -Sum).Sum, [math]::Round(($_.Group | Measure-Object CPU -Sum).Sum, 1) }) -join ', '
    W "$cat`: $txt"
  }
}
if (-not $any) { W '(none from the list)' }

# --- Suspicious processes (malware hints) -------------------------------------------------
Section 'Malware hints'
$sysNames = 'svchost','explorer','csrss','lsass','services','winlogon','smss','dwm','conhost','rundll32','taskhostw','RuntimeBroker','spoolsv','wininit','dllhost','sihost','ctfmon','fontdrvhost','WmiPrvSE'
$imp = $rows | Where-Object { $sysNames -contains $_.Name -and $_.Path -and $_.Path -notlike "$env:SystemRoot\*" }
foreach ($i in $imp) { W "IMPOSTOR? $($i.Name) is running from $($i.Path) (real one lives in $env:SystemRoot)" }
W 'Processes running from user-writable folders (AppData/Temp/ProgramData/Public), with signature:'
$sus = $rows | Where-Object { $_.Path -match '\\AppData\\|\\Temp\\|\\ProgramData\\|\\Users\\Public\\' } | Sort-Object Path -Unique
foreach ($p in $sus) {
  $sig = Get-AuthenticodeSignature -LiteralPath $p.Path
  $who = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject -replace '^CN="?([^,"]+).*', '$1' } else { '-' }
  $flag = if ($sig.Status -ne 'Valid') { '  <-- check' } else { '' }
  W ('  {0,-12} {1,-32} {2,5}% CPU  {3}{4}' -f $sig.Status, $who, $p.CPU, $p.Path, $flag)
}

# --- Startup ------------------------------------------------------------------------------
Section 'Startup entries ([on]/[OFF] from Task Manager''s Startup apps)'
$appr = @{}
foreach ($k in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run',
               'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run',
               'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32',
               'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder',
               'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder') {
  $p = Get-ItemProperty $k
  if ($p) { foreach ($n in $p.PSObject.Properties) { if ($n.Value -is [byte[]]) { $appr[$n.Name] = if (($n.Value[0] -band 1) -eq 0) { 'on' } else { 'OFF' } } } }
}
$psProps = 'PSPath','PSParentPath','PSChildName','PSDrive','PSProvider'
foreach ($k in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
               'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce',
               'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce') {
  $p = Get-ItemProperty $k
  if ($p) {
    $hive = $k.Substring(0, 4)
    foreach ($n in $p.PSObject.Properties | Where-Object { $psProps -notcontains $_.Name }) {
      $st = if ($appr.ContainsKey($n.Name)) { $appr[$n.Name] } else { 'on' }
      W "[$st] $hive $(Split-Path $k -Leaf): $($n.Name) = $($n.Value)"
    }
  }
}
foreach ($f in "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup") {
  Get-ChildItem -LiteralPath $f -Force | Where-Object Name -ne 'desktop.ini' | ForEach-Object {
    $st = if ($appr.ContainsKey($_.Name)) { $appr[$_.Name] } else { 'on' }
    W "[$st] Startup folder: $($_.FullName)"
  }
}
$sa = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData'
foreach ($pkg in Get-ChildItem $sa) {
  foreach ($t in Get-ChildItem $pkg.PSPath) {
    $s = (Get-ItemProperty $t.PSPath).State
    if ($null -ne $s) { W "[$(if ($s -in 2, 4, 5) {'on'} else {'OFF'})] Store app: $($pkg.PSChildName -replace '_[a-z0-9]{13}$', '') / $($t.PSChildName)" }
  }
}

Section 'Non-Microsoft scheduled tasks (enabled; visible without admin)'
Get-ScheduledTask | Where-Object { $_.State -ne 'Disabled' -and $_.TaskPath -notlike '\Microsoft\*' } | ForEach-Object {
  $act = ($_.Actions | ForEach-Object { ("$($_.Execute) $($_.Arguments)").Trim() }) -join ' | '
  W "$($_.TaskPath)$($_.TaskName)  ->  $act"
}

# --- Windows settings ---------------------------------------------------------------------
Section 'Windows gaming settings'
$gm = RegVal 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled'
W "Game Mode: $(if ($gm -eq 0) {'OFF  <-- turn on'} else {'on'})"
$hags = RegVal 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode'
W "Hardware-accelerated GPU scheduling: $(switch ($hags) { 2 {'on'} 1 {'OFF  <-- needed for DLSS Frame Generation'} default {'not set (driver default)'} })"
$dvr = RegVal 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled'
$cap = RegVal 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled'
W "Game Bar capture: GameDVR_Enabled=$dvr  AppCaptureEnabled=$cap  (1 = records in background)"
$dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard
if ($dg) { W "VBS: $(switch ($dg.VirtualizationBasedSecurityStatus) { 0 {'off'} 1 {'enabled, not running'} 2 {'running'} })   Memory Integrity: $(if (@($dg.SecurityServicesRunning) -contains 2) {'running (~5% FPS cost, security trade-off)'} else {'off'})" }
W "Power plan: $((powercfg /getactivescheme) -replace '^.*?:\s*', '')"
$ovl = RegVal 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes' 'ActiveOverlayAcPowerScheme'
W "Power mode (plugged in): $(switch ($ovl) { 'ded574b5-45a0-4f42-8737-46345c09c238' {'Best performance'} '961cc777-2547-4f9d-8174-7d86181b8a7a' {'Best power efficiency  <-- slows games'} default {'Balanced'} })"
$prefs = Get-ItemProperty 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
if ($prefs) { foreach ($n in $prefs.PSObject.Properties | Where-Object { $psProps -notcontains $_.Name -and "$($_.Value)" -match 'GpuPreference=1;' }) { W "App forced onto the power-saving (integrated) GPU: $($n.Name)  <-- set to High performance in Settings > Display > Graphics" } }
$do = Get-DOConfig
if ($do) { W "Delivery Optimization download mode: $($do.DownloadMode)  (Internet/LAN = uploads updates to other PCs)" }
$mons = @(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBasicDisplayParams | Where-Object Active).Count
W "Active monitors: $mons$(if ($mons -gt 1) {'  (mixed refresh rates or video on the 2nd screen can stutter the game)'})"
$mpo = RegVal 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm' 'OverlayTestMode'
W "Multiplane overlay (MPO): $(if ($mpo -eq 5) {'disabled by registry tweak'} else {'default (on)'})"
if ((RegVal 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Wallpapers' 'BackgroundType') -eq 2) { W 'Wallpaper: SLIDESHOW  <-- each picture change can hitch games (real forum case)' }
$usbAc = powercfg /q SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 | Select-String '0x[0-9a-f]{8}' | Select-Object -First 1
if ($usbAc) { W "USB selective suspend (plugged in): $(if ("$usbAc" -match '0x00000001') {'on (default; turn off only if USB devices stutter or drop out)'} else {'off'})" }
$vf = @(Get-CimInstance Win32_OptionalFeature | Where-Object { $_.InstallState -eq 1 -and $_.Name -in 'Microsoft-Hyper-V-All', 'VirtualMachinePlatform', 'HypervisorPlatform', 'Microsoft-Windows-Subsystem-Linux', 'Containers-DisposableClientVM' })
W "Virtualization features on: $(if ($vf.Count) { ($vf.Name -join ', ') + '  (these keep the hypervisor/VBS running; BlueStacks Hyper-V build or WSL2 need them)' } else { 'none' })"
$inp = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\inpoutx64'
if ($inp) { W "inpoutx64 driver installed (Start=$($inp.Start))  <-- RGB-tool driver; since the Aug 2026 update some games crash/freeze with it. MS workaround: Start=4 (breaks RGB control)" }
$hf = Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 3
W "Latest Windows updates: $(($hf | ForEach-Object { "$($_.HotFixID) ($(if ($_.InstalledOn) { $_.InstalledOn.ToString('yyyy-MM-dd') }))" }) -join ', ')  (stutter that began right after one = suspect it)"

# --- Security -----------------------------------------------------------------------------
Section 'Security'
$av = Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntivirusProduct
W "Registered antivirus: $(($av | ForEach-Object displayName) -join ', ')"
$mp = Get-MpComputerStatus
if ($mp) {
  W "Defender real-time: $($mp.RealTimeProtectionEnabled)   signatures from $($mp.AntivirusSignatureLastUpdated)"
  W "Last quick scan: $($mp.QuickScanEndTime)   last full scan: $(if ($mp.FullScanEndTime) { $mp.FullScanEndTime } else { 'never' })"
}
$th = @(Get-MpThreatDetection | Sort-Object InitialDetectionTime -Descending | Select-Object -First 10)
if ($th.Count) { foreach ($t in $th) { W "Detection $($t.InitialDetectionTime): $((Get-MpThreat -ThreatID $t.ThreatID).ThreatName)  action=$($t.ActionSuccess)  $($t.Resources -join '; ')" } }
else { W 'Defender detections: none listed (history may need admin)' }

# --- Event log ----------------------------------------------------------------------------
Section 'System event log, last 7 days'
$since = (Get-Date).AddDays(-7)
$checks = [ordered]@{
  'GPU driver timeouts/resets (Display 4101)'   = @{ LogName = 'System'; ProviderName = 'Display'; Id = 4101; StartTime = $since }
  'NVIDIA driver errors (nvlddmkm)'             = @{ LogName = 'System'; ProviderName = 'nvlddmkm'; Level = 2; StartTime = $since }
  'Hardware errors (WHEA)'                      = @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WHEA-Logger'; StartTime = $since }
  'Unexpected shutdown (Kernel-Power 41)'       = @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $since }
  'Disk/controller errors (7, 51, 129, 153)'    = @{ LogName = 'System'; Id = 7, 51, 129, 153; StartTime = $since }
}
# Hyper-V and Kernel-Boot reuse ids 129/153 for harmless boot messages, so only count storage drivers
$diskProviders = 'disk', 'stornvme', 'storahci', 'iaStorAC', 'iaStorAVC', 'iaStorVD', 'amdsata', 'nvme', 'Ntfs'
foreach ($c in $checks.Keys) {
  $e = @(Get-WinEvent -FilterHashtable $checks[$c] -MaxEvents 200)
  if ($c -like 'Disk*') { $e = @($e | Where-Object { $diskProviders -contains $_.ProviderName }) }
  W ('{0,-48} {1,3}{2}' -f $c, $e.Count, $(if ($e.Count) { "   newest $($e[0].TimeCreated)" } else { '' }))
  if ($c -like 'Unexpected*' -and $e.Count) {
    foreach ($x in $e | Select-Object -First 5) { W "    $($x.TimeCreated)  bugcheck $($x.Properties[0].Value)  (0 = power cut, held power button or hard freeze; non-zero = blue screen)" }
  }
}

# --- Network ------------------------------------------------------------------------------
Section 'Network'
foreach ($a in Get-NetAdapter | Where-Object Status -eq 'Up') {
  W "$($a.Name): $($a.InterfaceDescription)  $($a.LinkSpeed)  driver $($a.DriverVersion) ($($a.DriverDate))$(if ($a.InterfaceDescription -match 'Wi-?Fi|Wireless|802\.11') {'  (Wi-Fi: more ping spikes than Ethernet)'})"
  if ($a.DriverVersion -eq '1030.52.731.2025') { W '  <-- this Windows Update Realtek driver is reported to cause drops on USB Wi-Fi adapters; 1030.52.1110.2025+ fixed it' }
}
$bt = @(Get-PnpDevice -Class Bluetooth -Status OK | Where-Object { $_.FriendlyName -notmatch 'Enumerator|Microsoft|Generic Attribute|Generic Access|RFCOMM|Device Identification|LE Generic|Adapter|Radio' })
if ($bt.Count) { W "Bluetooth devices connected: $(($bt.FriendlyName | Sort-Object -Unique) -join ', ')  (BT shares 2.4 GHz with Wi-Fi; BT controllers caused FPS drops in some games, wired fixed it)" }
if (-not $NoPing) {
  $gw = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' | Sort-Object RouteMetric | Select-Object -First 1).NextHop
  foreach ($h in @($gw, '1.1.1.1') | Where-Object { $_ }) {
    $r = @(Test-Connection -ComputerName $h -Count 10 -ErrorAction SilentlyContinue)
    if ($r.Count) {
      $ms = $r | Measure-Object ResponseTime -Average -Maximum
      W ('Ping {0,-15} avg {1} ms  max {2} ms  loss {3}%' -f $h, [math]::Round($ms.Average), $ms.Maximum, [math]::Round((10 - $r.Count) / 10 * 100))
    } else { W "Ping $h : no reply" }
  }
  W '(spikes/loss to the router = home Wi-Fi/LAN problem; only to 1.1.1.1 = ISP or bandwidth hog)'
}

$sb.ToString() | Set-Content -Path $Out -Encoding UTF8
$sb.ToString()
