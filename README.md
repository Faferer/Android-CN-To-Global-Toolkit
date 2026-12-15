<p align="center">
  <a href="README.md"><img src="https://img.shields.io/badge/Русский-16a34a?style=flat-square" alt="Русский"></a>
  <a href="README.en.md"><img src="https://img.shields.io/badge/English-1b1b29?style=flat-square" alt="English"></a>
  <a href="llms.txt"><img src="https://img.shields.io/badge/llms.txt-1b1b29?style=flat-square" alt="llms.txt"></a>
  <a href="llms-full.txt"><img src="https://img.shields.io/badge/llms--full.txt-1b1b29?style=flat-square" alt="llms-full.txt"></a>
</p>

<p align="center">
  <img src="assets/readme-banner.png" alt="Android CN-to-Global Toolkit: ColorOS 17, OriginOS 7, HyperOS, One UI" width="100%">
</p>

<p align="center"><strong>Универсальный деблоатер и глобализатор CN-прошивок Android под Windows с точками восстановления.</strong></p>
<p align="center">Основной набор работает без root и перепрошивки. В комплекте конструктор Root-патча, ARB-чекер, Пуш-буст и каталог приложений.</p>

<p align="center">
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/github/v/release/Faferer/Android-CN-To-Global-Toolkit?style=for-the-badge&logo=github&label=Release&labelColor=14141f&color=16a34a" alt="Release"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/badge/Download-ZIP-16a34a?style=for-the-badge&logo=github&logoColor=white&labelColor=14141f" alt="Скачать релиз"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Faferer/Android-CN-To-Global-Toolkit/ci.yml?branch=main&style=for-the-badge&logo=github&label=CI%20tests&labelColor=14141f&color=16a34a" alt="CI Tests"></a>
  <a href="docs/wiki/README.md"><img src="https://img.shields.io/badge/Wiki-с%20нуля-16a34a?style=for-the-badge&labelColor=14141f" alt="Вики для новичков"></a>
</p>

<p align="center">
  <a href="docs/REQUIREMENTS.md"><img src="https://img.shields.io/badge/Windows-10%20%2F%2011-1b1b29?style=for-the-badge&logo=windows&logoColor=white&labelColor=14141f" alt="Windows 10 / 11"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-1b1b29?style=for-the-badge&labelColor=14141f" alt="MIT License"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/stargazers"><img src="https://img.shields.io/github/stars/Faferer/Android-CN-To-Global-Toolkit?style=for-the-badge&logo=github&label=Stars&labelColor=14141f&color=1b1b29" alt="GitHub Stars"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/issues/new/choose"><img src="https://img.shields.io/badge/Issues-open-1b1b29?style=for-the-badge&logo=github&logoColor=white&labelColor=14141f" alt="Сообщить о проблеме"></a>
  <a href="https://boosty.to/faferer"><img src="https://img.shields.io/badge/Boosty-поддержать-1b1b29?style=for-the-badge&logo=boosty&logoColor=white&labelColor=14141f" alt="Boosty"></a>
  <a href="#support"><img src="https://img.shields.io/badge/Donate-Crypto-1b1b29?style=for-the-badge&labelColor=14141f" alt="Крипта и донат"></a>
</p>

> Поддерживает **ColorOS, OxygenOS, Realme UI, HyperOS, MIUI, OriginOS, FuntouchOS, One UI, Pixel и кастомные ROM**. Прежнее название `OnePlus16-Toolkit`, старые ссылки автоматически ведут сюда.

