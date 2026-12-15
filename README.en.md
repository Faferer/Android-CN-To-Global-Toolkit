<p align="center">
  <img src="assets/readme-banner.png" alt="Android CN-to-Global Toolkit: ColorOS 17, OriginOS 7, HyperOS, One UI" width="100%">
</p>

<p align="center">
  <a href="README.md">Русский</a> · <strong>English</strong> · <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest">Download</a> · <a href="docs/wiki/README.md">Wiki (RU)</a> · <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/issues/new/choose">Issues</a> · <a href="https://boosty.to/faferer">Boosty</a> · <a href="#support">Crypto</a>
</p>

<p align="center">
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/github/v/release/Faferer/Android-CN-To-Global-Toolkit?style=flat-square&label=release&labelColor=080d0b&color=16a34a" alt="Release"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Faferer/Android-CN-To-Global-Toolkit/ci.yml?branch=main&style=flat-square&label=ci%20tests&labelColor=080d0b&color=16a34a" alt="CI Tests"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/stargazers"><img src="https://img.shields.io/github/stars/Faferer/Android-CN-To-Global-Toolkit?style=flat-square&label=stars&labelColor=080d0b&color=0d1612" alt="GitHub Stars"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-0d1612?style=flat-square&labelColor=080d0b" alt="MIT License"></a>
</p>

Reversible Windows debloater and CN-to-Global Android tuner with restore points (`ColorOS`, `OxygenOS`, `Realme UI`, `HyperOS`, `MIUI`, `OriginOS`, `FuntouchOS`, `One UI`, `Pixel`, and custom ROMs). Core features work over ADB without root or flashing. Formerly `OnePlus16-Toolkit`; old URLs redirect here automatically.

