# Android CN-to-Global Toolkit

[English](README.en.md) · [Русский](README.md) · [AI / LLM Overview](llms.txt)

[![Version](https://img.shields.io/badge/version-2.5.3-1f6f5c)](https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases)
[![Platform](https://img.shields.io/badge/Windows-10%20%2F%2011-0078d4)](docs/REQUIREMENTS.md)
[![Tests](https://img.shields.io/badge/tests-68%20checks-1f6f5c)](tests/run-tests.ps1)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

> **Universal Windows Android debloater & CN->Global tuner** for **ColorOS, OxygenOS, Realme UI, HyperOS, MIUI, Pixel, Samsung, vivo, and custom ROMs**. Formerly `OnePlus16-Toolkit` — all legacy URLs redirect here automatically.

Launch directly via **`AndroidToolkit.exe`** (native icon, zero console flash, open source in `tools\ToolkitLauncher.cs`) or `Start.cmd` / `toolkit.cmd`. Includes full RU / EN interface, Dark & Light themes, and bundled [Medeo Sans & Medeo Mono](https://github.com/DNFDEVS/medeo-font) fonts (SIL OFL 1.1).

Core features work **without root or flashing**; GKI kernel detection, multi-OEM GitHub root/temp-root guides (`KernelSU`, `APatch`, `Magisk`, `Shizuku`, `OnePlus16-Jailbreak`), and a Magisk/KernelSU module builder are built in. Everything is reversible.

| Overview | Cleanup | Service (Dark) | Rollback |
|---|---|---|---|
| ![Overview](docs/screenshots/overview.png) | ![Cleanup](docs/screenshots/cleanup.png) | ![Service](docs/screenshots/dark-service.png) | ![Rollback](docs/screenshots/rollback.png) |

What it does:

* removes and disables unwanted preinstalled apps with critical-package protection + export/import cleanup & battery **presets** (`profiles\*.json`);
* walks new users through a 5-step **First-Time Setup Wizard** (restore point -> debloat -> rootless globalizer -> starter apps -> messengers);
* **transfers apps & data** between phones (Method 1 rootless: APK/Split-APK/OBB; Method 2 rooted: full `/data/data` migration with mandatory dual-side `su` scan) featuring duplicate protection and detailed error explanations;
* enables notifications and sound per channel and sorts by channel count, plus **CN ColorOS Push Boost** (`pushboost`: rootless GMS + 3rd-party background/Doze whitelist without `CrossProfileTestApp`, disabling `phantom_procs` & `use_freezer`, with Clone Phone / Recents-lock / Gmail checklist);
* manages battery optimization: Unrestricted, **Restrict background**, Force-stop, Disable, plus a **Live Running Background Services** monitor;
* audits **Unused / Least-Used Apps** (`unused` / Last Used) from `dumpsys usagestats` (never-opened & oldest apps first) for safe uninstall/disable with APK backup & restore points;
* features **App Catalog v6 (64+ curated apps + parallel online search across F-Droid, IzzyOnDroid ~1,400 APKs & GitHub scored by relevance)**, multi-threaded icon caching, theme-aware RU/EN hover tooltips, `#camera` (**GCam Hub** BSG/AGC), **APKMirror (`.apkm`)** & LSPosed modules (`ColorOSNotifyIcon`, `MIUINativeNotifyIcon`, `Sumi`, `Status C17`, `HyperIsland`), plus `v2rayNG`, `Husi`, `NekoBox`, `Happ`, `AmneziaVPN`, `Morphe`, **Morphe Desktop (`.jar`)**, `Morphe Patches`, `MicroG RE`, `Mihon`, `SAI`, `TikTok You`, and `Global Pack (288 APKs)`;
* manages **Shizuku via ADB** (`shizuku`: download, install & start daemon without root) and installs `.apk` / `.apks` / **`.apkm`** / `.xapk` bundles with automatic fallback for streamed-install restrictions;
* provides **Smart Ad Cleaner** (`smartads`: turns off ad flags, pure ad-SDKs, **marketing notification channels**, and optional UI switches across **ColorOS, HyperOS, OriginOS (vivo), MagicOS (Honor) & Samsung One UI** WITHOUT removing Store, Browser, or updates);
* includes a **Pre-Install APK Analyzer** (parses Binary `AndroidManifest.xml`, SDKs, cert SHA-256, high-risk permissions & device version check) alongside `.apk` / `.apks` / `.xapk` bundle installation;
* runs **incremental `DCIM / Pictures / Documents / Download` backups** over ADB skipping matching local files;
* adds an **11-item Globalization Tweaks Checklist with live eligibility (`Applied / Not needed / ColorOS only`) and persistence tags**, **rootless display & net tweaks** (`0.5x` animations, **auto-detected panel max refresh rate from `dumpsys display`**, `Breeno Feed / Mi Minus Screen` removal, `*#*#4636#*#*`, **1-click Wi-Fi ADB 5555 `[Until reboot]`**), rich hover tooltips on every block, and a dedicated **`Root` tab** (Magisk/KernelSU/APatch module builder, Overlay unmount, Qualcomm EFS backup, `/data/data` transfer, LSPosed group, OnePlus ARB checker, and multi-OEM Bootloader Unlock matrix);
* includes **PC keyboard text typing** to phone, screenshot capture, toolkit self-update check (`update`), GMS, Private DNS, and ColorOS/Xiaomi tweaks;
* checks for custom ROMs (`romwatch`) with a guided **Step 1: Brand Bootloader Unlock Guide -> Step 2: ROM Flashing Guide** flow, renders a colorized **Live Journal**, and links to Root/GKI guides (`KernelSU`, `APatch`, `Magisk`, `Shizuku`, `OnePlus16-Jailbreak`).

There is no installer: the program runs straight from its folder and writes nothing
to the registry, except an optional scheduled task for the ROM watcher.

> **The program changes phone settings. Use it at your own risk.**
> See `docs\DISCLAIMER.md` (Russian). Back up your data before you start.

## Supported devices

The program detects the model, the firmware and the region, and shows the support
level in the window and in `toolkit.cmd check`.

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

* `config\packages.csv` — ColorOS, OxygenOS, Realme UI and common packages;
* `config\packages-xiaomi.csv` — HyperOS and MIUI.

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

1. Unpack the archive anywhere, for example `C:\Android-CN-To-Global-Toolkit`.
2. Put `platform-tools` next to it so that you get
   `C:\Android-CN-To-Global-Toolkit\platform-tools\adb.exe`.
3. Connect the phone, enable USB debugging and confirm the prompt on the screen.
4. Run **`AndroidToolkit.exe`** (or `Start.cmd`) — the window opens.
5. "Find" → pick the phone → "Analyze".
6. Tab "Cleanup": "Select recommended" → "Apply".
7. If something looks wrong — tab "Rollback" or `toolkit.cmd restore -Point latest`.

Full guide (Russian): `docs\HOWTO.md`.

## Commands

```
toolkit.cmd gui                         open the window
toolkit.cmd check                       phone and firmware details
toolkit.cmd scan                        analysis and a snapshot in reports\
toolkit.cmd plan [-Tier 1,2]            show the plan (safe)
toolkit.cmd debloat [-Apply] [-Yes]     apply the plan
toolkit.cmd debloat -All -Apply         including manual entries
toolkit.cmd debloat -Remove -Apply      uninstall where allowed
toolkit.cmd debloat -NoFallback         do not try the fallback
toolkit.cmd snapshot                    create a restore point manually
toolkit.cmd restore -All                restore everything that was removed
toolkit.cmd restore -Factory            restore factory apps
toolkit.cmd restore -List               list restore points
toolkit.cmd restore -Point latest       roll back to a point
toolkit.cmd freeze com.example.app      disable a package
toolkit.cmd unfreeze com.example.app    enable a package
toolkit.cmd notify [-Package a,b]       enable notifications and channels
toolkit.cmd notify -All3rd              all third-party apps
toolkit.cmd notify -Mute -Package a     disable notifications
toolkit.cmd battery                     usage since the last charge
toolkit.cmd battery -Apply -Package a   "Unrestricted" mode
toolkit.cmd ads [-Apply] [-Remove]      ads and telemetry (ColorOS and Xiaomi)
toolkit.cmd autostart                   Xiaomi autostart screen
toolkit.cmd globalize [-Apply]          safe ColorOS globalization (no root)
toolkit.cmd apkcheck                    disable Chinese APK verifier
toolkit.cmd nfc                         NFC foreground payment priority (Mir Pay)
toolkit.cmd linkwin                     fix Microsoft Link to Windows
toolkit.cmd roles                       set Google Phone / SMS / Chrome as defaults
toolkit.cmd deeptesting [-Apply]        check/restore Deep Testing services
toolkit.cmd locale [-Package a -Lang ru-RU -Apply]  per-app language (Android 13+)
toolkit.cmd net [-Dns host] [-NoScan] [-Apply]      Private DNS and background scan
toolkit.cmd pair [-Address ip:port -Code 123456]    wireless ADB (Wi-Fi)
toolkit.cmd perms [-Package a] [-Revoke -Apply]     dangerous permissions audit & revoke
toolkit.cmd post-ota [-Apply]                       post-OTA diff & reapply
toolkit.cmd apps [-Install id1,id2] [-RefreshPack]  on-demand APK catalog from GitHub
toolkit.cmd replace [-Id gboard,chrome] [-Apply]    replace CN apps with Global APKs
toolkit.cmd rootpatch [-Apply] [-Remove] [-Status]  build/flash Root patch (needs su)
toolkit.cmd reboot [-Soft | -Full]                  Soft Reboot (zygote) or full reboot
toolkit.cmd search                      search by dots (ColorOS)
toolkit.cmd power                       disable Breeno on the power button (ColorOS)
toolkit.cmd circle                      Circle to Search
toolkit.cmd gms                         enable Google services
toolkit.cmd install                     install APKs from apks\
toolkit.cmd wear                        Huawei / Wear OS / OHealth watches
toolkit.cmd root                        temporary root compatibility
toolkit.cmd unlock                      bootloader unlock conditions
toolkit.cmd romwatch -Register          daily check for new ROMs
toolkit.cmd report                      report for a forum thread
toolkit.cmd support [-Package a]        diagnostics bundle for an issue
toolkit.cmd analyze -Path app.apk       inspect APK permissions, SDK & signature pre-install
toolkit.cmd mediabackup [-Out dir]      incremental DCIM/Documents ADB backup
toolkit.cmd display -Action anim05|maxhz|feed_off|wifi_adb_on   0.5x anim, 120 Hz & Wi-Fi ADB
toolkit.cmd unlockprep                  multi-OEM bootloader unlock prep & ARB check
toolkit.cmd smartads [-Apply] [-MuteChannels] [-UiAuto]   smart OEM ad clean (keeps Store/Browser)
toolkit.cmd shizuku [-Install] [-Start] download, install & start Shizuku daemon via ADB
toolkit.cmd unused [-Days 30] [-All]        list least/never-used apps (Last Used)
toolkit.cmd pushboost [-Apply] [-GmsOnly] [-NoFreezer]  CN ColorOS Push Boost (GMS background & unfreeze)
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
toolkit.cmd restore -Point latest     roll back to the latest point
toolkit.cmd restore -All              restore everything from this phone's journal
toolkit.cmd restore -Factory          restore factory apps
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

* `toolkit.cmd support` collects a diagnostics bundle without personal data — attach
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
AndroidToolkit.exe   native GUI launcher with icon (no console window)
Start.cmd            fallback console GUI launcher
toolkit.cmd          command-line launcher
toolkit.ps1          PowerShell entry point
config\              package lists (packages*.csv), catalog.json, names.json, ui-lexicon.json
lib\                 logic and WinForms UI modules
tools\               ToolkitLauncher.cs, build-launcher.ps1, romwatch.ps1, pack.ps1, adb
fonts\               Medeo Sans and Medeo Mono fonts (SIL OFL 1.1)
assets\              app.ico icon
profiles\            community device profiles
docs\                documentation and screenshots
tests\               automated tests against a fake adb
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
