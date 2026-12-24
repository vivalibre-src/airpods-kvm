# AirPods KVM on Windows

The helper requests an already paired headset when a shared USB accessory arrives. It selects stereo playback for ordinary applications and multimedia. It leaves the recording and communications defaults alone. No network is needed after installation.

**Trial status.** An earlier version worked on a Windows 10 PC. This revision changes setup, device detection and timeouts. Run the checks below on Windows before relying on it. The English device labels, Bluetooth driver and KVM behavior matter.

## Prepare the PC

Use 64-bit Windows PowerShell 5.1 on x64 Windows 10 build 19041 or later, or x64 Windows 11. The ARM64 branch requires x64 emulation on Windows 11 and is untested. Use an English Windows audio device list. Work as your normal user from a local copy of the Windows directory. Review the scripts and follow your organization's script policy. No administrator access, execution policy changes or login item is required.

Choose a USB accessory on the switched general-purpose port. Use an accessory whose vendor and product pair is unique on the PC. Avoid storage devices because switching can interrupt writes. Emulated keyboard or mouse ports may stay connected constantly. Record your current playback, microphone and communications settings.

1. Run `./Tools.ps1`. This downloads [Bluetooth Audio Switch 1.0.3](https://github.com/chrispoulter/bluetooth-audio-switch/releases/tag/v1.0.3) and [SoundVolumeView x64](https://www.nirsoft.net/utils/sound_volume_view.html) into `%LOCALAPPDATA%\AirPodsKVM`. The installer checks SHA-256 hashes of the archives and executables. A changed publisher package stops installation. Check the release before updating any pins.
2. Manually connect the intended AirPods, play audio through their stereo output, then run `./AirPods.ps1 -Mode Setup`. Enter the exact Bluetooth name from the list and confirm the displayed playback device. It must contain the same name, including the word AirPods. If there are similarly named headsets, give each a distinct name before proceeding. Setup replaces local settings and clears the USB selection.
3. Run `./AirPods.ps1 -Mode Learn`. Disconnect only the shared accessory when asked. Reconnect it and confirm its vendor and product codes. Repeat Learn after changing accessories.
4. Run `./AirPods.ps1 -Mode Observe`. Switch away and back. Check for Absent then Present. An Ambiguous result means multiple connected devices match. Choose another accessory. Press Ctrl+C to exit.

## Try one handoff

Select the AirPods on another computer, confirm sound there, then return to the PC without disconnecting them. Run `./AirPods.ps1 -Mode Test`. Test requests audio immediately regardless of the accessory. Check sound in your ears, then verify that microphone and communications settings stayed unchanged.

Run `./AirPods.ps1 -Mode Watch` in a visible window. Leave the accessory attached and switch away and back again. Watch takes the initial state as its baseline and only requests audio on a new arrival or Ctrl+Alt+Shift+F11. The shortcut is global while Watch runs. Keep only one session open. On wake, wait three seconds and retry if needed.

With a switched hub, turn the accessory port off before changing screens to keep an existing call. Turn it on to resume. Allow any handoff already in progress to finish first. The PC cannot withdraw a Bluetooth request already accepted by Windows. A USB reset can look like a new arrival. Do not trial this during a sensitive call.

## Recovery and removal

If a switch fails, check Observe, then Test, then the app's playback selection. Check the device name again after disconnecting. If the driver changes names or exposes multiple matching outputs, stop automation. Pairing changes can require Setup and Learn again.

Ctrl+C stops Watch. Launch Watch manually after sign-in. This version installs no startup shortcut. If you used an older trial, inspect `shell:startup` and remove only its AirPods KVM shortcut after checking the target. Restore the recorded playback device. Delete the dedicated local folder when finished, including local.json, tools and any tool settings. Bluetooth Audio Switch can also write diagnostic logs in `%LOCALAPPDATA%\Bluetooth Audio Switch\Logs`. Keep settings, identifiers and logs private.

Run `./tests/windows.ps1` from the repository root to check synthetic device lists and handoff decisions without hardware.