One-click launch via `AndroidToolkit.exe` (source in `tools\ToolkitLauncher.cs`, no console window) or `Start.cmd` / `toolkit.cmd`. Includes RU and EN UI, Light and Dark themes, and bundled [Medeo Sans & Medeo Mono](https://github.com/DNFDEVS/medeo-font) fonts (SIL OFL 1.1).

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/overview.png" alt="Overview"><br>
      <sub>Overview and diagnostics</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/dark-service.png" alt="Service (Dark)"><br>
      <sub>Service and globalization (Dark theme)</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/cleanup.png" alt="Cleanup"><br>
      <sub>Cleanup plan</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/rollback.png" alt="Rollback"><br>
      <sub>Restore points</sub>
    </td>
  </tr>
</table>

## Quick start

Everything core runs from GUI buttons.

1. **Download:** open [Releases](https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest) → **Assets** → **`Android-CN-To-Global-Toolkit-*.zip`** (ignore the green Code button).
2. **Extract** into a clean ASCII path like `C:\Android-CN-To-Global-Toolkit`.
3. **Phone:** Settings → About device → Version → tap "Version number" 7 times → Developer options → enable **USB debugging**. Connect USB ("File transfer"; on ColorOS 17 it may be named **"USB modem"**) and accept **Always allow**.
4. **On PC:** run **`AndroidToolkit.exe`** (or `Start.cmd`), accept downloading official `platform-tools` (~7 MB), then click **Find → Analyze → First-Time Setup Wizard**.
5. **Configure a fresh phone before signing in or migrating data**. Use **Rollback** anytime to revert changes.

If SmartScreen flags unsigned `AndroidToolkit.exe`, use `Start.cmd` or `git clone` (`git clone` avoids Mark-of-the-Web):

```powershell
git clone https://github.com/Faferer/Android-CN-To-Global-Toolkit.git
cd Android-CN-To-Global-Toolkit
.\Start.cmd
```

If PowerShell blocks local scripts: `Set-ExecutionPolicy -Scope Process Bypass; .\Start.cmd`. Verify release provenance with `gh attestation verify Android-CN-To-Global-Toolkit-*.zip --repo Faferer/Android-CN-To-Global-Toolkit`.

## Capabilities

**Cleanup, presets, and rollback.** Disables or uninstalls bloatware while protecting the active keyboard, default roles (launcher, SMS, dialer, browser), System UI, GMS, and critical Xiaomi packages. Saves a restore point (`appops`, settings, battery whitelist, package states) and backs up third-party APKs before removal, then verifies post-action state.

**Notifications, Push Boost, and battery.** Opens app notification screens via `am start` + `uiautomator`, toggles channels/sound, and verifies via `dumpsys`. Includes 14 app category presets (`ru_all`, banks, messengers, gov, VPN), **CN Push Boost** (`pushboost`: GMS background/Doze whitelist without `CrossProfileTestApp`, disabling `phantom_procs` and `use_freezer`), unused-app audit (`unused`), live background services monitor, and batch battery profiles.

**Globalization and smart ad cleaner.** 11-item globalization checklist, `smartads` (disables ad flags, ad SDKs, and marketing notification channels on ColorOS, HyperOS, OriginOS, MagicOS, and One UI without breaking Store or Browser), Google default roles, foreground NFC priority, `0.5x` animations, panel max refresh rate from `dumpsys display`, and 1-click Wi-Fi ADB.

**App catalog, APK analyzer, backup, and Root.** 64+ curated apps plus parallel search across F-Droid, IzzyOnDroid, and GitHub, binary `AndroidManifest.xml` / SHA-256 pre-install analyzer, `.apk` / `.apks` / `.apkm` / `.xapk` bundle install, rootless **Shizuku** launcher, phone-to-phone app migration, incremental ADB media backups, and a `Root` tab (module builder, Overlay unmount, Qualcomm EFS, OnePlus ARB checker, `romwatch`).

> [!WARNING]
> **This tool modifies phone settings. Use at your own risk.** Back up important data first (see `docs\DISCLAIMER.md`).

## Supported devices

| Device | Firmware | Status |
|---|---|---|
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | Verified: analysis, cleanup, globalization, notifications |
| Other OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | Family package lists, untested on model |
| vivo / iQOO | OriginOS 7 / FuntouchOS | Family package lists, untested on model |
| Xiaomi, Redmi, POCO | HyperOS 3, MIUI | Family package lists, untested on model |
| Samsung Galaxy | One UI | Untested on model |
| Any | LineageOS, crDroid, custom ROMs | Basic features, untested on model |
| Other Android | Any | Analysis, APK install, report |

Run `toolkit.cmd caps` to inspect actual device capabilities. Package databases live in `config\packages*.csv`; user-installed apps never enter bulk cleanup plans.

## Wiki and documentation

Full docs in Russian: `docs\HOWTO.md`, [Beginner Wiki](docs/wiki/README.md), [Cameras](docs/camera/README.md), and [ColorOS Root/LSPosed mods](docs/coloros-mods.md).

## CLI commands

```text
toolkit.cmd gui                         open the window
toolkit.cmd check                       phone and firmware details
toolkit.cmd caps [-Json]                root, modules, Zygisk, SUSFS, kernel, settings keys
toolkit.cmd plan [-Tier 1,2]            show safe cleanup plan
toolkit.cmd debloat [-Apply] [-Yes]     apply cleanup plan
toolkit.cmd restore -Point latest       roll back to latest restore point
toolkit.cmd pushboost [-Apply]          CN ColorOS Push Boost (GMS + unfreeze)
toolkit.cmd smartads [-Apply]           smart OEM ad cleaner
```

<details>
<summary>Full CLI reference, automated tests, and file tree</summary>

Use `-Serial <id>` when multiple devices are connected.

```text
toolkit.cmd scan / snapshot / restore -All|-Factory|-List|-Settings
toolkit.cmd share [-NoOpen] / support [-Package a]
toolkit.cmd modguard [-Action arm|check|recover|status] [-Module id]
toolkit.cmd freeze / unfreeze <pkg>
toolkit.cmd notify [-Package a,b | -All3rd | -Mute]
toolkit.cmd battery [-Apply -Package a]
toolkit.cmd ads / autostart / globalize / apkcheck / nfc / edgelight / linkwin / roles
toolkit.cmd deeptesting / locale / net / pair / perms / post-ota / apps / replace
toolkit.cmd rootpatch / reboot / search / power / circle / gms / install / wear / root / unlock
toolkit.cmd romwatch -Register / analyze -Path app.apk / mediabackup [-Out dir]
toolkit.cmd display -Action anim05|maxhz|feed_off|wifi_adb_on / unlockprep / shizuku / unused
```

Simulated-`adb` test suite: `powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1`.

```text
AndroidToolkit.exe   native GUI launcher (no console window)
Start.cmd / toolkit.cmd / toolkit.ps1   launchers and entry point
config\              package CSVs, presets, catalog, names
lib\                 logic and WinForms UI modules
tools\               ToolkitLauncher.cs, build scripts, romwatch, pack
fonts\               Medeo Sans and Medeo Mono (SIL OFL 1.1)
profiles\            community device profiles
docs\                documentation, wiki, screenshots
tests\               automated tests with simulated adb
```

</details>

<a id="support"></a>

## Support, credits, and license

Free and open-source (**MIT**, [LICENSE](LICENSE)). Voluntary support helps fund test hardware: [Boosty](https://boosty.to/faferer), details in [docs/DONATE.md](docs/DONATE.md).

<details>
<summary>Crypto: BTC, USDT (TRC-20), SOL</summary>

| Asset | Network | Address |
|:--|:--|:--|
| `BTC` | Bitcoin (SegWit) | `bc1qwp2nrjm2354vv4j77n970jnut0xe4yv2xvdmlh` |
| `USDT` | TRON (TRC-20) | `TQM6xsNS9j8PGF7EkKpB4dKmKBRdoxaR5S` |
| `SOL` | Solana (SPL / USDC) | `57i7bVQH7mjeUepUGPMsPnTVnYaNaRZDLVyLS2hCDkP7` |

<sub>Verify the network before sending: TRC-20 and ERC-20 are incompatible.</sub>
</details>

- [Denis (@SteelFr0st)](https://github.com/SteelFr0st): `vivo OriginOS 7 / Android 17` support ([PR #2](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/2)), unified presets and notification/battery filters ([PR #3](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/3)).
- Referenced / on-demand tools: [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer), [RemuruSama/OTA-Pulse](https://github.com/RemuruSama/OTA-Pulse), [komi-store/komi-store](https://github.com/komi-store/komi-store), [joeyandu/ColorGoogle](https://github.com/joeyandu/ColorGoogle), [PerformanC/ReZygisk](https://github.com/PerformanC/ReZygisk), [krilikd-factory/KriZygisk](https://github.com/krilikd-factory/KriZygisk), [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak), [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool).

Search & AI docs: [`llms.txt`](llms.txt) · [`llms-full.txt`](llms-full.txt) · Not affiliated with any phone manufacturer.
