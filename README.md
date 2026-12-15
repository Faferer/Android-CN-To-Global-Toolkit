<p align="center">
  <img src="assets/readme-banner.png" alt="Android CN-to-Global Toolkit: ColorOS 17, OriginOS 7, HyperOS, One UI" width="100%">
</p>

<p align="center">
  <strong>Русский</strong> · <a href="README.en.md">English</a> · <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest">Скачать релиз</a> · <a href="docs/wiki/README.md">Вики для новичков</a> · <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/issues/new/choose">Issues</a> · <a href="https://boosty.to/faferer">Boosty</a> · <a href="#support">Крипта</a>
</p>

<p align="center">
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/github/v/release/Faferer/Android-CN-To-Global-Toolkit?style=flat-square&label=release&labelColor=080d0b&color=16a34a" alt="Release"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Faferer/Android-CN-To-Global-Toolkit/ci.yml?branch=main&style=flat-square&label=ci%20tests&labelColor=080d0b&color=16a34a" alt="CI Tests"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/stargazers"><img src="https://img.shields.io/github/stars/Faferer/Android-CN-To-Global-Toolkit?style=flat-square&label=stars&labelColor=080d0b&color=0d1612" alt="GitHub Stars"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-0d1612?style=flat-square&labelColor=080d0b" alt="MIT License"></a>
</p>

Деблоатер и глобализатор CN-прошивок Android под Windows с точками восстановления (`ColorOS`, `OxygenOS`, `Realme UI`, `HyperOS`, `MIUI`, `OriginOS`, `FuntouchOS`, `One UI`, `Pixel` и кастомные ROM). Основной набор работает без root и перепрошивки. Прежнее название `OnePlus16-Toolkit`, старые ссылки автоматически ведут сюда.

