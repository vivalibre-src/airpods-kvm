# Contributing

Describe the device, operating system, expected result and exact step that failed. Redact Bluetooth addresses, device names, serial numbers, usernames and meeting details. Use synthetic devices for tests. Contributions must be suitable for distribution under GPL-3.0-only.

## Checks from the repository root

- Run `lua tests/mac.lua` with Lua 5.4 or newer. It simulates the Hammerspoon integration and Core Audio routes.
- On macOS with Apple command line tools, run `zsh -f tests/mac-setup.zsh`. It uses an isolated home and fake Bluetooth inventory.
- Run `pwsh -NoProfile -File tests/windows.ps1` for Windows logic. Also run `powershell.exe -NoProfile -File tests/windows.ps1` on Windows. These tests use fixtures.

Never test a pull request on your daily computer until you have reviewed its code. Do not run untrusted scripts with elevated privileges. Keep Bluetooth hardware and user data out of CI.

## Release review

Freeze a clean source commit. Have three reviewers inspect it independently for setup and documentation, maintainability and failure handling, and security and distribution. Each finding needs a location, consequence, proposed fix and repeatable check. A nit is cosmetic only. Any issue affecting privacy, behaviour, installation or recovery must be resolved or explicitly reported before release.

Retest fixes from a clean checkout. Rotate reviewers across components. Record the commit and unresolved risks. Check the hardware matrix in the README before claiming compatibility. Verify the published archive against the reviewed commit. Do not include runtime directories, old transfer kits, user settings or binaries.
