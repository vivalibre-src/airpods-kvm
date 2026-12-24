# Switch AirPods Pro 3 on a Mac

This standalone setup runs one Hammerspoon configuration on each Mac. It requests your paired AirPods when a learned USB accessory appears. Test with a spare wired accessory before buying any hardware.

## Before you start

- Pair the AirPods in System Settings → Bluetooth. Confirm you can hear sound and use their microphone. Note your current sound input and output so you can restore them.
- Use a KVM port that switches USB data with the display. A dedicated keyboard or mouse socket may keep devices visible to every host. Avoid storage drives because switching can interrupt a write.
- Use a stable, writable local checkout and keep its executable permissions. Install [Homebrew](https://brew.sh/) and Apple Command Line Tools. The connector targets macOS 13 or newer. Build compatibility alone does not establish headset support on older systems.
- If you already run Hammerspoon, the standalone launcher will stop. It uses its own configuration while running. Quitting your existing instance also stops its other shortcuts. Only try this when that interruption is acceptable. Do not install a second login launcher alongside your existing one.

## Install and test

Run the following commands in Terminal from this Mac folder. Review the source first. The installer uses Homebrew to install missing copies of [blueutil](https://github.com/toy/blueutil) and [Hammerspoon](https://www.hammerspoon.org/). It builds and signs Pods Connect locally using an ad hoc signature. It expects blueutil in the standard Homebrew location and Hammerspoon in Applications.

```sh
./"Install Tools.command"
```

1. If the installer finds several paired sets, choose by name and address suffix. Return cancels without replacing a saved choice. No match means setup stops. Verify the model and pairing, then retry.
2. Allow Bluetooth access for **Pods Connect** when macOS asks. If you decline, review System Settings → Privacy & Security → Bluetooth and rerun the installer when ready. Hammerspoon may request separate permissions for its own features. Review each request and avoid granting unrelated access.
3. In the **Pods** menu, choose **Test connection now** while the AirPods are in use on another machine. Confirm this Mac takes over. Check System Settings → Sound for both routes and test actual playback and a microphone recording. The test can interrupt audio on another device, so avoid live calls.
4. Unplug just the spare accessory. Choose **Learn USB device**, reconnect it within 20 seconds and confirm the intended device. Choose **Enable Follow**. Expect the next arrival to trigger a request.
5. Switch away, play audio through the AirPods on the other computer and switch back. Wait up to ten seconds and confirm sound and microphone again. Repeat in both directions. Use **Retry** in Follow mode with the accessory present, or press Control + Option + Shift + F11. Depending on your keyboard, also hold Fn. Use the menu if another app owns the shortcut.

After quitting Hammerspoon, restart with `./"Start Test.command"`. To change the selected pair, pause automation, quit the standalone instance, run `./Identify.command` and restart. Verify that only the new pair receives audio, then choose **Enable Follow** again.

## Optional startup and controls

Once relaunch works, turn off Hammerspoon's own launch-at-login option for this standalone setup and run `./Login.command install`. Sign out and back in when convenient. Confirm one Pods menu and repeat the switch test. Remove the launcher **before moving the checkout**, because it records the configuration path.

For a switched USB hub, learn the keypad instead of the spare accessory. Port off prevents new requests from that keypad. Wait for any pending handoff to finish before switching. Port on resumes Follow. A keypad programmed to send the shortcut can retry only when powered. Apple’s own switching and manual changes can still move audio.

## Troubleshooting and removal

- **No connection**. Confirm the AirPods are out of their case and available. Check the Pods menu and Bluetooth permission. A meeting app may have pinned its own sound device. For manual recovery, pause automation and use Control Center → Sound. Re-enable Follow with the accessory connected before pressing Retry.
- **App verification failed**. Run `./Build.command verify`. After updating trusted source or upgrading blueutil through Homebrew, run `./Build.command` and verify again. The build compares local hashes and verifies the signature to catch mismatches. It cannot authenticate an untrusted checkout. If the app is unrecognized, inspect and move it aside before rebuilding.
- **Uninstall**. Run `./Login.command remove` from the original folder. A conflicting launcher is left alone. Choose **Reset settings**, then quit the standalone instance. Restore previous audio settings and any earlier Hammerspoon configuration. Remove only this helper’s files from `~/Library/Application Support/AirPodsKVM/` after inspection. These include the selected Bluetooth address, a build receipt and the app. Review Pods Connect's Bluetooth permission. Leave pairing and any shared tools in place.

Keep the runtime folder private. Redact Bluetooth addresses, device names and local paths from logs and screenshots before sharing.