Запускается в один клик через нативный лаунчер **`AndroidToolkit.exe`** (со своей иконкой и без окна консоли, исходник в `tools\ToolkitLauncher.cs`) или через `Start.cmd` / `toolkit.cmd`. Интерфейс доступен на русском и английском, в светлой и тёмной темах, со шрифтами [Medeo Sans и Medeo Mono](https://github.com/DNFDEVS/medeo-font) (SIL OFL 1.1).

## Содержание

- [Первый раз здесь? Старт за 5 шагов](#первый-раз-здесь-старт-за-5-шагов)
- [Быстрый старт без ZIP](#быстрый-старт-без-zip)
- [Скриншоты](#скриншоты)
- [Что умеет программа](#что-умеет-программа)
- [Поддерживаемые устройства](#поддерживаемые-устройства)
- [Требования и пошаговая инструкция](#требования-и-пошаговая-инструкция)
- [Вики и дополнительные гайды](#вики-и-дополнительные-гайды)
- [Команды CLI](#команды-cli)
- [Как устроена очистка и откат](#как-устроена-очистка-и-откат)
- [Уведомления, батарея и сообщество](#уведомления-батарея-и-сообщество)
- [Тесты и структура файлов](#тесты-и-структура-файлов)
- [Поддержать проект](#support)
- [Благодарности и лицензия](#благодарности-и-лицензия)

## Первый раз здесь? Старт за 5 шагов

Вписывать команды не нужно: основная работа идёт через кнопки в окне программы. CLI (`toolkit.cmd`) оставлен как запасной вариант для сценариев и автоматизации.

1. **Скачайте:** откройте [Releases](https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest), блок **Assets**, и выберите архив **`Android-CN-To-Global-Toolkit-*.zip`**. Зелёная кнопка **Code** и «Source code» не нужны.
2. **Распакуйте** архив в папку без кириллицы и пробелов, например `C:\Android-CN-To-Global-Toolkit`. Программа работает прямо из папки без установки.
3. **Подготовьте телефон:** Настройки → Об устройстве → Версия → 7 нажатий на «Номер версии» → Для разработчиков → включите **«Отладка по USB»**. Подключите кабель, разблокируйте экран и подтвердите запрос **«Разрешить отладку по USB» → «Всегда разрешать»**.
4. **Запустите на ПК:** откройте **`AndroidToolkit.exe`** (или **`Start.cmd`**, если Windows блокирует файл). При первом запуске согласитесь скачать официальный ADB (~7 МБ). В окне нажмите **«Найти» → «Анализировать»**, затем **«Мастер первого запуска»**.
5. **Настраивайте новый телефон до переноса данных**, а потом входите в аккаунты. При сбое вкладка **«Откат»** вернёт исходное состояние.

Подробный разбор с пояснениями лежит в **[Вики: С нуля](docs/wiki/00-start-here.md)**, незнакомые термины описаны в [словаре](docs/wiki/01-glossary-root-and-adb.md).

> [!TIP]
> **SmartScreen или антивирус ругается на неподписанный `AndroidToolkit.exe`?** Для бесплатного проекта без платного сертификата это нормальное поведение. Запустите `Start.cmd`, клонируйте репозиторий через `git clone` или посмотрите памятку: **[Антивирус и запуск без ZIP](docs/wiki/10-antivirus.md)**.

Релизные архивы собирает GitHub Actions вместе с файлом контрольных сумм `SHA256SUMS.txt`. Подлинность можно проверить локально:

```powershell
gh attestation verify Android-CN-To-Global-Toolkit-*.zip --repo Faferer/Android-CN-To-Global-Toolkit
Get-FileHash .\Android-CN-To-Global-Toolkit-*.zip -Algorithm SHA256
```

## Быстрый старт без ZIP

Если не хочется сталкиваться с предупреждениями SmartScreen, запустите тулкит из исходников. `git clone` не ставит метку Mark-of-the-Web, поэтому Windows не блокирует скрипты как скачанные из интернета.

```powershell
git clone https://github.com/Faferer/Android-CN-To-Global-Toolkit.git
cd Android-CN-To-Global-Toolkit
.\Start.cmd
```

Если PowerShell запрещает запуск скриптов в текущей политике:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Start.cmd
```

GUI открывается через `Start.cmd`, CLI работает через `toolkit.cmd`, а обновления подтягиваются командой `git pull`. Подробнее в [руководстве по запуску без ZIP](docs/wiki/10-antivirus.md).

## Скриншоты

| Обзор | Очистка | Сервис (Dark) | Откат |
|---|---|---|---|
| ![Обзор](docs/screenshots/overview.png) | ![Очистка](docs/screenshots/cleanup.png) | ![Сервис](docs/screenshots/dark-service.png) | ![Откат](docs/screenshots/rollback.png) |

## Что умеет программа

**Очистка и глобализация без root.** Тулкит убирает и отключает ненужные системные приложения с защитой критичных компонентов и поддержкой пресетов (`profiles\*.json`). Пошаговый мастер настраивает новый CN-телефон за 5 шагов, а чеклист глобализации показывает статус 11 твиков со сроком действия. Умная рекламорезка (`smartads`) отключает рекламные флаги, ad-SDK и маркетинговые каналы уведомлений на ColorOS, HyperOS, OriginOS, MagicOS и One UI, оставляя на месте магазин, браузер и обновления.

**Уведомления и батарея.** Программа включает уведомления и звук по каждому каналу на системных экранах, фильтрует приложения по 14 шаблонам (`ru_all`, Банки РФ, Мессенджеры, Госуслуги, VPN и др.) и добавляет **CN Пуш-буст** (`pushboost`: белый список фона и Doze для GMS без `CrossProfileTestApp`, отключение `phantom_procs` и `use_freezer`, чеклист замочка и Clone Phone). В разделе батареи доступны массовые профили, фильтр по реальному статусу фона, список активных фоновых сервисов (RAM) и аудит давно не открывавшихся приложений (`unused` по `dumpsys usagestats`).

**Каталог, APK-анализатор и Shizuku.** Встроенный каталог объединяет 64+ проверенных программ и параллельный поиск по F-Droid, IzzyOnDroid и GitHub (GCam Hub, LSPosed-модули, Morphe и Morphe Desktop, `v2rayNG`, `Husi`, `NekoBox`, `Happ`, `AmneziaVPN`, `MicroG RE`, `Mihon`, `SAI`, `Global Pack`). Перед установкой анализатор разбирает бинарный `AndroidManifest.xml`, проверяет SDK, SHA-256 подписи и опасные права. Поддерживаются бандлы `.apk`, `.apks`, `.apkm` и `.xapk`, а также загрузка и запуск сервера **Shizuku** по ADB без root.

**Перенос, бэкап, экран и Root.** Программа переносит сторонние приложения между телефонами (без root: APK, Split-APK и OBB; с root: полный перенос `/data/data` после проверки `su` на обоих устройствах), делает инкрементальный бэкап `DCIM`, `Pictures`, `Documents` и `Download` на ПК с дозаливкой, позволяет вводить текст с клавиатуры ПК, включать анимации `0.5x`, максимальную частоту экрана по `dumpsys display` и Wi-Fi ADB в один клик. Для продвинутых есть вкладка `Root` (конструктор модуля, Overlay, Qualcomm EFS, ARB-чекер OnePlus, `romwatch` и матрица разблокировки загрузчика).

Отдельного установщика нет: тулкит работает из папки и ничего не пишет в реестр, кроме необязательной задачи планировщика для проверки обновлений прошивок.

> [!WARNING]
> **Программа меняет настройки телефона. Используйте её на свой страх и риск.**
> Подробности в `docs\DISCLAIMER.md`. Перед работой сделайте резервную копию важных данных.

## Поддерживаемые устройства

Тулкит автоматически определяет модель, прошивку и регион и показывает уровень поддержки в окне и по команде `toolkit.cmd check`.

| Устройство | Прошивка | Статус |
|---|---|---|
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | Проверено: анализ, очистка, глобализация, уведомления |
| Другие OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | Списки пакетов семейства, на модели не запускалось |
| vivo / iQOO | OriginOS 7 / FuntouchOS | Списки пакетов семейства, на модели не запускалось |
| Xiaomi, Redmi, POCO | HyperOS 3, MIUI | Списки пакетов семейства, на модели не запускалось |
| Samsung Galaxy | One UI | Не проверялось на модели |
| Любые | LineageOS, crDroid и кастомы | Базовые функции, на модели не запускалось |
| Остальные Android | Любая | Анализ, установка APK и отчёт |

Пометка «на модели не запускалось» означает, что базы пакетов применимы к семейству, но точное поведение конкретной сборки лучше уточнить на месте. Реальные возможности подключённого устройства показывает `toolkit.cmd caps`: root, модули, Zygisk, SUSFS и доступные ключи `settings`.

Базы пакетов разделены по семействам: `config\packages.csv` (ColorOS, OxygenOS, Realme UI и общие), `config\packages-xiaomi.csv` (HyperOS и MIUI), `config\packages-vivo.csv` (OriginOS 7 и FuntouchOS). Китайские сторонние приложения обрабатываются только при регионе CN; программы, поставленные вами вручную, в пакетный план не попадают.

## Требования и пошаговая инструкция

Требуются Windows 10 или 11, PowerShell 5.1 и включённая отладка по USB. **ADB в релизный ZIP не входит**: при первом запуске GUI предложит скачать официальный Google `platform-tools` (~7 МБ) автоматически. В CLI нужно заранее положить `platform-tools\adb.exe` или добавить `adb` в `PATH`. Подробно про три тумблера Xiaomi и ограничения Android 17 написано в `docs\REQUIREMENTS.md`.

1. Распакуйте архив в папку без кириллицы, например `C:\Android-CN-To-Global-Toolkit`.
2. При первом запуске согласитесь скачать `platform-tools` (или положите в `platform-tools\adb.exe`).
3. На телефоне включите отладку по USB, подключите кабель в режиме «Передача файлов» (на ColorOS 17 может называться **«USB-модем»**) и подтвердите диалог отладки.
4. Запустите **`AndroidToolkit.exe`** (или `Start.cmd`), нажмите **«Найти» → «Анализировать»**.
5. Откройте **«Мастер первого запуска»** во вкладке «Обзор» (или отметьте рекомендованные во вкладке «Очистка» и нажмите «Применить»).
6. Для возврата используйте вкладку «Откат» или `toolkit.cmd restore -Point latest`.

## Вики и дополнительные гайды

Полное руководство лежит в `docs\HOWTO.md`, а **[Вики для новичков](docs/wiki/README.md)** разбирает каждую тему отдельно:

- **[С нуля: скачать, подключить и запустить](docs/wiki/00-start-here.md)**: выбор файла на GitHub, автоматические и ручные шаги, порядок настройки нового телефона.
- **[Словарь](docs/wiki/01-glossary-root-and-adb.md)**: ADB, Shizuku, Temp-Root, EDL, ARB, Zygisk простыми словами.
- **[Локальное OTA](docs/wiki/02-local-ota-and-updates.md)**: установка `.zip` и решение проблемы с серой кнопкой.
- **[ColorOS 17 и ColorGoogle](docs/wiki/03-coloros-17-and-colorgogle.md)**: экран −1, NFC/SberPay, переназначение кнопки поиска на Gemini.
- **[Перенос данных и Root](docs/wiki/04-migration-and-root-guide.md)**: когда root действительно нужен.
- **[vivo OriginOS](docs/wiki/05-vivo-originos-guide.md)**: пуши, AOD и NFC без root.
- **[Morphe](docs/wiki/06-morphe-youtube-reddit.md)**: YouTube и Reddit без рекламы.
- **[Plus Key и Circle to Search](docs/wiki/07-pluskey-and-circle.md)**: боковая кнопка и ограничения Circle на CN-прошивках.
- **[Если что-то сломалось](docs/wiki/08-troubleshooting.md)**: чёрный экран, виджеты, китайский поиск, аккаунт OPPO.
- **[Справочник команд](docs/wiki/09-cli-reference.md)**: все команды с параметрами и готовыми сценариями.
- **[Антивирус, SmartScreen и запуск без ZIP](docs/wiki/10-antivirus.md)**: запуск из исходников, официальный ADB и разбор срабатываний.

Подборка камер (GCam, LMC, AGC, OpenCamera) вынесена в **[мини-гайд](docs/camera/README.md)** и **[ссылки по моделям](docs/camera/links.md)**. Разбор root/LSPosed-модов для ColorOS (`LuckyTool`, `FCMFix`, `Status C17`, `Color lyric`, `ColorOS Globalizer`, `COUI-Kit`, `PUI Themed`) находится в [docs/coloros-mods.md](docs/coloros-mods.md).

## Команды CLI

```text
toolkit.cmd gui                         открыть окно
toolkit.cmd check                       сведения о телефоне и прошивке
toolkit.cmd scan                        анализ и снимок в reports\
toolkit.cmd plan [-Tier 1,2]            показать безопасный план
toolkit.cmd debloat [-Apply] [-Yes]     применить план
toolkit.cmd debloat -All -Apply         включая ручные позиции
toolkit.cmd debloat -Remove -Apply      удалять, где разрешено
toolkit.cmd debloat -NoFallback         без запасного способа
toolkit.cmd snapshot                    точка восстановления вручную
toolkit.cmd restore -All                вернуть всё по журналу
toolkit.cmd restore -Factory            вернуть заводские приложения
toolkit.cmd restore -List               список точек восстановления
toolkit.cmd restore -Point latest       откат к последней точке
toolkit.cmd restore -Settings           вернуть только настройки из журнала
toolkit.cmd caps [-Json]                root, модули, Zygisk, SUSFS, ядро, settings
toolkit.cmd share [-NoOpen]             Support ZIP + готовый issue на GitHub
toolkit.cmd modguard [-Action arm|check|recover|status] [-Module id]  сторож root-модулей
toolkit.cmd freeze com.example.app      отключить пакет
toolkit.cmd unfreeze com.example.app    включить пакет
toolkit.cmd notify [-Package a,b]       включить уведомления и каналы
toolkit.cmd notify -All3rd              все сторонние приложения
toolkit.cmd notify -Mute -Package a     выключить уведомления
toolkit.cmd battery                     расход с последней зарядки
toolkit.cmd battery -Apply -Package a   режим «Без ограничений»
toolkit.cmd ads [-Apply] [-Remove]      реклама и телеметрия (ColorOS и Xiaomi)
toolkit.cmd autostart                   экран автозапуска Xiaomi
toolkit.cmd globalize [-Apply]          безопасная глобализация ColorOS (без root)
toolkit.cmd apkcheck                    отключить китайскую проверку APK
toolkit.cmd nfc                         приоритет NFC-оплаты (Mir Pay / SberPay)
toolkit.cmd edgelight [-Action status|enable|disable|backup|restore|restartui]  кромка экрана
toolkit.cmd linkwin                     починить Link to Windows
toolkit.cmd roles                       назначить Google Телефон / SMS / Chrome
toolkit.cmd deeptesting [-Apply]        проверить/вернуть службы Deep Testing
toolkit.cmd locale [-Package a -Lang ru-RU -Apply]  язык приложений (Android 13+)
toolkit.cmd net [-Dns host] [-NoScan] [-Apply]      Private DNS и фоновый поиск
toolkit.cmd pair [-Address ip:port -Code 123456]    беспроводной ADB (Wi-Fi)
toolkit.cmd perms [-Package a] [-Revoke -Apply]     аудит и отзыв опасных разрешений
toolkit.cmd post-ota [-Apply]                       проверка возврата пакетов после OTA
toolkit.cmd apps [-Install id1,id2] [-RefreshPack]  каталог и загрузка APK с GitHub
toolkit.cmd replace [-Id gboard,chrome] [-Apply]    замена CN на Global APK
toolkit.cmd rootpatch [-Apply] [-Remove] [-Status]  сборка/прошивка Root-патча (нужен su)
toolkit.cmd reboot [-Soft | -Full]                  Soft Reboot (zygote) или полный ребут
toolkit.cmd search                      поиск по точкам (ColorOS)
toolkit.cmd power                       отключить Breeno с кнопки (ColorOS)
toolkit.cmd circle                      Circle to Search
toolkit.cmd gms                         включить сервисы Google
toolkit.cmd install                     установить APK из apks\
toolkit.cmd wear                        часы Huawei / Wear OS / OHealth
toolkit.cmd root                        совместимость с временным root
toolkit.cmd unlock                      условия разблокировки загрузчика
toolkit.cmd romwatch -Register          ежедневная проверка новых ROM
toolkit.cmd report                      отчёт по устройству
toolkit.cmd support [-Package a]        диагностический бандл для issue
toolkit.cmd analyze -Path app.apk       анализ прав, SDK и подписи APK до установки
toolkit.cmd mediabackup [-Out dir]      инкрементальный бэкап DCIM/Documents
toolkit.cmd display -Action anim05|maxhz|feed_off|wifi_adb_on   0.5x, max Hz и Wi-Fi ADB
toolkit.cmd unlockprep                  подготовка к разблокировке загрузчика и ARB
toolkit.cmd smartads [-Apply] [-MuteChannels] [-UiAuto]   умная рекламорезка
toolkit.cmd shizuku [-Install] [-Start] установка и запуск Shizuku по ADB
toolkit.cmd unused [-Days 30] [-All]    давно неиспользуемые приложения (Last Used)
toolkit.cmd pushboost [-Apply] [-GmsOnly] [-NoFreezer]  CN ColorOS Пуш-буст
```

Общий ключ `-Serial <id>` используется при подключении нескольких телефонов одновременно.

## Как устроена очистка и откат

Программа проверяет реальное состояние телефона: какие пакеты стоят у владельца, что лежит в `/my_preload/del-app/` на ColorOS, что является системным (его безопаснее отключать), что уже отключено и что установлено пользователем вручную.

Защита исключает из плана приложения по умолчанию (лаунчер, SMS, звонки, браузер, помощник), активную клавиатуру, критичный системный список (System UI, настройки, телефония, установщик, сервисы Google, а на Xiaomi ещё центр безопасности, лаунчер, управление батареей и сервисный фреймворк). После каждой операции тулкит перечитывает пакеты и сверяет результат. В CSV-списках колонка `recommend=1` отмечает безопасное для массовой очистки, `0` требует осознанного выбора (клавиатуры, платежи `Alipay`/`WeChat`/`UnionPay`, часы, галерея, `MSA`/`MiuiDaemon`).

Перед изменением сохраняется точка восстановления (пакеты, настройки, режимы `appops`, белый список батареи) и резервная копия APK сторонних программ. Откат привязан к серийному номеру конкретного телефона; подробности описаны в `docs\SAFETY.md`.

## Уведомления, батарея и сообщество

На ColorOS и HyperOS недостаточно стандартного разрешения Android: тулкит открывает системный экран приложения через `am start`, читает разметку через `uiautomator`, включает нужные каналы/звук и перепроверяет результат через `dumpsys`. Телефон при этом должен быть разблокирован (на Xiaomi нужен тумблер «Отладка по USB (настройки безопасности)»).

Для расширения поддержки прошивок достаточно положить свой JSON-профиль в `profiles\`, а при сообщении об ошибке приложить Support ZIP из `toolkit.cmd support` (или кнопки в интерфейсе). Шаблоны обращений лежат в `.github\ISSUE_TEMPLATE\`.

## Тесты и структура файлов

Набор `tests\run-tests.ps1` проверяет логику на имитации `adb` без физического телефона (очистка, откат, уведомления, батарея, определение прошивок, ограничения Android 17):

```powershell
powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1
```

```text
AndroidToolkit.exe   нативный GUI-лаунчер со своей иконкой (без консоли)
Start.cmd            запуск окна через консоль
toolkit.cmd          запуск CLI-команд
toolkit.ps1          точка входа PowerShell
config\              базы пакетов (packages*.csv), app-presets.json, catalog.json, names.json
lib\                 модули логики и интерфейса
tools\               ToolkitLauncher.cs, build-launcher.ps1, romwatch.ps1, pack.ps1
fonts\               шрифты Medeo Sans и Medeo Mono (SIL OFL 1.1)
assets\              иконка app.ico и баннер README
profiles\            пользовательские профили устройств
docs\                документация, вики и скриншоты
tests\               автотесты на имитации adb
```

<a id="support"></a>

## Поддержать проект

Программа полностью бесплатна, с открытым кодом (MIT) и развивается в свободное время. Добровольная поддержка помогает покупать тестовые устройства и проверять новые прошивки.

<p align="center">
  <a href="https://boosty.to/faferer"><img src="https://img.shields.io/badge/Boosty-поддержать_картой-16a34a?style=for-the-badge&logo=boosty&logoColor=white&labelColor=14141f" alt="Boosty"></a>
  <a href="docs/DONATE.md"><img src="https://img.shields.io/badge/Реквизиты-DONATE.md-1b1b29?style=for-the-badge&labelColor=14141f" alt="DONATE.md"></a>
</p>

<details>
<summary><b>Крипта</b>: BTC, USDT (TRC-20), SOL</summary>

| Актив | Сеть | Адрес |
|:--|:--|:--|
| `BTC` | Bitcoin (SegWit) | `bc1qwp2nrjm2354vv4j77n970jnut0xe4yv2xvdmlh` |
| `USDT` | TRON (TRC-20) | `TQM6xsNS9j8PGF7EkKpB4dKmKBRdoxaR5S` |
| `SOL` | Solana (SPL / USDC) | `57i7bVQH7mjeUepUGPMsPnTVnYaNaRZDLVyLS2hCDkP7` |

<sub>Проверяйте сеть перед отправкой: TRC-20 и ERC-20 несовместимы, ошибочный перевод вернуть нельзя. Подробности: <a href="docs/DONATE.md">docs/DONATE.md</a>.</sub>
</details>

## Благодарности и лицензия

- [Denis (@SteelFr0st)](https://github.com/SteelFr0st): поддержка `vivo OriginOS 7 / Android 17` ([PR #2](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/2)), единые шаблоны приложений и фильтры «Разрешено / Запрещено» ([PR #3](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/3)).
- [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer): индекс и релизы Global ColorOS 17 APK, методика bind-mount XML-патчей.
- [RemuruSama/OTA-Pulse](https://github.com/RemuruSama/OTA-Pulse): официальные OTA OnePlus / OPPO / realme, проверка ARB и извлечение `init_boot` / `boot.img`.
- [komi-store/komi-store](https://github.com/komi-store/komi-store): магазин-витрина релизов GitHub / Codeberg / Forgejo.
- [joeyandu/ColorGoogle](https://github.com/joeyandu/ColorGoogle): переназначение кнопки Search на Gemini / Google Search.
- [PerformanC/ReZygisk](https://github.com/PerformanC/ReZygisk) и [krilikd-factory/KriZygisk](https://github.com/krilikd-factory/KriZygisk): open-source реализации Zygisk.
- [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak): справочные материалы по временному root на OnePlus 16 (PYB110).
- [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool): внешние инструменты, загружаемые по запросу пользователя из официальных релизов.

> **Документация для поиска и ИИ:** [`llms.txt`](llms.txt) | [`llms-full.txt`](llms-full.txt) | [Вики для новичков](docs/wiki/README.md)

Лицензия **MIT**, см. [LICENSE](LICENSE). Проект не связан с производителями смартфонов.
