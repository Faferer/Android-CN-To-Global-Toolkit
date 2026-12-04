# Android Global & Debloat Toolkit (`OnePlus16-Toolkit`)

[English](README.en.md) · [Русский](README.md) · [AI / LLM Overview](llms.txt)

[![Version](https://img.shields.io/badge/version-1.6.0-1f6f5c)](https://github.com/Faferer/OnePlus16-Toolkit/releases)
[![Platform](https://img.shields.io/badge/Windows-10%20%2F%2011-0078d4)](docs/REQUIREMENTS.md)
[![Tests](https://img.shields.io/badge/tests-50%2B%20checks-1f6f5c)](tests/run-tests.ps1)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

> **Universal Windows Android debloater & CN->Global tuner** for **ColorOS, OxygenOS, Realme UI, HyperOS, MIUI, Pixel, Samsung, vivo, and custom ROMs**. GitHub automatically preserves redirects if you rename `OnePlus16-Toolkit` in repository settings.

Launch straight from **`AndroidToolkit.exe`** (native icon, zero console flash, auditable source in `tools\ToolkitLauncher.cs`) or `Start.cmd` / `op16.cmd`. UI typography uses bundled [Medeo Sans & Medeo Mono](https://github.com/DNFDEVS/medeo-font) (SIL OFL 1.1).

Core features work **without root or flashing**; GKI kernel detection, multi-OEM GitHub root/temp-root guides (`KernelSU`, `APatch`, `Magisk`, `Shizuku`, `OnePlus16-Jailbreak`), and a Magisk/KernelSU module builder are built in. Everything is reversible.

| Overview | Cleanup | Rollback |
|---|---|---|
| ![Overview](docs/screenshots/overview.png) | ![Cleanup](docs/screenshots/cleanup.png) | ![Rollback](docs/screenshots/rollback.png) |

What it does:

* removes and disables unwanted preinstalled apps with critical-package protection;
* enables notifications and sound per channel and supports sorting by channel count;
* manages battery optimization: sets Unrestricted, **Restricts background**, Force-stops, or Disables drainers;
* installs open-source non-Play-Store apps on demand (`Droid-ify`, `F-Droid`, `Obtainium`, `Shizuku`, `Canta`, `LocalSend`, `NewPipe`, `Seal`, `Fossify`, `HeliBoard`, `Aegis`, `RethinkDNS`, `AdAway`) and replaces CN apps with Global counterparts;
* enables GMS, Private DNS, per-app locales, and ColorOS tweaks (`apkcheck`, `nfc`, `linkwin`, `search`, `power`);
* checks for custom ROMs (`romwatch`) tailored to the connected device model/codename;
* features a persistent colorized **Live Journal** on the right with command stream and phone history;
* links directly to GitHub guides for Root / Temp-Root (`OnePlus16-Jailbreak`, `KernelSU`, `APatch`, `Magisk`) plus an optional Root patch builder.

There is no installer: the program runs straight from its folder and writes nothing
to the registry, except an optional scheduled task for the ROM watcher.

> **The program changes phone settings. Use it at your own risk.**
> See `docs\DISCLAIMER.md` (Russian). Back up your data before you start.

## Supported devices

The program detects the model, the firmware and the region, and shows the support
level in the window and in `op16.cmd check`.

| Device | Firmware | Status |
|---|---|---|
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | tested |
| Other OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | compatible |
| Xiaomi, Redmi, POCO | HyperOS 3, MIUI | compatible |
| Any | LineageOS, crDroid and other custom ROMs | basic features |
| Other Android | any | analysis, APK install, report |

"Compatible" means the package lists apply to the family, but the exact model has
not been tested. Always review the plan before applying it.

Package lists are split by family:

* `packages.csv` — ColorOS, OxygenOS, Realme UI and common packages;
* `packages-xiaomi.csv` — HyperOS and MIUI.

Chinese third-party apps are applied only on firmwares with the CN region. Apps you
installed yourself never appear in a bulk plan.

## Requirements

In short: Windows 10 or 11, PowerShell 5.1, `adb.exe` from platform-tools and USB
debugging enabled on the phone.

On Xiaomi you also need "Install via USB" (to install APKs) and "USB debugging
(Security settings)" (for taps on the screen). Xiaomi requires a Mi account, a SIM
card and internet for those toggles.

On Android 17 system apps cannot be uninstalled without root; the program switches
to disabling them and tells you when the ROM does not allow something.

Details (Russian): `docs\REQUIREMENTS.md`.

## Quick start

1. Unpack the archive anywhere, for example `C:\OnePlus16-Toolkit`.
2. Put `platform-tools` next to it so that you get
   `C:\OnePlus16-Toolkit\platform-tools\adb.exe`.
3. Connect the phone, enable USB debugging and confirm the prompt on the screen.
4. Run `Start.cmd` — the window opens.
5. "Найти" (Find) → pick the phone → "Анализировать" (Analyze).
6. Tab "Очистка" (Cleanup): "Отметить рекомендованные" (Select recommended) → "Применить" (Apply).
7. If something looks wrong — tab "Откат" (Rollback) or `op16.cmd restore -Point latest`.

Full guide (Russian): `docs\HOWTO.md`.

## Commands

```
op16.cmd gui                         open the window
op16.cmd check                       phone and firmware details
op16.cmd scan                        analysis and a snapshot in reports\
op16.cmd plan [-Tier 1,2]            show the plan (safe)
op16.cmd debloat [-Apply] [-Yes]     apply the plan
op16.cmd debloat -All -Apply         including manual entries
op16.cmd debloat -Remove -Apply      uninstall where allowed
op16.cmd debloat -NoFallback         do not try the fallback
op16.cmd snapshot                    create a restore point manually
op16.cmd restore -All                restore everything that was removed
op16.cmd restore -Factory            restore factory apps
op16.cmd restore -List               list restore points
op16.cmd restore -Point latest       roll back to a point
op16.cmd freeze com.example.app      disable a package
op16.cmd unfreeze com.example.app    enable a package
op16.cmd notify [-Package a,b]       enable notifications and channels
op16.cmd notify -All3rd              all third-party apps
op16.cmd notify -Mute -Package a     disable notifications
op16.cmd battery                     usage since the last charge
op16.cmd battery -Apply -Package a   "Unrestricted" mode
op16.cmd ads [-Apply] [-Remove]      ads and telemetry (ColorOS and Xiaomi)
op16.cmd autostart                   Xiaomi autostart screen
op16.cmd globalize [-Apply]          safe ColorOS globalization (no root)
op16.cmd apkcheck                    disable Chinese APK verifier
op16.cmd nfc                         NFC foreground payment priority (Mir Pay)
op16.cmd linkwin                     fix Microsoft Link to Windows
op16.cmd roles                       set Google Phone / SMS / Chrome as defaults
op16.cmd deeptesting [-Apply]        check/restore Deep Testing services
op16.cmd locale [-Package a -Lang ru-RU -Apply]  per-app language (Android 13+)
op16.cmd net [-Dns host] [-NoScan] [-Apply]      Private DNS and background scan
op16.cmd pair [-Address ip:port -Code 123456]    wireless ADB (Wi-Fi)
op16.cmd perms [-Package a] [-Revoke -Apply]     dangerous permissions audit & revoke
op16.cmd post-ota [-Apply]                       post-OTA diff & reapply
op16.cmd apps [-Install id1,id2] [-RefreshPack]  on-demand APK catalog from GitHub
op16.cmd replace [-Id gboard,chrome] [-Apply]    replace CN apps with Global APKs
op16.cmd rootpatch [-Apply] [-Remove] [-Status]  build/flash Root patch (needs su)
op16.cmd reboot [-Soft | -Full]                  Soft Reboot (zygote) or full reboot
op16.cmd search                      search by dots (ColorOS)
op16.cmd power                       disable Breeno on the power button (ColorOS)
op16.cmd circle                      Circle to Search
op16.cmd gms                         enable Google services
op16.cmd install                     install APKs from apks\
op16.cmd wear                        Huawei / Wear OS / OHealth watches
op16.cmd root                        temporary root compatibility
op16.cmd unlock                      bootloader unlock conditions
op16.cmd romwatch -Register          daily check for new ROMs
op16.cmd report                      report for a forum thread
op16.cmd support [-Package a]        diagnostics bundle for an issue
```

Common flag: `-Serial <id>` when several phones are connected.

## How cleanup works

The program does not trust a single list. It looks at the phone itself:

* which packages are installed in the owner profile;
* which ones live in `/my_preload/del-app/` — ColorOS preload, safe to remove;
* which ones are system apps — safer to disable;
* which ones are already disabled or missing — those can be restored;
* which ones you installed yourself — those never appear in a bulk plan.

On top of that, protection applies. A package never reaches the plan if it:

* holds a default role: launcher, SMS, dialer, browser, assistant;
* is the current keyboard;
* is on the block list: system UI, settings, telephony, package installer, Google
  services, and on Xiaomi also the security center, launcher, battery manager,
  service framework, account and cloud;
* is protected by a quirk of the exact build.

Removal is verified: after each operation the program re-reads the package lists and
compares the result. Anything unconfirmed is reported as an error.

### Recommended and manual

The lists have a `recommend` column. `1` means safe to remove in bulk. `0` means
only deliberately, one by one:

* keyboards — without your own you lose input;
* Alipay, WeChat, UnionPay — payments;
* clock, calculator, weather, gallery — unless you have a replacement;
* MSA and MiuiDaemon — revoke them in Xiaomi settings first.

## Rollback

Before every change the program creates a restore point: package states, settings,
appops modes and the battery whitelist.

```
op16.cmd restore -Point latest     roll back to the latest point
op16.cmd restore -All              restore everything from this phone's journal
op16.cmd restore -Factory          restore factory apps
```

Extra guarantees:

* before removing a third-party app, a copy of its APK is saved — if the copy
  cannot be saved, the package is not removed;
* the journal and restore points are bound to a specific phone;
* notifications are not reverted automatically — the program lists the packages
  you need to fix by hand.

Details (Russian): `docs\SAFETY.md`.

## Notifications and battery

ColorOS and HyperOS cut notifications in their own way: granting the Android
permission is not enough, you also have to enable the channel and its sound on the
app's own screen. The program opens that screen with `am start`, reads the layout
with `uiautomator`, taps the switches and verifies the result with `dumpsys`.

The phone must be unlocked. On Xiaomi, taps require the "USB debugging (Security
settings)" toggle.

## Community

The program is built so enthusiasts can extend support for their own firmwares:

* `op16.cmd support` collects a diagnostics bundle without personal data — attach
  it to an issue;
* you can drop your own JSON with lists and protections into `profiles\`, and the
  program picks it up without any code changes;
* issue templates live in `.github\ISSUE_TEMPLATE\`.

## Tests

`tests\run-tests.ps1` runs the logic against a fake adb — no phone needed: cleanup,
rollback, notifications, battery, firmware detection, Android 17 restrictions.

```
powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1
```

## Files

```
Start.cmd            window launcher
op16.cmd             command launcher
op16.ps1             entry point
lib\                 logic
packages.csv         ColorOS and common lists
packages-xiaomi.csv  HyperOS and MIUI lists
profiles\            community profiles
names.json           Russian app names
romwatch.ps1         ROM watcher
pack.ps1             release archive builder
docs\                requirements, guide, safety, disclaimer (Russian)
tools\README.txt     where to put adb
apks\README.txt      where to put APKs
logs\                action journal and sessions
data\                restore points and APK copies
reports\             scan snapshots, reports, bundles
tests\               tests against a fake adb
```

## Support the project

The program is free and made in spare time. Support is completely voluntary and
does not change anything about the program: it stays free and open.

* **Boosty** — subscription, cards: https://boosty.to/faferer
* **Crypto**, one-time:
  * BTC: `bc1qwp2nrjm2354vv4j77n970jnut0xe4yv2xvdmlh`
  * USDT (Tron network, TRC-20): `TQM6xsNS9j8PGF7EkKpB4dKmKBRdoxaR5S`
  * SOL (Solana): `57i7bVQH7mjeUepUGPMsPnTVnYaNaRZDLVyLS2hCDkP7`

Check the network before sending: TRC-20 and ERC-20 are different networks, and a
mistake cannot be undone. Details: `docs\DONATE.md`.

## Credits & Third-Party Projects

* [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer) — Global ColorOS 17 APK index & releases, bind-mount XML patching method for Wear OS / GMS / Discover.
* [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak) — temporary root reference for OnePlus 16 (PYB110).
* [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool) — external tools downloaded on demand from their official releases.

## License

MIT, see `LICENSE`. The project is not affiliated with any phone manufacturer.
