<p align="center">
  <a href="README.md"><img src="https://img.shields.io/badge/Русский-1b1b29?style=flat-square" alt="Русский"></a>
  <a href="README.en.md"><img src="https://img.shields.io/badge/English-16a34a?style=flat-square" alt="English"></a>
  <a href="llms.txt"><img src="https://img.shields.io/badge/llms.txt-1b1b29?style=flat-square" alt="llms.txt"></a>
  <a href="llms-full.txt"><img src="https://img.shields.io/badge/llms--full.txt-1b1b29?style=flat-square" alt="llms-full.txt"></a>
</p>

<p align="center">
  <img src="assets/readme-banner.png" alt="Android CN-to-Global Toolkit: ColorOS 17, OriginOS 7, HyperOS, One UI" width="100%">
</p>

<p align="center"><strong>Universal Windows debloater and CN-to-Global Android tuner with restore points.</strong></p>
<p align="center">Core features run rootless via ADB. Includes Root Patch builder, ARB checker, CN Push Boost, and an integrated app catalog.</p>

<p align="center">
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/github/v/release/Faferer/Android-CN-To-Global-Toolkit?style=for-the-badge&logo=github&label=Release&labelColor=14141f&color=16a34a" alt="Release"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/badge/Download-ZIP-16a34a?style=for-the-badge&logo=github&logoColor=white&labelColor=14141f" alt="Download Latest"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Faferer/Android-CN-To-Global-Toolkit/ci.yml?branch=main&style=for-the-badge&logo=github&label=CI%20tests&labelColor=14141f&color=16a34a" alt="CI Tests"></a>
  <a href="docs/wiki/README.md"><img src="https://img.shields.io/badge/Wiki-start%20here-16a34a?style=for-the-badge&labelColor=14141f" alt="Beginner Wiki"></a>
</p>

<p align="center">
  <a href="docs/REQUIREMENTS.md"><img src="https://img.shields.io/badge/Windows-10%20%2F%2011-1b1b29?style=for-the-badge&logo=windows&logoColor=white&labelColor=14141f" alt="Windows 10 / 11"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-1b1b29?style=for-the-badge&labelColor=14141f" alt="MIT License"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/stargazers"><img src="https://img.shields.io/github/stars/Faferer/Android-CN-To-Global-Toolkit?style=for-the-badge&logo=github&label=Stars&labelColor=14141f&color=1b1b29" alt="GitHub Stars"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/issues/new/choose"><img src="https://img.shields.io/badge/Issues-open-1b1b29?style=for-the-badge&logo=github&logoColor=white&labelColor=14141f" alt="Open Issue"></a>
  <a href="https://boosty.to/faferer"><img src="https://img.shields.io/badge/Boosty-support-1b1b29?style=for-the-badge&logo=boosty&logoColor=white&labelColor=14141f" alt="Boosty"></a>
  <a href="#support"><img src="https://img.shields.io/badge/Donate-Crypto-1b1b29?style=for-the-badge&labelColor=14141f" alt="Support"></a>
</p>

> Supports **ColorOS, OxygenOS, Realme UI, HyperOS, MIUI, OriginOS, FuntouchOS, One UI, Pixel, and custom ROMs**. Formerly `OnePlus16-Toolkit`; old links redirect here automatically.

