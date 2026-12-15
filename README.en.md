<p align="center">
  <a href="README.md"><img src="https://img.shields.io/badge/🇷🇺%20Русский-1f2937?style=flat-square" alt="Русский"></a>
  <a href="README.en.md"><img src="https://img.shields.io/badge/🇬🇧%20English-16a34a?style=flat-square" alt="English"></a>
  <a href="llms.txt"><img src="https://img.shields.io/badge/🤖%20llms.txt-0f172a?style=flat-square" alt="llms.txt"></a>
  <a href="llms-full.txt"><img src="https://img.shields.io/badge/📄%20llms--full.txt-0f172a?style=flat-square" alt="llms-full.txt"></a>
</p>

<p align="center">
  <img src="assets/readme-banner.png" alt="Android CN-to-Global Toolkit — ColorOS 17, OriginOS 7, HyperOS, One UI" width="100%">
</p>

<p align="center"><strong>Universal Windows debloater &amp; CN-to-Global Android tuner — reversible, snapshot-backed.</strong></p>
<p align="center">🛡️ <b>Core toolkit runs rootless via ADB</b> — plus Root Patch builder, ARB checker, CN Push Boost, and 65+ app catalog.</p>

<p align="center">
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/github/v/release/Faferer/Android-CN-To-Global-Toolkit?style=for-the-badge&logo=github&label=Release&color=16a34a" alt="Release"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Faferer/Android-CN-To-Global-Toolkit/ci.yml?branch=main&style=for-the-badge&logo=github&label=CI%20tests" alt="CI Tests"></a>
  <a href="docs/REQUIREMENTS.md"><img src="https://img.shields.io/badge/Windows-10_%2F_11-0078d4?style=for-the-badge&logo=windows&logoColor=white" alt="Windows 10 / 11"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-3b82f6?style=for-the-badge" alt="MIT License"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/stargazers"><img src="https://img.shields.io/github/stars/Faferer/Android-CN-To-Global-Toolkit?style=for-the-badge&logo=github&label=Stars" alt="GitHub Stars"></a>
</p>

<p align="center">
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/badge/%E2%AC%87%EF%B8%8F_Download-16a34a?style=for-the-badge&logo=github&logoColor=white" alt="Download Latest"></a>
  <a href="docs/wiki/README.md"><img src="https://img.shields.io/badge/%F0%9F%93%96_Wiki-0ea5e9?style=for-the-badge" alt="Beginner Wiki"></a>
  <a href="https://boosty.to/faferer"><img src="https://img.shields.io/badge/Boosty-Support-F15F2C?style=for-the-badge&logo=boosty&logoColor=white" alt="Boosty"></a>
  <a href="#support"><img src="https://img.shields.io/badge/%F0%9F%92%8E_Donate-0f766e?style=for-the-badge" alt="Support the project"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/issues/new/choose"><img src="https://img.shields.io/badge/%F0%9F%90%9B_Issue-334155?style=for-the-badge&logo=github&logoColor=white" alt="Open Issue"></a>
</p>

> **Universal Windows Android debloater & CN->Global tuner** for **ColorOS, OxygenOS, Realme UI, HyperOS, MIUI, OriginOS, FuntouchOS, One UI, Pixel, and custom ROMs**. Formerly `OnePlus16-Toolkit` — all legacy URLs redirect here automatically.

