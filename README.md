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

Обратимый деблоатер и глобализатор CN-прошивок Android под Windows с точками восстановления (`ColorOS`, `OxygenOS`, `Realme UI`, `HyperOS`, `MIUI`, `OriginOS`, `FuntouchOS`, `One UI`, `Pixel`, кастомные ROM). Основной набор работает через ADB без root и без перепрошивки. Прежнее название `OnePlus16-Toolkit`, старые ссылки перенаправляются сюда автоматически.

Запуск в один клик через нативный лаунчер `AndroidToolkit.exe` (исходник в `tools\ToolkitLauncher.cs`, без консольного окна) или через `Start.cmd` / `toolkit.cmd`. Интерфейс на русском и английском, светлая и тёмная темы, шрифты [Medeo Sans и Medeo Mono](https://github.com/DNFDEVS/medeo-font) (SIL OFL 1.1).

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

## Быстрый старт и требования

Нужны Windows 10 или 11, PowerShell 5.1 и отладка по USB. Вписывать код не нужно: основные операции вынесены в кнопки окна.

1. **Скачайте архив:** откройте [Releases](https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest) → **Assets** → **`Android-CN-To-Global-Toolkit-*.zip`** (зелёная кнопка Code и архивы Source code не нужны).
2. **Распакуйте** в папку без кириллицы и пробелов, например `C:\Android-CN-To-Global-Toolkit`. Программа работает портативно без установки и записи в реестр.
3. **Подготовьте телефон:** Настройки → Об устройстве → Версия → 7 нажатий на «Номер версии» → Для разработчиков → включите **«Отладка по USB»** (на Xiaomi также нужны тумблеры настроек безопасности и установки через USB, см. `docs\REQUIREMENTS.md`). Подключите кабель (режим «Передача файлов», на ColorOS 17 может называться **«USB-модем»**) и подтвердите запрос с галочкой «Всегда разрешать».
4. **Запустите на ПК:** откройте **`AndroidToolkit.exe`** (или `Start.cmd`). В ZIP нет `platform-tools`, поэтому при первом запуске окно само предложит скачать официальный Google ADB (~7 МБ) в папку `platform-tools\`. Для CLI без GUI `adb.exe` нужно положить вручную или добавить в `PATH`.
5. **Настройка:** нажмите **«Найти» → «Анализировать» → «С чего начать (мастер)»**. Новый телефон лучше очищать и глобализовать до входа в аккаунты и переноса данных.

Если Windows SmartScreen ругается на неподписанный `AndroidToolkit.exe`, запустите `Start.cmd` или клонируйте репозиторий через Git (`git clone` не ставит метку Mark-of-the-Web):

```powershell
git clone https://github.com/Faferer/Android-CN-To-Global-Toolkit.git
cd Android-CN-To-Global-Toolkit
.\Start.cmd
```

При запрете локальных скриптов: `Set-ExecutionPolicy -Scope Process Bypass; .\Start.cmd`. Подробности о SmartScreen и проверке релизов описаны в **[Антивирус и запуск без ZIP](docs/wiki/10-antivirus.md)**, контрольные суммы и подпись проверяются через `gh attestation verify Android-CN-To-Global-Toolkit-*.zip --repo Faferer/Android-CN-To-Global-Toolkit` и `Get-FileHash`.

## Что умеет тулкит

**Очистка и пресеты.** Отключает и удаляет предустановленный софт, защищая активную клавиатуру, роли по умолчанию (рабочий стол, SMS, звонки, браузер, ассистент), System UI, GMS и критичные сервисы Xiaomi. Поддерживается экспорт и импорт своих пресетов (`profiles\*.json`).

**Уведомления, Пуш-буст и батарея.** Настройка уведомлений и звука по каналам через штатные экраны Android (`am start` + `uiautomator`) с проверкой по `dumpsys`. Есть фильтры по 14 группам программ (`ru_all`, Банки РФ, Мессенджеры, Госуслуги, VPN), фильтр по статусу («Разрешено / Запрещено»), **CN Пуш-буст** (`pushboost`: белый список GMS/Doze без `CrossProfileTestApp`, отключение `phantom_procs` и `use_freezer`), аудит неиспользуемых приложений (`unused`), живые фоновые процессы и профили батареи.

**Глобализация и антиреклама.** Чеклист из 12 твиков глобализации, умная рекламорезка `smartads` (отключает рекламные флаги, ad-SDK и маркетинговые каналы уведомлений на ColorOS, HyperOS, OriginOS, MagicOS и One UI, оставляя Магазин и Браузер), переназначение ролей на Google, приоритет NFC-оплаты (Mir Pay / SberPay / T-Pay), анимации `0.5x`, повышенная герцовка экрана по `dumpsys display` и Wi-Fi ADB TCP/5555 в один клик.

**Каталог, APK, перенос и Root.** Каталог из 64+ программ с живым поиском по F-Droid, IzzyOnDroid и GitHub (GCam Hub, LSPosed-модули, Morphe, Morphe Desktop `.jar`, VPN), анализатор бинарного `AndroidManifest.xml` и подписи SHA-256 перед установкой, поддержка `.apk` / `.apks` / `.apkm` / `.xapk` с обходом `Streamed Install`, запуск **Shizuku** по ADB без root, перенос со старого телефона (rootless APK/Split/OBB или `/data/data` при `su`), инкрементальный бэкап `DCIM/Pictures/Documents/Download` и вкладка `Root` (конструктор модуля, Overlay, Qualcomm EFS, ARB-чекер OnePlus, `romwatch`).

> [!WARNING]
> **Программа меняет системные настройки и состояние пакетов. Используйте её на свой страх и риск.** Подробности в `docs\DISCLAIMER.md`. Перед работой сделайте резервную копию важных данных.

## Как устроена очистка и откат

Тулкит читает реальное состояние устройства: какие пакеты стоят в профиле владельца (`user 0`), что лежит в `/my_preload/del-app/`, какие приложения системные и какие отключены. Установленные пользователем программы в пакетный план очистки никогда не попадают.

В списках есть признак `recommend`:
- **Рекомендованные (`recommend = 1`):** можно безопасно отключать пачкой.
- **Ручные (`recommend = 0`):** убираются только осознанно по одному (клавиатуры, Alipay, WeChat, UnionPay, будильник, калькулятор, погода, галерея).

Перед любыми правками создаётся точка восстановления (статус пакетов, `settings`, `appops`, белый список батареи), а перед удалением стороннего приложения сохраняется копия APK. Если копия не сохранилась, программа не удаляет пакет. После применения список пакетов перечитывается заново: откат выполняется кнопками на вкладке **«Откат»** или командами `restore -Point latest`, `restore -All` и `restore -Factory` (разрешения уведомлений на некоторых прошивках программа перечисляет для ручной проверки). Подробности в `docs\SAFETY.md`.

На **Android 17** некоторые защищённые системные пакеты (например, `com.heytap.market`, `com.opos.ads`, `com.oplus.pay`) прошивка не даёт отключить по ADB без root и возвращает `new state: default`. Программа помечает их как пропущенные защитой прошивки, это нормальное ограничение Android без root.

## Уведомления, батарея и герцовка

ColorOS, HyperOS и OriginOS режут фон и пуши отдельно от стандартного разрешения Android. Во время настройки на вкладке **«Уведомления»** экран телефона должен быть разблокирован: тулкит сам открывает экран уведомлений нужного приложения, включает каналы и проверяет результат. Новичкам удобнее сразу выбрать слева готовый шаблон (**Мессенджеры**, **Банки РФ**, **Госуслуги**) и не трогать системные пакеты. То же касается вкладки **«Батарея»**: ограничивать фон стоит только сторонним программам через фильтр **«С расходом»** или шаблоны (системным UID-службам Android 17 не даёт менять фон без root).

В разделе **«Твики экрана и герцовки»** кнопка максимальной частоты задаёт потолок `peak_refresh_rate` из `dumpsys display` (на OnePlus 16 `PYB110` матрица отдаёт до 185 Гц, но ColorOS режет неигровые приложения своей таблицей). Чтобы разблокировать **165 / 185 Гц по приложениям без root** на OnePlus/ColorOS, в Каталоге и в самом окне «Твики экрана» есть прямая кнопка установки **[165 Armer](https://github.com/tryptz/Force165hz-Oneplus-15-NoRoot)** (использует системный binder `oplusscreenmode`).

## Что работает без root, а что с Temp-Root / Root

Чтобы не терять время на ограничения Android 17, граница устроена так:

- **Без root (обычный ADB):** русский язык системы уже есть в CN ColorOS из коробки; тулкит чистит лишние пакеты (кроме защищённых `state: default`), настраивает рекламорезку, пуши и фон **сторонних программ**, ставит **GCam** и любые APK, **Глобальные аналоги 1:1** для калькулятора/заметок/погоды/часов, **ColorGoogle** (`Search` на Gemini/Google до ребута) и **165 / 185 Гц** через `165 Armer` на ColorOS.
- **С Temp-Root (на совместимых ядрах, без анлока и аккаунта):** отключение защищённых `state: default` китайских сервисов/лент (`com.heytap.market`, `com.opos.ads`, `com.finshell.wallet` и др.) **навсегда после перезагрузки**, ограничение фона системных служб и сессионный Root-патч до ребута. Китайский текст без постоянного root остаётся в основном в журнале обновлений OTA или в тех китайских программах, где нет замены.
- **Только с постоянным Root (+ LSPosed):** постоянные системные overlay и модули через перезагрузку, переназначение поиска лаунчера напрямую в Chrome, LSPosed-модули (`LuckyTool`, `ColorOS Mod`, `Status C17`, `FCMFix`, `Color lyric`) и кастомные ROM. С одним Temp-Root такие модули и overlay после ребута отключаются.

## Поддерживаемые устройства

Программа сама определяет модель, прошивку и регион и выводит реальные ключи настроек подключённого телефона через `toolkit.cmd caps`.

| Устройство | Прошивка | Статус |
|---|---|---|
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | Проверено автором: анализ, очистка, глобализация, уведомления, пуш-буст |
| OnePlus EB2103 | OxygenOS / ColorOS | Калибровано и проверено |
| vivo / iQOO | OriginOS 7 / FuntouchOS | Проверено ([@SteelFr0st](https://github.com/SteelFr0st), PR #2, #3, #5): очистка, уведомления, AOD, пуш-буст, NFC и рекламорезка |
| Samsung Galaxy | One UI (включая 9.0) | Калибровано и проверено: SmartAds (AppCloud/Knox), уведомления, неиспользуемые, защита пакетов и APK |
| Другие OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | Списки пакетов и правила семейства; проверьте ключи через `toolkit.cmd caps` |
| Xiaomi, Redmi, POCO | HyperOS 3 / MIUI | Списки пакетов и правила семейства; проверьте ключи через `toolkit.cmd caps` |
| Любые | LineageOS, crDroid и кастомы | Базовые функции, перенос, `romwatch` и установка APK |
| Остальные Android | любая | Анализ, установка APK, бэкап медиа и отчёт |

Списки пакетов разделены по семействам (`config\packages.csv`, `config\packages-xiaomi.csv`, `config\packages-vivo.csv`), а китайские сторонние пакеты подставляются только на CN-прошивках.

## Вики, камеры и ColorOS-моды

Подробная справка лежит в `docs\HOWTO.md` и **[Вики для новичков](docs/wiki/README.md)**:
- **[С нуля: скачать, подключить и запустить](docs/wiki/00-start-here.md)** и **[Словарь (ADB, Shizuku, Root, ARB, Zygisk)](docs/wiki/01-glossary-root-and-adb.md)**
- **[Локальное OTA](docs/wiki/02-local-ota-and-updates.md)**, **[ColorOS 17 и ColorGoogle](docs/wiki/03-coloros-17-and-colorgogle.md)**, **[Plus Key и Circle to Search](docs/wiki/07-pluskey-and-circle.md)**
- **[Перенос данных и Root](docs/wiki/04-migration-and-root-guide.md)**, **[vivo OriginOS](docs/wiki/05-vivo-originos-guide.md)**, **[Morphe (YouTube и Reddit)](docs/wiki/06-morphe-youtube-reddit.md)**
- **[Если что-то сломалось](docs/wiki/08-troubleshooting.md)**, **[Справочник CLI](docs/wiki/09-cli-reference.md)**, **[Антивирус и запуск без ZIP](docs/wiki/10-antivirus.md)**

**Камеры (GCam / LMC / AGC / OpenCamera).** Отдельная подборка с конфигами лежит в [docs/camera/README.md](docs/camera/README.md) и [docs/camera/links.md](docs/camera/links.md): для OnePlus/OPPO/realme обычно подходят LMC 8.4 R18 или AGC 9.6 / BSG 9.7 (сборка `aweme` для всех модулей; на OnePlus 16 как отправную точку берите конфиг от OnePlus 13/13R), для Samsung пакеты `_ruler`/`_scan3d`/`_samsung`, для MediaTek чаще выручают GCam Go, OpenCamera (RAW) или сток.

**ColorOS-моды (Root / LSPosed).** Разбор **LuckyTool**, **FCMFix**, **Status C17**, **Color lyric**, **ColorOS Globalizer**, **COUI-Kit** и **PUI Themed** вынесен в [docs/coloros-mods.md](docs/coloros-mods.md). Это root/LSPosed-моды для продвинутых пользователей: перед установкой обязательны понимание рисков и откат через Safe Mode.

## Команды CLI

```text
toolkit.cmd gui                         открыть окно
toolkit.cmd check                       сведения о телефоне и прошивке
toolkit.cmd caps [-Json]                root, модули, Zygisk, SUSFS, ядро, ключи settings
toolkit.cmd plan [-Tier 1,2]            показать безопасный план очистки
toolkit.cmd debloat [-Apply] [-Yes]     применить план
toolkit.cmd restore -Point latest       откат к последней точке
toolkit.cmd pushboost [-Apply]          CN ColorOS Пуш-буст (GMS + анти-заморозка)
toolkit.cmd smartads [-Apply]           умная рекламорезка (ColorOS/HyperOS/OriginOS/One UI)
```

<details>
<summary>Все остальные команды CLI, тесты и структура файлов</summary>

При подключении нескольких устройств добавляйте `-Serial <id>`.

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
toolkit.cmd autostart                   экран автозапуска Xiaomi / OriginOS
toolkit.cmd globalize [-Apply]          безопасная глобализация ColorOS / OriginOS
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

Тесты на имитации `adb` (без подключённого телефона): `powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1`. Для добавления поддержки своей модели положите JSON-профиль в `profiles\`, а шаблоны баг-репортов находятся в `.github\ISSUE_TEMPLATE\`.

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

Проект бесплатный с открытым кодом (**MIT**, [LICENSE](LICENSE)). Поддержка добровольная и помогает покупать тестовые устройства и проверять новые прошивки: [Boosty](https://boosty.to/faferer), подробности в [docs/DONATE.md](docs/DONATE.md).

<details>
<summary>Крипта: BTC, USDT (TRC-20), SOL</summary>

| Актив | Сеть | Адрес |
|:--|:--|:--|
| `BTC` | Bitcoin (SegWit) | `bc1qwp2nrjm2354vv4j77n970jnut0xe4yv2xvdmlh` |
| `USDT` | TRON (TRC-20) | `TQM6xsNS9j8PGF7EkKpB4dKmKBRdoxaR5S` |
| `SOL` | Solana (SPL / USDC) | `57i7bVQH7mjeUepUGPMsPnTVnYaNaRZDLVyLS2hCDkP7` |

<sub>Проверяйте сеть перед отправкой: TRC-20 и ERC-20 несовместимы.</sub>
</details>

- [Denis (@SteelFr0st)](https://github.com/SteelFr0st): поддержка `vivo OriginOS 7 / Android 17` ([PR #2](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/2)), шаблоны приложений и фильтры уведомлений/батареи ([PR #3](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/3)), расширение vivo/шаблонов ([PR #5](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/5)).
- Проекты, на которые опирается или которые скачивает по запросу тулкит: [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer), [RemuruSama/OTA-Pulse](https://github.com/RemuruSama/OTA-Pulse), [komi-store/komi-store](https://github.com/komi-store/komi-store), [joeyandu/ColorGoogle](https://github.com/joeyandu/ColorGoogle), [PerformanC/ReZygisk](https://github.com/PerformanC/ReZygisk), [krilikd-factory/KriZygisk](https://github.com/krilikd-factory/KriZygisk), [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak), [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool).

Справка для поиска и ИИ: [`llms.txt`](llms.txt) · [`llms-full.txt`](llms-full.txt) · Не связан с производителями смартфонов.
