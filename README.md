# AirPods KVM

Switch your monitor to another computer and bring your AirPods Pro 3 with you. A local helper on each computer watches for a USB accessory that moves with the KVM. Audio travels directly over Bluetooth. No network connection between computers is needed.

**Status: preview.** Earlier builds worked on a desk with a TESmart PKS0401A10, two Macs and a Windows 10 PC. The release copy changes device matching, installation and failure handling. Repeat the hardware checks below before relying on it for meetings.

## Try it with equipment you already have

Use a spare, low-power USB accessory that your KVM connects to just one computer at a time. A spare mouse receiver can work. Avoid mounted drives. Keep the ordinary keyboard and mouse on their dedicated ports. Their connections may be emulated even when the screen changes.

| Computer | What the helper selects | Setup |
| --- | --- | --- |
| Mac | AirPods output and microphone | [Mac instructions](Mac/README.md) |
| Windows 10 | AirPods stereo playback. The helper leaves recording and communications defaults alone. | [Windows instructions](Windows/README.md) |

1. Pair your AirPods and verify manual playback on each computer. On the Macs, also check microphone input.
2. Connect the spare accessory to the shared USB port. Use the platform instructions on each computer to identify that accessory and test a connection.
3. Start the helpers. Switch away and back. The new computer should request audio once. Test both directions before adding a third computer.

If both computers keep seeing the accessory, there is no selection signal. Solve that first. If the previous computer will not release the AirPods, try a manual disconnect there. Changing the USB accessory cannot fix a Bluetooth takeover problem.

## Everyday use

| To do this | Action |
| --- | --- |
| Follow the screen | Leave the accessory connected. A new USB arrival triggers a request. |
| Stay on a call | Wait for any current switch to finish. Disconnect only the accessory before switching screens. |
| Resume | Reconnect the accessory to the KVM while viewing the desired computer. |
| Retry | With the accessory present and automation enabled, press Ctrl + Alt + Shift + F11. On Mac use Option for Alt. |

An optional hub with individually switched ports can disconnect the accessory at a button press. A programmable keypad can double as the accessory and send the Retry shortcut. Check that the hub retains its position across switches. Avoid buying either until the spare accessory works.

**Call privacy.** An unlocked switch can move a meeting to speakers or a built-in mic. Disconnecting the accessory stops new requests from these helpers. It cannot recall a Bluetooth request already sent or prevent Apple's own switching. Choose the AirPods manually on your phone to take them back. The helpers do not continuously reclaim them. A USB reset may look like a new arrival.

## Verify a release

For every pair of computers, switch both ways three times. With three computers that means 18 handoffs. Start with sound on the source. Verify sound in the earbuds at the destination within ten seconds, both Mac microphones in a test call, and unchanged Windows input settings. Test Hold during a non-sensitive call, resume, quick switches, sleep and wake, VPN use and Retry after taking the earbuds out of their case. Record any manual interventions.

See [contributing and tests](CONTRIBUTING.md) and [security](SECURITY.md). This project is independent of Apple and the KVM vendors.

## License

[GNU GPL version 3 only](LICENSE) (GPL-3.0-only). No warranty. Separately installed programs retain their own licenses. This repository ships source and setup scripts, with no third-party installers or executables.