Launch directly via **`AndroidToolkit.exe`** (native icon, zero console flash, open source in `tools\ToolkitLauncher.cs`) or `Start.cmd` / `toolkit.cmd`. Includes full RU / EN interface, Dark & Light themes, and bundled [Medeo Sans & Medeo Mono](https://github.com/DNFDEVS/medeo-font) fonts (SIL OFL 1.1).

### 👋 First time here? Start with these 5 steps

You do not need to type any code — **almost everything is done with buttons in the app**. The `toolkit.cmd` commands below are an optional path for advanced users.

1. **Download:** open [Releases](https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest) → **Assets** → **`Android-CN-To-Global-Toolkit-<version>.zip`**. Ignore the green **Code** button and "Source code".
2. **Unpack** into a folder without spaces/Cyrillic, e.g. `C:\Android-CN-To-Global-Toolkit`. There is no installer — the app runs from the folder.
3. **Phone:** Settings → About device → Version → tap "Version number" 7 times → Developer options → enable **USB debugging**. Connect the cable, unlock the phone and tap **Allow USB debugging → Always allow**. USB mode: "File transfer" (on ColorOS 17 the item may be called **"USB modem"**).
4. **On the PC:** run **`AndroidToolkit.exe`** (or **`Start.cmd`** if Windows blocks it). Agree to download ADB (~7 MB) on first launch. In the window: **Find → Analyze**, then **First-Time Setup Wizard** (cleanup, globalization, base apps, notifications).
5. **Set up the new phone with the toolkit first**, then sign in to accounts and migrate data. If anything looks wrong — the **Rollback** tab restores changes.

**Step-by-step guide (in Russian, with screenshots in words): [Wiki: Start from zero](docs/wiki/00-start-here.md).**

### 🚀 Quick start without ZIP (recommended)

If SmartScreen/antivirus blocks the unsigned exe or you simply don't want to download a ZIP, run from source. `git clone` does not set Mark-of-the-Web, so Windows does not treat the files as "downloaded from the internet".

```powershell
git clone https://github.com/Faferer/Android-CN-To-Global-Toolkit.git
cd Android-CN-To-Global-Toolkit
.\Start.cmd
```

If PowerShell blocks scripts:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Start.cmd
```

`AndroidToolkit.exe` is optional: the GUI opens via `Start.cmd`, the CLI via `toolkit.cmd`. Update later with `git pull`. Details: [Antivirus, SmartScreen and running without ZIP](docs/wiki/10-antivirus.md) (RU).

Core features work **without root or flashing**; GKI kernel detection, multi-OEM GitHub root/temp-root guides (`KernelSU`, `APatch`, `Magisk`, `Shizuku`, `OnePlus16-Jailbreak`), and a Magisk/KernelSU module builder are built in. Everything is reversible.

| Overview | Cleanup | Service (Dark) | Rollback |
|---|---|---|---|
| ![Overview](docs/screenshots/overview.png) | ![Cleanup](docs/screenshots/cleanup.png) | ![Service](docs/screenshots/dark-service.png) | ![Rollback](docs/screenshots/rollback.png) |

What it does:

* removes and disables unwanted preinstalled apps with critical-package protection + export/import cleanup & battery **presets** (`profiles\*.json`);
* walks new users through a 5-step **First-Time Setup Wizard** (restore point -> debloat -> rootless globalizer -> starter apps -> messengers);
* **transfers apps & data** between phones (Method 1 rootless: APK/Split-APK/OBB; Method 2 rooted: full `/data/data` migration with mandatory dual-side `su` scan) featuring duplicate protection and detailed error explanations;
* enables notifications and sound per channel, filters by **unified app presets (14 RU + global categories: `ru_all`, RU Banks, Messengers, Gov, VPN, etc.)**, status (**Allowed / Restricted**), and channel count, plus **CN ColorOS Push Boost** (`pushboost`: rootless GMS + 3rd-party background/Doze whitelist without `CrossProfileTestApp`, disabling `phantom_procs` & `use_freezer`, with Clone Phone / Recents-lock / Gmail checklist);
* manages battery optimization: Unrestricted, **Restrict background**, 1-click **group profile apply** (with GMS & system protection), real background status filters (**Allowed / Restricted / Optimized**), Force-stop, Disable, plus a **Live Running Background Services** monitor;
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
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | tested: analysis, cleanup, globalization, notifications |
| Other OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | not tested on the model: family package lists |
| vivo / iQOO | OriginOS 7 / FuntouchOS | not tested on the model: family package lists |
| Xiaomi, Redmi, POCO | HyperOS 3, MIUI | not tested on the model: family package lists |
| Samsung Galaxy | One UI | not tested on the model |
| Any | LineageOS, crDroid and other custom ROMs | not tested: basic features |
| Other Android | any | analysis, APK install, report |

"Not tested" means the program was not run on that model: the package lists apply
to the family, but the result on a specific ROM is unknown. To see what is really
supported on the connected phone, run `toolkit.cmd caps` — it reports root, modules,
Zygisk, SUSFS and missing `settings` keys without guessing.

Package lists are split by family:

* `config\packages.csv` — ColorOS, OxygenOS, Realme UI and common packages;
* `config\packages-xiaomi.csv` — HyperOS and MIUI;
* `config\packages-vivo.csv` — OriginOS 7 and FuntouchOS.

Chinese third-party apps are applied only on firmwares with the CN region. Apps you
installed yourself never appear in a bulk plan.

## Requirements

In short: Windows 10 or 11, PowerShell 5.1 and USB debugging enabled on the phone.

**ADB is not bundled in the ZIP.** On the first GUI launch the toolkit offers to download the official Google **platform-tools** (~7 MB) into the toolkit folder. Alternatively, place `platform-tools\adb.exe` manually, install the Android SDK, or add `adb` to `PATH`. CLI without the GUI does not auto-download: if ADB is missing, `toolkit.cmd` asks you to provide platform-tools.

On Xiaomi you also need "Install via USB" (to install APKs) and "USB debugging
(Security settings)" (for taps on the screen). Xiaomi requires a Mi account, a SIM
card and internet for those toggles.

On Android 17 system apps cannot be uninstalled without root; the program switches
to disabling them and tells you when the ROM does not allow something.

Details (Russian): `docs\REQUIREMENTS.md`.

## Quick start

1. Unpack the archive anywhere without spaces/Cyrillic, for example `C:\Android-CN-To-Global-Toolkit`.
2. **ADB:** if `platform-tools\adb.exe` is missing, click **"Yes"** when the toolkit offers to download official platform-tools (~7 MB). Alternatively, place it at `C:\Android-CN-To-Global-Toolkit\platform-tools\adb.exe`.
3. **On the phone:** Settings → About device → Version → tap "Version number" 7 times → Developer options → **USB debugging**. Connect the cable (USB mode "File transfer"; on ColorOS 17 it may be called **"USB modem"**) and confirm **Allow USB debugging** on the screen.
4. Run **`AndroidToolkit.exe`** (or `Start.cmd`) — the window opens.
5. In the PC window: **"Find" → pick the phone → "Analyze"**.
6. Click **"First-Time Setup Wizard"** (Overview tab) — it creates a restore point and walks through cleanup, globalization, base apps and notifications. Or manually: "Cleanup" tab → "Select recommended" → "Apply".
7. If something looks wrong — tab "Rollback" or `toolkit.cmd restore -Point latest`.

Full guide (Russian): `docs\HOWTO.md`.

**[Beginner wiki (Russian)](docs/wiki/README.md)** covers every subsystem in plain language:

* **[Start from zero](docs/wiki/00-start-here.md)** — what to download, how to connect the phone, what is automatic vs manual, new-phone order, updates and max-Hz FAQ;
* **[Glossary](docs/wiki/01-glossary-root-and-adb.md)** — ADB, Shizuku, Temp-Root, EDL, ARB, Zygisk explained;
* **[Local OTA](docs/wiki/02-local-ota-and-updates.md)** — flashing a `.zip` and fixing the greyed-out install button;
* **[ColorOS 17 & ColorGoogle](docs/wiki/03-coloros-17-and-colorgogle.md)** — Screen −1, NFC/SberPay, search button → Gemini;
* **[Migration & Root](docs/wiki/04-migration-and-root-guide.md)** — when root actually helps;
* **[vivo OriginOS](docs/wiki/05-vivo-originos-guide.md)** — push notifications, AOD, NFC without root;
* **[Morphe](docs/wiki/06-morphe-youtube-reddit.md)** — YouTube and Reddit without ads;
* **[Plus Key & Circle to Search](docs/wiki/07-pluskey-and-circle.md)** — the side button and why Circle is unavailable on CN firmware;
* **[Troubleshooting](docs/wiki/08-troubleshooting.md)** — black screen after reboot, broken widgets, Chinese search coming back, OPPO account refusal;
* **[CLI reference](docs/wiki/09-cli-reference.md)** — every command with its arguments plus ready-made scenarios;
* **[Antivirus, SmartScreen and running without ZIP](docs/wiki/10-antivirus.md)** — why AV flags it, source run, official ADB, false-positive report.

## Cameras (GCam / LMC / AGC / OpenCamera)

Separate folder with a curated list: **[mini-guide (RU)](docs/camera/README.md)** and **[device links (RU)](docs/camera/links.md)**.

- **OnePlus / OPPO / realme:** LMC 8.4 R18 or AGC 9.6 / BSG 9.7; use the `aweme` variant for all lenses. There is no OnePlus 16-specific config yet: start with a OnePlus 13/13R config and test every lens.
- **Xiaomi / Redmi / POCO:** BSG/AGC/LMC + device config; MediaTek models are worse.
- **Samsung:** stock/Expert RAW; GCam with `_ruler`/`_scan3d`/`_samsung` packages.
- **Pixel:** stock Google Camera; mods from BigKaka/BSG/MWP.
- **Meitu and other MediaTek:** regular GCam usually does not work — use GCam Go, OpenCamera or stock.
- **OpenCamera:** for manual controls/RAW, not HDR+.

## ColorOS mods (Root / LSPosed)

Breakdown of **LuckyTool**, **FCMFix**, **Status C17**, **Color lyric**, **ColorOS Globalizer**, **COUI-Kit** and **PUI Themed**: [docs/coloros-mods.md](docs/coloros-mods.md). Root/LSPosed mods, not for beginners; keep Safe Mode and understand the risks.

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
toolkit.cmd caps [-Json]                capabilities: root, modules, Zygisk, SUSFS, kernel, settings keys
toolkit.cmd share [-NoOpen]             one-click Support ZIP + prefilled GitHub issue
toolkit.cmd modguard [-Action arm|check|recover|status] [-Module id]  root module guard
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
toolkit.cmd restore -Settings         restore only settings from the journal (baseline)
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
config\              package lists (packages*.csv), app-presets.json, catalog.json, names.json, ui-lexicon.json
lib\                 logic and WinForms UI modules
tools\               ToolkitLauncher.cs, build-launcher.ps1, romwatch.ps1, pack.ps1, adb
fonts\               Medeo Sans and Medeo Mono fonts (SIL OFL 1.1)
assets\              app.ico icon
profiles\            community device profiles
docs\                documentation and screenshots
tests\               automated tests against a fake adb
```

<a id="support"></a>

## 💖 Support the project

The program is completely free and open-source (MIT), built in spare time. Voluntary support helps acquire test hardware and verify new ROM updates.

<p align="center">
  <a href="https://boosty.to/faferer"><img src="https://img.shields.io/badge/Boosty-Support_via_Card-F15F2C?style=for-the-badge&logo=boosty&logoColor=white" alt="Boosty"></a>
  <a href="docs/DONATE.md"><img src="https://img.shields.io/badge/%F0%9F%93%84_Details-DONATE.md-1f6f5c?style=for-the-badge" alt="DONATE.md"></a>
</p>

<details>
<summary><b>💎 Crypto</b> — BTC · USDT (TRC-20) · SOL</summary>

| Asset | Network | Address |
|:--|:--|:--|
| <img src="https://img.shields.io/badge/BTC-F7931A?style=flat-square&logo=bitcoin&logoColor=white" alt="BTC"> | Bitcoin (SegWit) | `bc1qwp2nrjm2354vv4j77n970jnut0xe4yv2xvdmlh` |
| <img src="https://img.shields.io/badge/USDT-26A17B?style=flat-square&logo=tether&logoColor=white" alt="USDT"> | TRON · TRC-20 | `TQM6xsNS9j8PGF7EkKpB4dKmKBRdoxaR5S` |
| <img src="https://img.shields.io/badge/SOL-9945FF?style=flat-square&logo=solana&logoColor=white" alt="SOL"> | Solana (+ SPL / USDC) | `57i7bVQH7mjeUepUGPMsPnTVnYaNaRZDLVyLS2hCDkP7` |

<sub>Double-check the network before sending: TRC-20 and ERC-20 are different networks, and a mistake cannot be undone. Details: <a href="docs/DONATE.md">docs/DONATE.md</a>.</sub>
</details>

## Credits & Third-Party Projects

* [Denis (@SteelFr0st)](https://github.com/SteelFr0st) — `vivo OriginOS 7 / Android 17` support ([PR #2](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/2)), unified RU + global app presets and Allowed / Restricted filters for Notifications & Battery ([PR #3](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/3)).

* [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer) — Global ColorOS 17 APK index & releases, bind-mount XML patching method for Wear OS / GMS / Discover.
* [RemuruSama/OTA-Pulse](https://github.com/RemuruSama/OTA-Pulse) — official OnePlus / OPPO / realme OTAs, ARB check, and selective `init_boot`/`boot.img` extraction.
* [komi-store/komi-store](https://github.com/komi-store/komi-store) — open-source one-click app store for GitHub, Codeberg, and Forgejo releases.
* [joeyandu/ColorGoogle](https://github.com/joeyandu/ColorGoogle) — open-source desktop Search redirection to Gemini / Google Search on CN ColorOS 16/17.
* [PerformanC/ReZygisk](https://github.com/PerformanC/ReZygisk) & [krilikd-factory/KriZygisk](https://github.com/krilikd-factory/KriZygisk) — open-source Zygisk providers for KernelSU / APatch / Magisk.
* [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak) — temporary root reference for OnePlus 16 (PYB110).
* [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool) — external tools downloaded on demand from their official releases.

> **Search & AI Reference:** [`llms.txt`](llms.txt) · [`llms-full.txt`](llms-full.txt) · [Beginner Wiki](docs/wiki/README.md) · Windows Android CN-to-Global ADB debloater (`OnePlus 16 PYB110 ColorOS 17`, `OPPO`, `realme`, `vivo OriginOS 7`, `Xiaomi HyperOS 3`, `Samsung One UI`): rootless bloatware cleanup, CN push notifications fix (`use_freezer`, `phantom_procs`), ColorOS local OTA grey button fix, `ColorGoogle` Gemini desktop search, `ReZygisk`, `KriZygisk`, `Shizuku`, ARB checker.

## License

MIT, see `LICENSE`. The project is not affiliated with any phone manufacturer.