Launch directly with **`AndroidToolkit.exe`** (native icon, zero console flash, source in `tools\ToolkitLauncher.cs`) or `Start.cmd` / `toolkit.cmd`. Includes RU / EN UI, Dark and Light themes, and bundled [Medeo Sans & Medeo Mono](https://github.com/DNFDEVS/medeo-font) fonts (SIL OFL 1.1).

## Contents

- [First time here? 5-step start](#first-time-here-5-step-start)
- [Quick start without ZIP](#quick-start-without-zip)
- [Screenshots](#screenshots)
- [Capabilities](#capabilities)
- [Supported devices](#supported-devices)
- [Requirements and setup](#requirements-and-setup)
- [Wiki and guides](#wiki-and-guides)
- [CLI commands](#cli-commands)
- [Cleanup and rollback](#cleanup-and-rollback)
- [Notifications, battery, and community](#notifications-battery-and-community)
- [Tests and file tree](#tests-and-file-tree)
- [Support the project](#support)
- [Credits and license](#credits-and-license)

## First time here? 5-step start

You do not need to type commands: core actions run from GUI buttons, while `toolkit.cmd` remains available for scripting.

1. **Download:** open [Releases](https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest), **Assets**, and pick **`Android-CN-To-Global-Toolkit-*.zip`**. Ignore the green **Code** button and "Source code".
2. **Extract** into a folder without spaces or Cyrillic characters, e.g. `C:\Android-CN-To-Global-Toolkit`. No installer is needed.
3. **Phone:** Settings → About device → Version → tap "Version number" 7 times → Developer options → enable **USB debugging**. Connect USB, unlock the phone, and accept **Allow USB debugging → Always allow**.
4. **On PC:** run **`AndroidToolkit.exe`** (or **`Start.cmd`** if Windows blocks it). Accept downloading official ADB (~7 MB) on first launch. Click **Find → Analyze**, then **First-Time Setup Wizard**.
5. **Set up the new phone before signing in or migrating data**. Use the **Rollback** tab anytime to revert changes.

> [!TIP]
> **SmartScreen or antivirus flagging unsigned `AndroidToolkit.exe`?** Expected for an unsigned free open-source binary. Run `Start.cmd`, use `git clone`, or check [Antivirus and source run guide](docs/wiki/10-antivirus.md) (RU).

Release archives are built by GitHub Actions with `SHA256SUMS.txt` and build provenance:

```powershell
gh attestation verify Android-CN-To-Global-Toolkit-*.zip --repo Faferer/Android-CN-To-Global-Toolkit
Get-FileHash .\Android-CN-To-Global-Toolkit-*.zip -Algorithm SHA256
```

## Quick start without ZIP

Running from source avoids Mark-of-the-Web warnings on downloaded archives:

```powershell
git clone https://github.com/Faferer/Android-CN-To-Global-Toolkit.git
cd Android-CN-To-Global-Toolkit
.\Start.cmd
```

If PowerShell execution policy blocks local scripts:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Start.cmd
```

Update later with `git pull`.

## Screenshots

| Overview | Cleanup | Service (Dark) | Rollback |
|---|---|---|---|
| ![Overview](docs/screenshots/overview.png) | ![Cleanup](docs/screenshots/cleanup.png) | ![Service](docs/screenshots/dark-service.png) | ![Rollback](docs/screenshots/rollback.png) |

## Capabilities

**Rootless cleanup and globalization.** Disables or removes bloatware with critical-package protection and importable presets (`profiles\*.json`). A 5-step First-Time Setup Wizard guides new CN devices from snapshot to notifications, while an 11-item Globalization Checklist tracks applied tweaks. Smart Ad Cleaner (`smartads`) disables ad flags, ad SDKs, and marketing notification channels across ColorOS, HyperOS, OriginOS, MagicOS, and One UI without breaking app stores, browsers, or OTA updates.

**Notifications and battery.** Enables per-channel notifications and sounds via UI automation, filters apps across 14 category presets (`ru_all`, banks, messengers, gov, VPN), and provides **CN Push Boost** (`pushboost`: background/Doze whitelist for GMS without `CrossProfileTestApp`, disabling `phantom_procs` and `use_freezer`). Battery tools apply unrestricted/restricted profiles, monitor live background services, and surface unused apps (`unused` via `dumpsys usagestats`).

**App catalog, APK analyzer, and Shizuku.** Curated catalog with parallel search across F-Droid, IzzyOnDroid, and GitHub (GCam Hub, LSPosed modules, Morphe, VPN clients, Global Pack). Pre-install analyzer parses binary `AndroidManifest.xml`, SDK targets, cert SHA-256, and dangerous permissions. Installs `.apk`, `.apks`, `.apkm`, and `.xapk` bundles, and downloads/starts **Shizuku** over ADB without root.

**Migration, backups, display, and Root.** Transfers apps between phones (rootless APK/Split/OBB or rooted `/data/data` after dual `su` checks), runs incremental ADB media backups (`DCIM`, `Pictures`, `Documents`, `Download`), types from PC keyboard, toggles `0.5x` animations, max refresh rate from `dumpsys display`, and 1-click Wi-Fi ADB. Includes a `Root` tab with module builder, Overlay unmount, Qualcomm EFS backup, OnePlus ARB checker, `romwatch`, and multi-OEM unlock guides.

> [!WARNING]
> **This tool changes phone settings. Use at your own risk.** See `docs\DISCLAIMER.md` (RU) and back up important data before starting.

## Supported devices

| Device | Firmware | Status |
|---|---|---|
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | Verified: analysis, cleanup, globalization, notifications |
| Other OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | Family package lists, untested on specific model |
| vivo / iQOO | OriginOS 7 / FuntouchOS | Family package lists, untested on specific model |
| Xiaomi, Redmi, POCO | HyperOS 3, MIUI | Family package lists, untested on specific model |
| Samsung Galaxy | One UI | Untested on model |
| Any | LineageOS, crDroid, custom ROMs | Basic features, untested on model |
| Other Android | Any | Analysis, APK install, report |

Run `toolkit.cmd caps` to inspect actual root status, modules, Zygisk, SUSFS, and `settings` keys on the connected phone. Package lists live in `config\packages.csv`, `config\packages-xiaomi.csv`, and `config\packages-vivo.csv`.

## Requirements and setup

Windows 10 or 11, PowerShell 5.1, and USB debugging enabled. **ADB is not bundled in the ZIP**: the GUI offers to download official Google `platform-tools` (~7 MB) on first run; CLI users should provide `platform-tools\adb.exe` or `adb` in `PATH`. See `docs\REQUIREMENTS.md` (RU) for Xiaomi toggles and Android 17 notes.

## Wiki and guides

Full guide: `docs\HOWTO.md` (RU). [Beginner wiki (RU)](docs/wiki/README.md) includes [Start from zero](docs/wiki/00-start-here.md), [Glossary](docs/wiki/01-glossary-root-and-adb.md), [Local OTA](docs/wiki/02-local-ota-and-updates.md), [ColorOS 17 & ColorGoogle](docs/wiki/03-coloros-17-and-colorgogle.md), [Migration & Root](docs/wiki/04-migration-and-root-guide.md), [vivo OriginOS](docs/wiki/05-vivo-originos-guide.md), [Morphe](docs/wiki/06-morphe-youtube-reddit.md), [Plus Key & Circle](docs/wiki/07-pluskey-and-circle.md), [Troubleshooting](docs/wiki/08-troubleshooting.md), [CLI reference](docs/wiki/09-cli-reference.md), and [Antivirus / source run](docs/wiki/10-antivirus.md).

Camera recommendations: [docs/camera/README.md](docs/camera/README.md) and [docs/camera/links.md](docs/camera/links.md). ColorOS root/LSPosed mods: [docs/coloros-mods.md](docs/coloros-mods.md).

## CLI commands

```text
toolkit.cmd gui                         open the window
toolkit.cmd check                       phone and firmware details
toolkit.cmd scan                        analysis and snapshot in reports\
toolkit.cmd plan [-Tier 1,2]            show safe plan
toolkit.cmd debloat [-Apply] [-Yes]     apply plan
toolkit.cmd debloat -All -Apply         include manual entries
toolkit.cmd debloat -Remove -Apply      uninstall where allowed
toolkit.cmd debloat -NoFallback         disable fallback method
toolkit.cmd snapshot                    manual restore point
toolkit.cmd restore -All                restore everything from journal
toolkit.cmd restore -Factory            restore factory apps
toolkit.cmd restore -List               list restore points
toolkit.cmd restore -Point latest       roll back to latest point
toolkit.cmd restore -Settings           restore settings baseline only
toolkit.cmd caps [-Json]                root, modules, Zygisk, SUSFS, kernel, settings keys
toolkit.cmd share [-NoOpen]             Support ZIP + prefilled GitHub issue
toolkit.cmd modguard [-Action arm|check|recover|status] [-Module id]  root module guard
toolkit.cmd freeze com.example.app      disable package
toolkit.cmd unfreeze com.example.app    enable package
toolkit.cmd notify [-Package a,b]       enable notifications and channels
toolkit.cmd notify -All3rd              all third-party apps
toolkit.cmd notify -Mute -Package a     mute notifications
toolkit.cmd battery                     usage since last charge
toolkit.cmd battery -Apply -Package a   unrestricted battery mode
toolkit.cmd ads [-Apply] [-Remove]      ads and telemetry (ColorOS / Xiaomi)
toolkit.cmd autostart                   Xiaomi autostart screen
toolkit.cmd globalize [-Apply]          safe ColorOS globalization (rootless)
toolkit.cmd apkcheck                    disable CN APK installer check
toolkit.cmd nfc                         foreground NFC payment priority
toolkit.cmd edgelight [-Action status|enable|disable|backup|restore|restartui]  edge light
toolkit.cmd linkwin                     fix Link to Windows
toolkit.cmd roles                       set Google Phone / SMS / Chrome defaults
toolkit.cmd deeptesting [-Apply]        check/restore Deep Testing services
toolkit.cmd locale [-Package a -Lang ru-RU -Apply]  per-app language (Android 13+)
toolkit.cmd net [-Dns host] [-NoScan] [-Apply]      Private DNS and background scan
toolkit.cmd pair [-Address ip:port -Code 123456]    wireless ADB
toolkit.cmd perms [-Package a] [-Revoke -Apply]     dangerous permissions audit
toolkit.cmd post-ota [-Apply]                       post-OTA package check
toolkit.cmd apps [-Install id1,id2] [-RefreshPack]  app catalog & APK download
toolkit.cmd replace [-Id gboard,chrome] [-Apply]    replace CN with Global APKs
toolkit.cmd rootpatch [-Apply] [-Remove] [-Status]  Root patch builder (needs su)
toolkit.cmd reboot [-Soft | -Full]                  Soft Reboot or full reboot
toolkit.cmd search                      dot search (ColorOS)
toolkit.cmd power                       disable Breeno power button
toolkit.cmd circle                      Circle to Search
toolkit.cmd gms                         enable Google services
toolkit.cmd install                     install APKs from apks\
toolkit.cmd wear                        Huawei / Wear OS / OHealth
toolkit.cmd root                        temp-root compatibility
toolkit.cmd unlock                      bootloader unlock conditions
toolkit.cmd romwatch -Register          daily ROM update watch
toolkit.cmd report                      device summary report
toolkit.cmd support [-Package a]        diagnostics bundle for issue
toolkit.cmd analyze -Path app.apk       pre-install APK manifest & signature analyzer
toolkit.cmd mediabackup [-Out dir]      incremental DCIM/Documents backup
toolkit.cmd display -Action anim05|maxhz|feed_off|wifi_adb_on   0.5x, max Hz & Wi-Fi ADB
toolkit.cmd unlockprep                  unlock prep & ARB check
toolkit.cmd smartads [-Apply] [-MuteChannels] [-UiAuto]   smart OEM ad cleaner
toolkit.cmd shizuku [-Install] [-Start] install & start Shizuku over ADB
toolkit.cmd unused [-Days 30] [-All]    unused apps (Last Used)
toolkit.cmd pushboost [-Apply] [-GmsOnly] [-NoFreezer]  CN ColorOS Push Boost
```

Pass `-Serial <id>` when multiple phones are attached.

## Cleanup and rollback

The toolkit reads live package state (`/my_preload/del-app/`, owner profile, disabled packages, user-installed apps) and blocks critical defaults (launcher, SMS, dialer, browser, assistant, active keyboard, System UI, Settings, Telephony, Package Installer, GMS, and Xiaomi security/framework apps). Every operation verifies post-action state and saves a restore point plus third-party APK backups beforehand. See `docs\SAFETY.md` (RU).

## Notifications, battery, and community

Notification setup uses `am start`, `uiautomator`, and `dumpsys` with the phone unlocked (and Xiaomi's security USB debugging toggle enabled where required). Drop custom device profiles into `profiles\` and use `toolkit.cmd support` when filing issues in `.github\ISSUE_TEMPLATE\`.

## Tests and file tree

`tests\run-tests.ps1` validates cleanup, rollback, notifications, battery, firmware detection, and Android 17 checks against a simulated `adb`:

```powershell
powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1
```

```text
AndroidToolkit.exe   native GUI launcher (no console window)
Start.cmd            console GUI fallback launcher
toolkit.cmd          CLI launcher
toolkit.ps1          PowerShell entry point
config\              package lists, app presets, catalog, names
lib\                 logic and WinForms UI modules
tools\               ToolkitLauncher.cs, build scripts, romwatch, pack
fonts\               Medeo Sans and Medeo Mono (SIL OFL 1.1)
assets\              app.ico and README banner
profiles\            community device profiles
docs\                documentation, wiki, screenshots
tests\               automated tests with simulated adb
```

<a id="support"></a>

## Support the project

Free, open-source (MIT), built in spare time. Voluntary support helps fund test hardware and ROM verification.

<p align="center">
  <a href="https://boosty.to/faferer"><img src="https://img.shields.io/badge/Boosty-support_via_card-16a34a?style=for-the-badge&logo=boosty&logoColor=white&labelColor=14141f" alt="Boosty"></a>
  <a href="docs/DONATE.md"><img src="https://img.shields.io/badge/Details-DONATE.md-1b1b29?style=for-the-badge&labelColor=14141f" alt="DONATE.md"></a>
</p>

<details>
<summary><b>Crypto</b>: BTC, USDT (TRC-20), SOL</summary>

| Asset | Network | Address |
|:--|:--|:--|
| `BTC` | Bitcoin (SegWit) | `bc1qwp2nrjm2354vv4j77n970jnut0xe4yv2xvdmlh` |
| `USDT` | TRON (TRC-20) | `TQM6xsNS9j8PGF7EkKpB4dKmKBRdoxaR5S` |
| `SOL` | Solana (SPL / USDC) | `57i7bVQH7mjeUepUGPMsPnTVnYaNaRZDLVyLS2hCDkP7` |

<sub>Verify the network before sending: TRC-20 and ERC-20 are incompatible. Details: <a href="docs/DONATE.md">docs/DONATE.md</a>.</sub>
</details>

## Credits and license

- [Denis (@SteelFr0st)](https://github.com/SteelFr0st): `vivo OriginOS 7 / Android 17` support ([PR #2](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/2)), unified app presets and notification/battery filters ([PR #3](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/3)).
- [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer), [RemuruSama/OTA-Pulse](https://github.com/RemuruSama/OTA-Pulse), [komi-store/komi-store](https://github.com/komi-store/komi-store), [joeyandu/ColorGoogle](https://github.com/joeyandu/ColorGoogle), [PerformanC/ReZygisk](https://github.com/PerformanC/ReZygisk), [krilikd-factory/KriZygisk](https://github.com/krilikd-factory/KriZygisk), [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak).
- [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool).

> **Search & AI Reference:** [`llms.txt`](llms.txt) | [`llms-full.txt`](llms-full.txt) | [Beginner Wiki](docs/wiki/README.md)

MIT License, see [LICENSE](LICENSE). Not affiliated with any phone manufacturer.
