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

## Quick start and requirements

Requires Windows 10 or 11, PowerShell 5.1, and USB debugging. You do not need to write any code: all core actions have GUI buttons.

1. **Download:** open [Releases](https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest) → **Assets** → **`Android-CN-To-Global-Toolkit-*.zip`** (ignore the green Code button and Source code archives).
2. **Extract** into an ASCII path without spaces, e.g. `C:\Android-CN-To-Global-Toolkit`. No installer and no registry writes.
3. **Prepare phone:** Settings → About device → Version → tap "Version number" 7 times → Developer options → enable **USB debugging** (Xiaomi requires additional security toggles, see `docs\REQUIREMENTS.md`). Plug USB ("File transfer"; on ColorOS 17 it may be named **"USB modem"**) and tap **Always allow**.
4. **Launch on PC:** open **`AndroidToolkit.exe`** (or `Start.cmd`). `platform-tools` is not bundled in the ZIP, so on first GUI launch the app offers to download official Google ADB (~7 MB) into `platform-tools\`. CLI-only usage expects `adb.exe` on `PATH` or inside `platform-tools\`.
5. **Setup:** click **Find → Analyze → Start here (wizard)**. Set up a new phone before signing into accounts or transferring data.

If Windows SmartScreen warns about unsigned `AndroidToolkit.exe`, run `Start.cmd` or clone with Git (`git clone` does not attach Mark-of-the-Web):

```powershell
git clone https://github.com/Faferer/Android-CN-To-Global-Toolkit.git
cd Android-CN-To-Global-Toolkit
.\Start.cmd
```

If PowerShell blocks scripts: `Set-ExecutionPolicy -Scope Process Bypass; .\Start.cmd`. Verify release provenance with `gh attestation verify Android-CN-To-Global-Toolkit-*.zip --repo Faferer/Android-CN-To-Global-Toolkit` and `Get-FileHash`.

## Capabilities

**Cleanup and presets.** Disables or removes preinstalled bloatware while protecting the active keyboard, default roles (launcher, SMS, dialer, browser, assistant), System UI, GMS, and critical Xiaomi services. Supports exporting and importing custom presets (`profiles\*.json`).

**Notifications, Push Boost, and battery.** Configures channels and sound through stock Android screens (`am start` + `uiautomator`) and verifies state via `dumpsys`. Includes 14 category presets (`ru_all`, banks, messengers, gov, VPN), allowed/denied filters, **CN Push Boost** (`pushboost`: GMS/Doze whitelist without `CrossProfileTestApp`, disabling `phantom_procs` and `use_freezer`), unused-app audit (`unused`), live background services monitor, and battery profiles.

**Globalization and smart ad cleaner.** 12-item globalization checklist, `smartads` (disables ad flags, ad SDKs, and promotional notification channels on ColorOS, HyperOS, OriginOS, MagicOS, and One UI without removing the Store or Browser), Google default roles, NFC payment foreground priority, `0.5x` animations, `dumpsys display` refresh ceiling, and 1-click Wi-Fi ADB TCP/5555.

**App catalog, APK analyzer, migration, and Root.** 64+ curated apps plus parallel search across F-Droid, IzzyOnDroid, and GitHub (GCam Hub, LSPosed modules, Morphe, Morphe Desktop `.jar`, VPNs), binary `AndroidManifest.xml` and SHA-256 pre-install inspector, `.apk` / `.apks` / `.apkm` / `.xapk` install bypassing `Streamed Install`, rootless **Shizuku** launcher, device-to-device migration (rootless APK/Split/OBB or full `/data/data` with `su`), incremental ADB media backup, and the `Root` tab (module builder, Overlay unmount, Qualcomm EFS, OnePlus ARB checker, `romwatch`).

> [!WARNING]
> **This tool modifies system settings and package state. Use at your own risk.** Back up important data first (see `docs\DISCLAIMER.md`).

## How cleanup and rollback work

The toolkit inspects live device state: installed `user 0` packages, `/my_preload/del-app/`, system vs preloaded status, and disabled packages. User-installed apps never enter bulk cleanup plans.

Package lists mark items with `recommend`:
- **Recommended (`recommend = 1`):** safe for batch disable/removal.
- **Manual (`recommend = 0`):** handle intentionally one by one (keyboards, Alipay, WeChat, UnionPay, alarm, calculator, weather, gallery).

Before any change, a restore point captures package states, `settings`, `appops`, and battery whitelist; third-party APKs are backed up before removal (or skipped/disabled instead of removed if backup fails). Roll back anytime via the **Rollback** tab or `restore -Point latest`, `restore -All`, and `restore -Factory`. See `docs\SAFETY.md`.

On **Android 17**, protected OEM packages (such as `com.heytap.market`, `com.opos.ads`, `com.oplus.pay`) cannot be disabled over rootless ADB and return `new state: default`. The toolkit treats this cleanly as firmware-protected rather than a broken connection.

## Notifications, battery, and refresh rate

ColorOS, HyperOS, and OriginOS throttle background apps and push alerts outside standard Android permissions. Keep the phone unlocked during **Notifications** tuning so UI automation can flip channel toggles. Beginners should pick a category preset on the left (e.g. **Messengers**, **Banks**) rather than bulk-toggling system packages. On **Battery**, restrict only user-facing apps via **With usage** or presets rather than system UID packages.

In **Display tweaks**, max refresh rate sets `peak_refresh_rate` up to `dumpsys display` (e.g. OnePlus 16 `PYB110` panels expose 185 Hz modes, though ColorOS caps non-game apps in its internal table). To unlock **per-app 165 / 185 Hz without root** on OnePlus / ColorOS, both Display Tweaks and the App Catalog include **[165 Armer](https://github.com/tryptz/Force165hz-Oneplus-15-NoRoot)** (calls the `oplusscreenmode` vendor binder).

## Rootless vs Temp-Root vs Permanent Root

To set clear expectations on Android 17 CN ROMs:

- **Rootless (ADB):** system UI languages (including Russian) are already built into CN ColorOS out of the box; rootless ADB handles bloat cleanup (except OEM-protected `state: default` apps), SmartAds, notifications/battery tuning for **user apps**, **GCam** and APK installs, **1:1 Global stock replacements** (Calculator, Notes, Weather, Clock), **ColorGoogle** (`Search` → Gemini/Google until reboot), and per-app **165 / 185 Hz** via `165 Armer`.
- **Temp-Root (on supported kernels, no unlock or account needed):** permanently disables OEM-protected `state: default` CN services/feeds (`com.heytap.market`, `com.opos.ads`, `com.finshell.wallet`, etc.) across reboots, enables deeper background limits, and mounts session-only Root-patch overlays until reboot. Leftover Chinese text stays mainly in OTA changelogs or untranslated third-party/remaining CN apps.
- **Permanent Root (+ LSPosed) only:** persistent overlays across reboots, redirecting launcher Search directly to Chrome, LSPosed modules (`LuckyTool`, `ColorOS Mod`, `Status C17`, `FCMFix`), and Custom ROMs.

## Supported devices

The tool detects model, firmware family, and region automatically; run `toolkit.cmd caps` to inspect exact keys exposed on your phone.

| Device | Firmware | Status |
|---|---|---|
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | Verified by author: analysis, cleanup, globalization, notifications, push boost |
| OnePlus EB2103 | OxygenOS / ColorOS | Calibrated and verified |
| vivo / iQOO | OriginOS 7 / FuntouchOS | Verified ([@SteelFr0st](https://github.com/SteelFr0st), PR #2, #3, #5): cleanup, notifications, AOD, push boost, NFC, SmartAds |
| Samsung Galaxy | One UI (including 9.0) | Calibrated and verified: SmartAds (AppCloud/Knox), notifications, unused audit, package protections, APK install |
| Other OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | Family package lists and rules; verify exposed keys with `toolkit.cmd caps` |
| Xiaomi, Redmi, POCO | HyperOS 3 / MIUI | Family package lists and rules; verify exposed keys with `toolkit.cmd caps` |
| Any | LineageOS, crDroid, custom ROMs | Core tools, migration, `romwatch`, APK install |
| Other Android | Any | Analysis, APK install, media backup, report |

Package databases are split by family (`config\packages.csv`, `config\packages-xiaomi.csv`, `config\packages-vivo.csv`); CN-only bloat applies solely to CN ROMs.

## Wiki, cameras, and ColorOS mods

Full documentation (in Russian): `docs\HOWTO.md`, [Beginner Wiki](docs/wiki/README.md), [Cameras (GCam / LMC / AGC / OpenCamera)](docs/camera/README.md) ([device links](docs/camera/links.md)), and [ColorOS Root / LSPosed mods](docs/coloros-mods.md) (LuckyTool, FCMFix, Status C17, Color lyric, ColorOS Globalizer, COUI-Kit, PUI Themed — root/LSPosed only, not for beginners).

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

Simulated-`adb` test suite: `powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1`. Contribute device JSON profiles under `profiles\`.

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

- [Denis (@SteelFr0st)](https://github.com/SteelFr0st): `vivo OriginOS 7 / Android 17` support ([PR #2](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/2)), app presets and notification/battery filters ([PR #3](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/3)), vivo/preset expansion ([PR #5](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/5)).
- Referenced / on-demand tools: [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer), [RemuruSama/OTA-Pulse](https://github.com/RemuruSama/OTA-Pulse), [komi-store/komi-store](https://github.com/komi-store/komi-store), [joeyandu/ColorGoogle](https://github.com/joeyandu/ColorGoogle), [PerformanC/ReZygisk](https://github.com/PerformanC/ReZygisk), [krilikd-factory/KriZygisk](https://github.com/krilikd-factory/KriZygisk), [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak), [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool).

Search & AI docs: [`llms.txt`](llms.txt) · [`llms-full.txt`](llms-full.txt) · Not affiliated with any phone manufacturer.