Запуск в один клик через нативный лаунчер `AndroidToolkit.exe` (исходник в `tools\ToolkitLauncher.cs`, без консоли) или `Start.cmd` / `toolkit.cmd`. Интерфейс RU и EN, светлая и тёмная темы, шрифты [Medeo Sans и Medeo Mono](https://github.com/DNFDEVS/medeo-font) (SIL OFL 1.1).

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/overview.png" alt="Обзор"><br>
      <sub>Обзор и диагностика</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/dark-service.png" alt="Сервис (Dark)"><br>
      <sub>Сервис и глобализация (тёмная тема)</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/cleanup.png" alt="Очистка"><br>
      <sub>План очистки</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/rollback.png" alt="Откат"><br>
      <sub>Точки восстановления</sub>
    </td>
  </tr>
</table>

## Быстрый старт

Вписывать код никуда не нужно: основные действия вынесены в кнопки окна.

1. **Скачайте архив:** откройте [Releases](https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest) → **Assets** → **`Android-CN-To-Global-Toolkit-*.zip`** (зелёная кнопка Code и Source code не нужны).
2. **Распакуйте** в папку без кириллицы и пробелов, например `C:\Android-CN-To-Global-Toolkit`.
3. **Телефон:** Настройки → Об устройстве → Версия → 7 нажатий на «Номер версии» → Для разработчиков → включите **«Отладка по USB»**. Подключите кабель (режим «Передача файлов», на ColorOS 17 может называться **«USB-модем»**) и подтвердите отладку с галочкой «Всегда разрешать».
4. **На ПК:** запустите **`AndroidToolkit.exe`** (или `Start.cmd`), согласитесь скачать официальный Google `platform-tools` (~7 МБ), затем нажмите **«Найти» → «Анализировать» → «Мастер первого запуска»**.
5. **Новый телефон настраивайте до переноса данных** и входа в аккаунты. При сбое вкладка **«Откат»** вернёт исходное состояние.

Если Windows SmartScreen ругается на неподписанный `AndroidToolkit.exe`, запустите `Start.cmd` или клонируйте репозиторий (`git clone` не ставит метку Mark-of-the-Web):

```powershell
git clone https://github.com/Faferer/Android-CN-To-Global-Toolkit.git
cd Android-CN-To-Global-Toolkit
.\Start.cmd
```

При запрете локальных скриптов: `Set-ExecutionPolicy -Scope Process Bypass; .\Start.cmd`. Подробнее о SmartScreen и проверке релизов написано в **[Антивирус и запуск без ZIP](docs/wiki/10-antivirus.md)**, контрольные суммы проверяются через `gh attestation verify Android-CN-To-Global-Toolkit-*.zip --repo Faferer/Android-CN-To-Global-Toolkit` и `Get-FileHash`.

## Что умеет тулкит

**Очистка, пресеты и откат.** Отключает и убирает лишние предустановленные пакеты, защищая активную клавиатуру, роли по умолчанию (лаунчер, SMS, звонки, браузер), System UI, GMS и критичные службы Xiaomi. Перед каждой операцией сохраняется точка восстановления (`appops`, настройки, батарея, статус пакетов) и APK сторонних программ. Программа перечитывает список пакетов после применения и сверяет фактический результат; детали в `docs\SAFETY.md`.

**Уведомления, Пуш-буст и батарея.** На ColorOS и HyperOS тулкит открывает системный экран каждого приложения (`am start` + `uiautomator`), включает каналы/звук и перепроверяет через `dumpsys`. Есть фильтры по 14 категориям (`ru_all`, банки РФ, мессенджеры, Госуслуги, VPN), **CN Пуш-буст** (`pushboost`: фон и Doze для GMS без `CrossProfileTestApp`, отключение `phantom_procs` и `use_freezer`), аудит неиспользуемых программ (`unused`), живые фоновые сервисы и массовые профили батареи.

**Глобализация и рекламорезка.** Чеклист из 11 твиков глобализации, умная рекламорезка `smartads` (отключает рекламные флаги, ad-SDK и маркетинговые каналы уведомлений на ColorOS, HyperOS, OriginOS, MagicOS и One UI без удаления магазина и браузера), переназначение ролей на Google, NFC-приоритет (Mir Pay / SberPay), анимации `0.5x`, максимальная частота экрана из `dumpsys display` и Wi-Fi ADB в один клик.

**Каталог, APK, бэкап и Root.** Каталог из 64+ программ с поиском по F-Droid, IzzyOnDroid и GitHub (GCam Hub, LSPosed-модули, Morphe, VPN), анализатор бинарного `AndroidManifest.xml` и подписи SHA-256 перед установкой, поддержка `.apk` / `.apks` / `.apkm` / `.xapk`, запуск **Shizuku** без root, перенос программ между телефонами, инкрементальный бэкап `DCIM/Pictures/Documents/Download` и вкладка `Root` (конструктор модуля, Overlay, Qualcomm EFS, ARB-чекер OnePlus, `romwatch`).

> [!WARNING]
> **Программа меняет настройки телефона. Используйте её на свой страх и риск.** Подробности в `docs\DISCLAIMER.md`. Перед началом сделайте резервную копию важных данных.

## Поддерживаемые устройства

| Устройство | Прошивка | Статус |
|---|---|---|
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | Проверено: анализ, очистка, глобализация, уведомления |
| Другие OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | Списки пакетов семейства, на модели не запускалось |
| vivo / iQOO | OriginOS 7 / FuntouchOS | Списки пакетов семейства, на модели не запускалось |
| Xiaomi, Redmi, POCO | HyperOS 3, MIUI | Списки пакетов семейства, на модели не запускалось |
| Samsung Galaxy | One UI | Не проверялось на модели |
| Любые | LineageOS, crDroid и кастомы | Базовые функции, на модели не запускалось |
| Остальные Android | Любая | Анализ, установка APK и отчёт |

Реальные возможности подключённого телефона показывает `toolkit.cmd caps`. Базы лежат в `config\packages.csv`, `config\packages-xiaomi.csv` и `config\packages-vivo.csv`. Программы, установленные вручную, в пакетный план не попадают. Подробные требования и нюансы Xiaomi / Android 17 описаны в `docs\REQUIREMENTS.md`.

## Вики и документация

Полное руководство лежит в `docs\HOWTO.md`, а **[Вики для новичков](docs/wiki/README.md)** разбирает все сценарии по пунктам:

- [С нуля: скачать, подключить и запустить](docs/wiki/00-start-here.md) и [Словарь (ADB, Shizuku, Root, ARB, Zygisk)](docs/wiki/01-glossary-root-and-adb.md)
- [Локальное OTA](docs/wiki/02-local-ota-and-updates.md), [ColorOS 17 и ColorGoogle](docs/wiki/03-coloros-17-and-colorgogle.md), [Plus Key и Circle to Search](docs/wiki/07-pluskey-and-circle.md)
- [Перенос данных и Root](docs/wiki/04-migration-and-root-guide.md), [vivo OriginOS](docs/wiki/05-vivo-originos-guide.md), [Morphe (YouTube / Reddit)](docs/wiki/06-morphe-youtube-reddit.md)
- [Если что-то сломалось](docs/wiki/08-troubleshooting.md), [Справочник CLI](docs/wiki/09-cli-reference.md), [Антивирус и запуск без ZIP](docs/wiki/10-antivirus.md)
- Камеры ([гайд](docs/camera/README.md) и [ссылки по моделям](docs/camera/links.md)) и [root/LSPosed-моды для ColorOS](docs/coloros-mods.md)

## Команды CLI

```text
toolkit.cmd gui                         открыть окно
toolkit.cmd check                       сведения о телефоне и прошивке
toolkit.cmd caps [-Json]                root, модули, Zygisk, SUSFS, ядро, settings
toolkit.cmd plan [-Tier 1,2]            показать безопасный план очистки
toolkit.cmd debloat [-Apply] [-Yes]     применить план
toolkit.cmd restore -Point latest       откат к последней точке
toolkit.cmd pushboost [-Apply]          CN ColorOS Пуш-буст (GMS + анти-заморозка)
toolkit.cmd smartads [-Apply]           умная рекламорезка (ColorOS/HyperOS/OriginOS/One UI)
```

<details>
<summary>Все остальные команды CLI, тесты и структура файлов</summary>

При подключении нескольких телефонов добавляйте `-Serial <id>`.

```text
toolkit.cmd scan                        анализ и снимок в reports\
toolkit.cmd debloat -All -Apply         включая ручные позиции
toolkit.cmd debloat -Remove -Apply      удалять, где разрешено
toolkit.cmd debloat -NoFallback         без запасного способа
toolkit.cmd snapshot                    точка восстановления вручную
toolkit.cmd restore -All                вернуть всё по журналу
toolkit.cmd restore -Factory            вернуть заводские приложения
toolkit.cmd restore -List               список точек восстановления
toolkit.cmd restore -Settings           вернуть только настройки из журнала
toolkit.cmd share [-NoOpen]             Support ZIP + готовый issue на GitHub
toolkit.cmd modguard [-Action arm|check|recover|status] [-Module id]  сторож root-модулей
toolkit.cmd freeze / unfreeze <pkg>     отключить или включить пакет
toolkit.cmd notify [-Package a,b | -All3rd | -Mute]   уведомления и каналы
toolkit.cmd battery [-Apply -Package a] расход и режим «Без ограничений»
toolkit.cmd ads [-Apply] [-Remove]      реклама и телеметрия (ColorOS / Xiaomi)
toolkit.cmd autostart                   экран автозапуска Xiaomi
toolkit.cmd globalize [-Apply]          безопасная глобализация ColorOS
toolkit.cmd apkcheck                    отключить китайскую проверку APK
toolkit.cmd nfc                         приоритет NFC-оплаты (Mir Pay / SberPay)
toolkit.cmd edgelight [-Action status|enable|disable|backup|restore|restartui]
toolkit.cmd linkwin                     починить Link to Windows
toolkit.cmd roles                       Google Телефон / SMS / Chrome по умолчанию
toolkit.cmd deeptesting [-Apply]        проверить/вернуть службы Deep Testing
toolkit.cmd locale [-Package a -Lang ru-RU -Apply]  язык приложений (Android 13+)
toolkit.cmd net [-Dns host] [-NoScan] [-Apply]      Private DNS и фоновый поиск
toolkit.cmd pair [-Address ip:port -Code 123456]    беспроводной ADB
toolkit.cmd perms [-Package a] [-Revoke -Apply]     аудит опасных разрешений
toolkit.cmd post-ota [-Apply]                       проверка возврата пакетов после OTA
toolkit.cmd apps [-Install id1,id2] [-RefreshPack]  каталог и загрузка APK
toolkit.cmd replace [-Id gboard,chrome] [-Apply]    замена CN на Global APK
toolkit.cmd rootpatch [-Apply] [-Remove] [-Status]  сборка/прошивка Root-патча
toolkit.cmd reboot [-Soft | -Full]                  Soft Reboot или полный ребут
toolkit.cmd search / power / circle / gms / install / wear / root / unlock
toolkit.cmd romwatch -Register          ежедневная проверка новых ROM
toolkit.cmd analyze -Path app.apk       анализ прав, SDK и подписи APK
toolkit.cmd mediabackup [-Out dir]      инкрементальный бэкап DCIM/Documents
toolkit.cmd display -Action anim05|maxhz|feed_off|wifi_adb_on
toolkit.cmd unlockprep                  подготовка к разблокировке загрузчика и ARB
toolkit.cmd shizuku [-Install] [-Start] установка и запуск Shizuku по ADB
toolkit.cmd unused [-Days 30] [-All]    давно неиспользуемые приложения
toolkit.cmd support [-Package a]        диагностический бандл для issue
```

Тесты на имитации `adb` (без телефона): `powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1`. Для добавления поддержки своей прошивки положите профиль в `profiles\`, а шаблоны issue находятся в `.github\ISSUE_TEMPLATE\`.

```text
AndroidToolkit.exe   нативный GUI-лаунчер со своей иконкой (без консоли)
Start.cmd            запуск окна через консоль
toolkit.cmd / .ps1   CLI и точка входа PowerShell
config\              базы пакетов (packages*.csv), app-presets.json, catalog.json
lib\                 модули логики и WinForms-интерфейса
tools\               ToolkitLauncher.cs, build-launcher.ps1, romwatch.ps1, pack.ps1
fonts\               Medeo Sans и Medeo Mono (SIL OFL 1.1)
profiles\            профили устройств сообщества
docs\                документация, вики, скриншоты
tests\               тесты на имитации adb
```

</details>

<a id="support"></a>

## Поддержка, благодарности и лицензия

Проект бесплатный с открытым кодом (**MIT**, [LICENSE](LICENSE)). Поддержка добровольная, помогает покупать тестовые устройства и проверять прошивки: [Boosty](https://boosty.to/faferer), подробности в [docs/DONATE.md](docs/DONATE.md).

<details>
<summary>Крипта: BTC, USDT (TRC-20), SOL</summary>

| Актив | Сеть | Адрес |
|:--|:--|:--|
| `BTC` | Bitcoin (SegWit) | `bc1qwp2nrjm2354vv4j77n970jnut0xe4yv2xvdmlh` |
| `USDT` | TRON (TRC-20) | `TQM6xsNS9j8PGF7EkKpB4dKmKBRdoxaR5S` |
| `SOL` | Solana (SPL / USDC) | `57i7bVQH7mjeUepUGPMsPnTVnYaNaRZDLVyLS2hCDkP7` |

<sub>Проверяйте сеть перед отправкой: TRC-20 и ERC-20 несовместимы.</sub>
</details>

- [Denis (@SteelFr0st)](https://github.com/SteelFr0st): поддержка `vivo OriginOS 7 / Android 17` ([PR #2](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/2)), шаблоны приложений и фильтры уведомлений/батареи ([PR #3](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/3)).
- Проекты, на которые опирается или которые скачивает по запросу тулкит: [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer), [RemuruSama/OTA-Pulse](https://github.com/RemuruSama/OTA-Pulse), [komi-store/komi-store](https://github.com/komi-store/komi-store), [joeyandu/ColorGoogle](https://github.com/joeyandu/ColorGoogle), [PerformanC/ReZygisk](https://github.com/PerformanC/ReZygisk), [krilikd-factory/KriZygisk](https://github.com/krilikd-factory/KriZygisk), [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak), [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool).

Справка для поиска и ИИ: [`llms.txt`](llms.txt) · [`llms-full.txt`](llms-full.txt) · Не связан с производителями смартфонов.
