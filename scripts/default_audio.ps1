# Read-only: print Windows' default playback and recording devices (game/console role and voice-chat role).
# Run this before closing apps that create virtual audio devices (NVIDIA Broadcast, Voicemod, voice changers):
# if the default device belongs to the app you close, game sound or the mic stops working.
$ErrorActionPreference = 'SilentlyContinue'
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class DefAudio {
  [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumeratorCo {}
  [Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDeviceEnumerator { int EnumAudioEndpoints(); [PreserveSig] int GetDefaultAudioEndpoint(int flow, int role, out IMMDevice dev); }
  [Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDevice { int Activate(); int OpenPropertyStore(); [PreserveSig] int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id); }
  public static string Get(int flow, int role) {
    var e = (IMMDeviceEnumerator)new MMDeviceEnumeratorCo(); IMMDevice d;
    if (e.GetDefaultAudioEndpoint(flow, role, out d) != 0) return null; string id; d.GetId(out id); return id;
  }
}
'@
# Device id looks like {0.0.0.00000000}.{guid}; the friendly name lives in the MMDevices registry key
function NameOf($id, $kind) {
  if (-not $id) { return '(none)' }
  $g = ($id -split '\}\.')[-1]
  $p = Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\$kind\$g\Properties"
  "$($p.'{a45c254e-df1c-4efd-8020-67d146a850e0},2') ($($p.'{b3f8fa53-0004-438e-9003-51a46e139bfc},6'))"
}
"Default speakers (games):      " + (NameOf ([DefAudio]::Get(0, 0)) 'Render')
"Default speakers (voice chat): " + (NameOf ([DefAudio]::Get(0, 2)) 'Render')
"Default microphone:            " + (NameOf ([DefAudio]::Get(1, 0)) 'Capture')
"Default mic (voice chat):      " + (NameOf ([DefAudio]::Get(1, 2)) 'Capture')
