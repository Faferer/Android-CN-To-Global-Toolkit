<p align="center">
  <a href="README.md"><img src="https://img.shields.io/badge/🇷🇺%20Русский-16a34a?style=flat-square" alt="Русский"></a>
  <a href="README.en.md"><img src="https://img.shields.io/badge/🇬🇧%20English-1f2937?style=flat-square" alt="English"></a>
  <a href="llms.txt"><img src="https://img.shields.io/badge/🤖%20llms.txt-0f172a?style=flat-square" alt="llms.txt"></a>
  <a href="llms-full.txt"><img src="https://img.shields.io/badge/📄%20llms--full.txt-0f172a?style=flat-square" alt="llms-full.txt"></a>
</p>

<p align="center">
  <img src="assets/readme-banner.png" alt="Android CN-to-Global Toolkit — ColorOS 17, OriginOS 7, HyperOS, One UI" width="100%">
</p>

<p align="center"><strong>Универсальный деблоатер и глобализатор CN-прошивок Android под Windows — обратимо, с точками восстановления.</strong></p>
<p align="center">🛡️ <b>Основной набор работает без root и перепрошивки</b> — плюс конструктор Root-патча, ARB-чекер, Пуш-буст и каталог 65+ приложений.</p>

<p align="center">
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/github/v/release/Faferer/Android-CN-To-Global-Toolkit?style=for-the-badge&logo=github&label=Release&color=16a34a" alt="Release"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Faferer/Android-CN-To-Global-Toolkit/ci.yml?branch=main&style=for-the-badge&logo=github&label=CI%20tests" alt="CI Tests"></a>
  <a href="docs/REQUIREMENTS.md"><img src="https://img.shields.io/badge/Windows-10_%2F_11-0078d4?style=for-the-badge&logo=windows&logoColor=white" alt="Windows 10 / 11"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-3b82f6?style=for-the-badge" alt="MIT License"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/stargazers"><img src="https://img.shields.io/github/stars/Faferer/Android-CN-To-Global-Toolkit?style=for-the-badge&logo=github&label=Stars" alt="GitHub Stars"></a>
</p>

<p align="center">
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest"><img src="https://img.shields.io/badge/%E2%AC%87%EF%B8%8F_%D0%A1%D0%BA%D0%B0%D1%87%D0%B0%D1%82%D1%8C-16a34a?style=for-the-badge&logo=github&logoColor=white" alt="Скачать релиз"></a>
  <a href="docs/wiki/README.md"><img src="https://img.shields.io/badge/%F0%9F%93%96_%D0%92%D0%B8%D0%BA%D0%B8-0ea5e9?style=for-the-badge" alt="Вики для новичков"></a>
  <a href="https://boosty.to/faferer"><img src="https://img.shields.io/badge/Boosty-%D0%9F%D0%BE%D0%B4%D0%B4%D0%B5%D1%80%D0%B6%D0%B0%D1%82%D1%8C-F15F2C?style=for-the-badge&logo=boosty&logoColor=white" alt="Boosty"></a>
  <a href="#support"><img src="https://img.shields.io/badge/%F0%9F%92%8E_%D0%94%D0%BE%D0%BD%D0%B0%D1%82-0f766e?style=for-the-badge" alt="Крипта и донат"></a>
  <a href="https://github.com/Faferer/Android-CN-To-Global-Toolkit/issues/new/choose"><img src="https://img.shields.io/badge/%F0%9F%90%9B_Issue-334155?style=for-the-badge&logo=github&logoColor=white" alt="Сообщить о проблеме"></a>
</p>

> **Универсальный деблоатер и глобализатор CN-прошивок Android под Windows** (`ColorOS`, `OxygenOS`, `Realme UI`, `HyperOS`, `MIUI`, `OriginOS`, `FuntouchOS`, `One UI`, `Pixel`, кастомные ROM). Ранее проект назывался `OnePlus16-Toolkit` — все старые ссылки продолжают автоматически перенаправляться сюда.

Запуск в один клик через нативный лаунчер **`AndroidToolkit.exe`** (со своей иконкой и без чёрного окна консоли, исходник в `tools\ToolkitLauncher.cs`) или через `Start.cmd` / `toolkit.cmd`. Интерфейс RU / EN, светлая и тёмная тема, шрифты [Medeo Sans & Medeo Mono](https://github.com/DNFDEVS/medeo-font) (SIL OFL 1.1).

### 👋 Первый раз здесь? Начните с этих 5 пунктов

Никакой код вписывать не нужно — **всё основное делается кнопками в окне программы**. Команды `toolkit.cmd` ниже — необязательный способ для продвинутых.

1. **Скачайте:** откройте [Releases](https://github.com/Faferer/Android-CN-To-Global-Toolkit/releases/latest) → блок **Assets** → файл **`Android-CN-To-Global-Toolkit-<версия>.zip`**. Зелёная кнопка **Code** и «Source code» не нужны.
2. **Распакуйте** в папку без русских букв, например `C:\Android-CN-To-Global-Toolkit`. Установщика нет — программа работает прямо из папки.
3. **Телефон:** Настройки → Об устройстве → Версия → 7 раз нажать «Номер версии» → Для разработчиков → включить **«Отладка по USB»**. Подключите кабель, разблокируйте телефон и нажмите **«Разрешить отладку по USB» → «Всегда разрешать»**.
4. **На ПК:** запустите **`AndroidToolkit.exe`** (если Windows ругается — **`Start.cmd`**). При первом запуске согласитесь скачать ADB (~7 МБ). В окне: **«Найти» → «Анализировать»**, затем **«Мастер первого запуска»** — он проведёт по шагам (очистка, глобализация, базовые приложения, уведомления).
5. **Новый телефон сначала настройте программой**, и только потом входите в аккаунты и переносите данные. Если что-то не так — вкладка **«Откат»** вернёт изменения.

**Подробно по пунктам (что скачать, как подключить, что автоматически, а что нажать на телефоне, частые вопросы) → [Вики: С нуля](docs/wiki/00-start-here.md).** Незнакомое слово → [словарь](docs/wiki/01-glossary-root-and-adb.md).

> [!TIP]
> **SmartScreen/антивирус ругается на неподписанный `AndroidToolkit.exe`?** Это ожидаемо для бесплатного проекта. Запустите `Start.cmd`, клонируйте репозиторий (`git clone`) или снимите блокировку ZIP. Подробная инструкция: **[Антивирус и запуск без ZIP](docs/wiki/10-antivirus.md)**.

Релизный архив собирается GitHub Actions и публикуется с `SHA256SUMS.txt`.
Происхождение можно проверить без ключей проекта:

```powershell
gh attestation verify Android-CN-To-Global-Toolkit-<версия>.zip --repo Faferer/Android-CN-To-Global-Toolkit
Get-FileHash .\Android-CN-To-Global-Toolkit-<версия>.zip -Algorithm SHA256
```

### 🚀 Быстрый старт без ZIP (рекомендуется)

Если не хочется качать неподписанный exe и ловить SmartScreen — запустите прямо из исходников. `git clone` не ставит Mark-of-the-Web, поэтому Windows не блокирует файлы как «скачанные из интернета».

```powershell
git clone https://github.com/Faferer/Android-CN-To-Global-Toolkit.git
cd Android-CN-To-Global-Toolkit
.\Start.cmd
```

Если PowerShell блокирует скрипты:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Start.cmd
```

`AndroidToolkit.exe` не обязателен: GUI откроется через `Start.cmd`, CLI — через `toolkit.cmd`. Так же можно обновляться: `git pull`. Подробнее — [Антивирус, SmartScreen и запуск без ZIP](docs/wiki/10-antivirus.md).

Основной набор работает **без root и без перепрошивки**; для энтузиастов есть проверка GKI-ядра, гайды GitHub (`KernelSU`, `APatch`, `Magisk`, `Shizuku`, `OnePlus16-Jailbreak`) и конструктор root-патчей. Всё обратимо.

| Обзор | Очистка | Сервис (Dark) | Откат |
|---|---|---|---|
| ![Обзор](docs/screenshots/overview.png) | ![Очистка](docs/screenshots/cleanup.png) | ![Сервис](docs/screenshots/dark-service.png) | ![Откат](docs/screenshots/rollback.png) |

Что делает:

* убирает и отключает предустановленные приложения, которые не нужны, с защитой критичных системных пакетов + экспорт/импорт пресетов (`profiles\*.json`);
* ведёт по **Мастеру первого запуска** («Новый CN-телефон из коробки» в 5 шагов);
* **переносит сторонние приложения и данные** между телефонами (Метод 1 без root: APK/Split-APK/OBB; Метод 2 с root: полный перенос `/data/data` после проверки `su` на обоих устройствах) с защитой от дублей и таблицей причин ошибок;
* включает уведомления и звук по каждому каналу через штатные экраны, фильтрует список по **единым шаблонам приложений (14 групп РФ + мир: `ru_all`, Банки РФ, Мессенджеры, Госуслуги, VPN и др.)**, статусу (**Разрешено / Запрещено**) и числу каналов, а для CN ColorOS 16/17 даёт **CN Пуш-буст** (`pushboost`: фон/Doze whitelist для GMS и сторонних без `CrossProfileTestApp` + отключение `phantom_procs` и `use_freezer` + чеклист Clone Phone / замочка / Gmail);
* управляет батареей: переводит в «Без ограничений», **ограничивает фон**, применяет профиль по выбранной группе в 1 клик (с защитой GMS и системных пакетов), фильтрует по реальному фону (**Разрешено / Запрещено / Оптимизировано**), показывает **живые активные фоновые сервисы (RAM/svc)**, останавливает или отключает лишнее;
* показывает **давно неиспользуемые приложения (`unused` / Last Used)** по `dumpsys usagestats` (сортировка «Никогда не открывалось» и самые старые сверху) с безопасным удалением/отключением и точкой восстановления;
* открывает **Магазин / Каталог v6 (64+ программы + параллельный онлайн-поиск по F-Droid, IzzyOnDroid ~1 400 APK и GitHub с сортировкой по релевантности)**, многопоточной фоновой загрузкой иконок, всплывающими подсказками (RU/EN + Dark/Light), `#camera` (**GCam Hub** BSG/AGC), **APKMirror (`.apkm`)** и LSPosed-модулями (`ColorOSNotifyIcon`, `MIUINativeNotifyIcon`, `Sumi`, `Status C17`, `HyperIsland`), `v2rayNG`, `Husi`, `NekoBox`, `Happ`, `AmneziaVPN`, `Morphe`, **Morphe Desktop (`.jar`)**, `Morphe Patches`, `MicroG RE`, `Mihon`, `SAI`, `TikTok You` + `Global Pack (288 APK)`;
* управляет **Shizuku по ADB** (`shizuku`: скачка, установка и запуск сервера `start.sh`/`libshizuku.so` без root) и устанавливает бандлы `.apk` / `.apks` / **`.apkm`** / `.xapk` с обходом сбоев `Streamed Install`;
* включает **Умную рекламорезку** (`smartads`: отключение рекламных флагов, ad-SDK, **маркетинговых каналов уведомлений** и авто-тумблеров на экране для **ColorOS, HyperOS, OriginOS (vivo), MagicOS (Honor) и Samsung One UI**, НЕ удаляя Магазин, Браузер и обновления);
* включает **Анализатор APK перед установкой** (разбор бинарного `AndroidManifest.xml`, SDK, SHA-256 подписи, опасные права SMS/звонки/спецвозможности, сравнение с версией на телефоне) и установку `.apk` / `.apks` / `.xapk` бандлов;
* делает **инкрементальный бэкап `DCIM / Pictures / Documents / Download`** на ПК с пропуском уже сохранённых дублей («дозаливка»);
* даёт **Чеклист твиков глобализации (11 пунктов со статусом «Применён / Не требуется / Только ColorOS» и сроком действия)**, **твики экрана и сети без root** (`0.5x`, **авто-макс. частота по реальной матрице экрана из `dumpsys display`**, `Breeno Feed / Mi Minus Screen`, `*#*#4636#*#*`, **Wi-Fi ADB 5555 в 1 клик `[До перезагрузки]`**), расширенные подсказки при наведении на каждый блок и отдельную вкладку **`Root`** (конструктор Root-патча, Overlay, Qualcomm EFS, перенос `/data/data`, LSPosed-модули, ARB-чекер OnePlus и матрица разблокировки всех брендов);
* помогает настраивать с ПК: **ввод текста с клавиатуры ПК** на телефон, скриншоты, проверку обновлений тулкита (`update`), сервисы Google (GMS), Private DNS и ColorOS/Xiaomi-твики;
* проверяет наличие кастомных прошивок (`romwatch`) и ведёт по маршруту **Этап 1: гайд разблокировки загрузчика под ваш бренд -> Этап 2: пошаговый гайд установки найденного ROM**, отображает цветной **Живой журнал** справа и ссылки на гайды Root (`KernelSU`, `APatch`, `Magisk`, `Shizuku`, `OnePlus16-Jailbreak`).

Отдельного установщика нет: программа работает прямо из папки и ничего не пишет
в реестр, кроме необязательной задачи планировщика для слежения за прошивками.

> **Программа меняет настройки телефона. Используйте её на свой страх и риск.**
> Подробно — `docs\DISCLAIMER.md`. Перед работой сделайте резервную копию данных.

## Поддерживаемые устройства

Программа сама определяет модель, прошивку и регион и показывает уровень поддержки
в окне и в `toolkit.cmd check`.

| Устройство | Прошивка | Статус |
|---|---|---|
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | проверено: анализ, очистка, глобализация, уведомления |
| Другие OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | не проверялось на модели: списки пакетов семейства |
| vivo / iQOO | OriginOS 7 / FuntouchOS | не проверялось на модели: списки пакетов семейства |
| Xiaomi, Redmi, POCO | HyperOS 3, MIUI | не проверялось на модели: списки пакетов семейства |
| Samsung Galaxy | One UI | не проверялось на модели |
| Любые | LineageOS, crDroid и другие кастомные | не проверялось: базовые функции |
| Остальные Android | любая | только анализ, APK и отчёт |

«Не проверялось» значит, что программа не запускалась на этой модели: списки
пакетов применимы к семейству, но результат на конкретной прошивке неизвестен.
Проверить, что реально поддерживается на подключённом телефоне:
`toolkit.cmd caps` — он показывает root, модули, Zygisk, SUSFS и отсутствующие
ключи `settings` без догадок.

Списки пакетов разделены по семействам:

* `config\packages.csv` — ColorOS, OxygenOS, Realme UI и общие пакеты;
* `config\packages-xiaomi.csv` — HyperOS и MIUI;
* `config\packages-vivo.csv` — OriginOS 7 и FuntouchOS.

Китайские сторонние приложения применяются только на прошивках с регионом CN.
Приложения, установленные вами вручную, в пакетный план не попадают.

## Требования

Коротко: Windows 10 или 11, PowerShell 5.1 и включённая отладка по USB на телефоне.

**ADB в ZIP не входит.** При первом запуске GUI тулкит сам предложит скачать официальный **platform-tools** от Google (~7 МБ) в папку программы. Можно и заранее: положить `platform-tools\adb.exe`, установить Android SDK или добавить `adb` в `PATH`. В CLI без GUI автозагрузки нет — если ADB не найден, `toolkit.cmd` попросит положить platform-tools вручную.

Подробно, включая три тумблера Xiaomi и ограничения Android 17, — `docs\REQUIREMENTS.md`.

## Быстрый старт

1. Распакуйте архив в любую папку без русских букв, например `C:\Android-CN-To-Global-Toolkit`.
2. **ADB:** если `platform-tools\adb.exe` ещё нет, при первом запуске нажмите **«Да»** в предложении скачать официальный platform-tools (~7 МБ). Либо заранее положите его так, чтобы был путь `C:\Android-CN-To-Global-Toolkit\platform-tools\adb.exe`.
3. **На телефоне:** Настройки → Об устройстве → Версия → 7 нажатий на «Номер версии» → Для разработчиков → **«Отладка по USB»**. Подключите кабель (режим USB «Передача файлов»; на ColorOS 17 пункт может называться **«USB-модем»**) и подтвердите запрос **«Разрешить отладку по USB»** на экране.
4. Запустите **`AndroidToolkit.exe`** (или `Start.cmd`) — откроется окно.
5. В окне на ПК: **«Найти» → выбрать телефон → «Анализировать»**.
6. Нажмите **«Мастер первого запуска»** (вкладка «Обзор») — он по шагам создаст точку восстановления и предложит очистку, глобализацию, базовые приложения и настройку уведомлений. Или вручную: вкладка «Очистка» → «Отметить рекомендованные» → «Применить».
7. Если что-то не так — вкладка «Откат» или `toolkit.cmd restore -Point latest`.

Подробное руководство — `docs\HOWTO.md`, а **[Вики для новичков простым языком — `docs\wiki\README.md`](docs/wiki/README.md)**. В ней:

* **[С нуля: скачать, подключить телефон и первый запуск](docs/wiki/00-start-here.md)** — какой файл скачать с GitHub, что происходит автоматически, порядок для нового телефона, ответы про «не обновляйся» и 200 Гц;
* **[Словарь](docs/wiki/01-glossary-root-and-adb.md)** — ADB, Shizuku, Temp-Root, EDL, ARB, Zygisk простыми словами;
* **[Локальное OTA](docs/wiki/02-local-ota-and-updates.md)** — установка `.zip` и что делать с серой кнопкой;
* **[ColorOS 17 и ColorGoogle](docs/wiki/03-coloros-17-and-colorgogle.md)** — экран −1, NFC/SberPay, кнопка поиска → Gemini;
* **[Перенос данных и Root](docs/wiki/04-migration-and-root-guide.md)** — когда root реально нужен;
* **[vivo OriginOS](docs/wiki/05-vivo-originos-guide.md)** — пуши, AOD, NFC без root;
* **[Morphe](docs/wiki/06-morphe-youtube-reddit.md)** — YouTube и Reddit без рекламы;
* **[Plus Key и Circle to Search](docs/wiki/07-pluskey-and-circle.md)** — боковая кнопка и почему Circle на CN-прошивке недоступен;
* **[Если что-то сломалось](docs/wiki/08-troubleshooting.md)** — чёрный экран, виджеты, китайский поиск, аккаунт OPPO;
* **[Справочник команд](docs/wiki/09-cli-reference.md)** — все 60+ команд с параметрами и готовые сценарии;
* **[Антивирус, SmartScreen и запуск без ZIP](docs/wiki/10-antivirus.md)** — почему ругается, как запускать из исходников, официальный ADB и отчёт о ложном срабатывании.

## Камеры (GCam / LMC / AGC / OpenCamera)

Отдельная папка с подборкой: **[мини-гайд](docs/camera/README.md)** и **[ссылки по устройствам](docs/camera/links.md)**.

- **OnePlus / OPPO / realme:** LMC 8.4 R18 или AGC 9.6 / BSG 9.7, для всех линз — вариант `aweme`. Для **OnePlus 16** отдельного конфига пока нет: берите конфиг OnePlus 13/13R как стартовую точку и проверяйте линзы.
- **Xiaomi / Redmi / POCO:** BSG/AGC/LMC + конфиг под модель; MediaTek-модели — хуже.
- **Samsung:** сток/Expert RAW; GCam — с пакетами `_ruler`/`_scan3d`/`_samsung`.
- **Pixel:** стоковая Google Camera; из модов — BigKaka/BSG/MWP.
- **Meitu и прочие MediaTek:** нормальный GCam обычно не работает — GCam Go, OpenCamera или сток.
- **OpenCamera** — для ручных настроек/RAW, а не для HDR+.

## ColorOS-моды (Root / LSPosed)

Разбор **LuckyTool**, **FCMFix**, **Status C17**, **Color lyric**, **ColorOS Globalizer**, **COUI-Kit** и **PUI Themed**: [docs/coloros-mods.md](docs/coloros-mods.md). Это root/LSPosed-моды, не для новичков; перед установкой — Safe Mode и понимание рисков.

## Команды

```
toolkit.cmd gui                         открыть окно
toolkit.cmd check                       сведения о телефоне и прошивке
toolkit.cmd scan                        анализ и снимок в reports\
toolkit.cmd plan [-Tier 1,2]            показать план (безопасное)
toolkit.cmd debloat [-Apply] [-Yes]     применить план
toolkit.cmd debloat -All -Apply         включая ручные
toolkit.cmd debloat -Remove -Apply      удалять, где разрешено
toolkit.cmd debloat -NoFallback         не пробовать запасной способ
toolkit.cmd snapshot                    точка восстановления вручную
toolkit.cmd restore -All                вернуть всё, что убирали
toolkit.cmd restore -Factory            вернуть заводские приложения
toolkit.cmd restore -List               показать точки восстановления
toolkit.cmd restore -Point latest       откатить к точке
toolkit.cmd restore -Settings           вернуть только настройки из журнала (базовая линия)
toolkit.cmd caps [-Json]                возможности: root, модули, Zygisk, SUSFS, ядро, ключи settings
toolkit.cmd share [-NoOpen]             одна кнопка: Support ZIP + готовый issue на GitHub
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
toolkit.cmd edgelight [-Action status|enable|disable|backup|restore|restartui]  кромка: встроенные QQ/WeChat/SMS (мессенджеры — root/edge-light)
toolkit.cmd linkwin                     исправить работу Link to Windows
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
toolkit.cmd report                      отчёт для 4PDA
toolkit.cmd support [-Package a]        диагностический бандл для issue
toolkit.cmd analyze -Path app.apk       анализ прав, SDK и подписи APK до установки
toolkit.cmd mediabackup [-Out dir]      инкрементальный бэкап DCIM/Documents (с дозаливкой)
toolkit.cmd display -Action anim05|maxhz|feed_off|wifi_adb_on   твики 0.5x, 120 Гц и Wi-Fi ADB
toolkit.cmd unlockprep                  подготовка к разблокировке загрузчика + ARB (все бренды)
toolkit.cmd smartads [-Apply] [-MuteChannels] [-UiAuto]   умная рекламорезка (сохранить Магазин/Браузер)
toolkit.cmd shizuku [-Install] [-Start] установка и запуск Shizuku по ADB без root
toolkit.cmd unused [-Days 30] [-All]        список давно неиспользуемых приложений (Last Used)
toolkit.cmd pushboost [-Apply] [-GmsOnly] [-NoFreezer]  CN ColorOS Пуш-буст (фон GMS + анти-заморозка)
```

Общие ключи: `-Serial <id>`, если подключено несколько телефонов.

## Как устроена очистка

Программа не верит одному списку. Она смотрит на сам телефон:

* какие пакеты установлены в профиле владельца;
* какие лежат в `/my_preload/del-app/` — предзагрузка ColorOS, её можно убрать;
* какие системные — их безопаснее отключать;
* какие уже отключены или отсутствуют — такие можно вернуть;
* какие установлены пользователем — такие в пакетный план не попадают.

Поверх этого работает защита. Пакет не попадёт в план, если он:

* назначен на роль по умолчанию: рабочий стол, SMS, звонки, браузер, помощник;
* является текущей клавиатурой;
* входит в список запрещённых: системный интерфейс, настройки, телефония,
  установщик пакетов, сервисы Google, а для Xiaomi — центр безопасности,
  рабочий стол, управление батареей, сервисный фреймворк, аккаунт и облако;
* защищён особенностью конкретной сборки.

Удаление проверяется по факту: после операции программа заново читает списки
пакетов и сверяет результат. Что не подтвердилось — попадает в отчёт как ошибка.

### Рекомендованные и ручные

В списках есть колонка `recommend`. Единица — можно убирать пачкой. Ноль — только
осознанно, по одному:

* клавиатуры — без своей останетесь без ввода;
* Alipay, WeChat, UnionPay — платежи;
* будильник, калькулятор, погода, галерея — если нет замены;
* MSA и MiuiDaemon — сначала отзовите в настройках Xiaomi.

## Откат

Перед каждым изменением программа делает точку восстановления: состояние пакетов,
настроек, режимов appops и белого списка батареи.

```
toolkit.cmd restore -Point latest     откат к последней точке
toolkit.cmd restore -All              вернуть всё по журналу этого телефона
toolkit.cmd restore -Factory          вернуть заводские приложения
```

Дополнительные гарантии:

* перед удалением стороннего приложения сохраняется копия APK — если её не
  удалось сохранить, пакет не удаляется;
* журнал и точки восстановления привязаны к конкретному телефону;
* уведомления автоматически не возвращаются — программа перечисляет пакеты,
  которые нужно поправить вручную.

Подробно — `docs\SAFETY.md`.

## Уведомления и батарея

ColorOS и HyperOS режут уведомления по-своему: мало выдать разрешение Android,
нужно включить канал и звук на экране самого приложения. Программа открывает этот
экран через `am start`, читает разметку через `uiautomator`, нажимает
переключатели и проверяет результат через `dumpsys`.

Телефон должен быть разблокирован. На Xiaomi для нажатий нужен тумблер
«Отладка по USB (настройки безопасности)».

## Сообщество

Программа рассчитана на то, чтобы энтузиасты расширяли поддержку своих прошивок:

* `toolkit.cmd support` собирает диагностический бандл без личных данных —
  приложите его к issue;
* в `profiles\` можно положить свой JSON со списками и защитами, и программа
  подхватит его без правки кода;
* шаблоны issues лежат в `.github\ISSUE_TEMPLATE\`.

## Тесты

`tests\run-tests.ps1` прогоняет логику на имитации adb — без телефона: очистка,
откат, уведомления, батарея, определение прошивок, блокировки Android 17.

```
powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1
```

## Файлы

```
AndroidToolkit.exe   нативный GUI-лаунчер со своей иконкой (без консоли)
Start.cmd            резервный запуск окна через консоль
toolkit.cmd          запуск консольных команд (CLI)
toolkit.ps1          точка входа PowerShell
config\              базы пакетов (packages*.csv), app-presets.json, catalog.json, names.json, ui-lexicon.json
lib\                 модули логики и интерфейса
tools\               ToolkitLauncher.cs, build-launcher.ps1, romwatch.ps1, pack.ps1, adb
fonts\               шрифты Medeo Sans и Medeo Mono (SIL OFL 1.1)
assets\              иконка app.ico
profiles\            профили сообщества
docs\                документация и скриншоты
tests\               тесты на имитации adb
```

<a id="support"></a>

## 💖 Поддержать проект

Программа полностью бесплатна, с открытым исходным кодом (MIT) и развивается в свободное время. Поддержка добровольная и помогает покупать тестовые устройства/проверять новые прошивки.

<p align="center">
  <a href="https://boosty.to/faferer"><img src="https://img.shields.io/badge/Boosty-%D0%9F%D0%BE%D0%B4%D0%B4%D0%B5%D1%80%D0%B6%D0%B0%D1%82%D1%8C_%D0%BA%D0%B0%D1%80%D1%82%D0%BE%D0%B9-F15F2C?style=for-the-badge&logo=boosty&logoColor=white" alt="Boosty"></a>
  <a href="docs/DONATE.md"><img src="https://img.shields.io/badge/%F0%9F%93%84_%D0%9F%D0%BE%D0%B4%D1%80%D0%BE%D0%B1%D0%BD%D0%B5%D0%B5-DONATE.md-1f6f5c?style=for-the-badge" alt="DONATE.md"></a>
</p>

<details>
<summary><b>💎 Крипта</b> — BTC · USDT (TRC-20) · SOL</summary>

| Актив | Сеть | Адрес |
|:--|:--|:--|
| <img src="https://img.shields.io/badge/BTC-F7931A?style=flat-square&logo=bitcoin&logoColor=white" alt="BTC"> | Bitcoin (SegWit) | `bc1qwp2nrjm2354vv4j77n970jnut0xe4yv2xvdmlh` |
| <img src="https://img.shields.io/badge/USDT-26A17B?style=flat-square&logo=tether&logoColor=white" alt="USDT"> | TRON · TRC-20 | `TQM6xsNS9j8PGF7EkKpB4dKmKBRdoxaR5S` |
| <img src="https://img.shields.io/badge/SOL-9945FF?style=flat-square&logo=solana&logoColor=white" alt="SOL"> | Solana (+ SPL / USDC) | `57i7bVQH7mjeUepUGPMsPnTVnYaNaRZDLVyLS2hCDkP7` |

<sub>Проверяйте сеть перед отправкой: TRC-20 и ERC-20 — разные сети, при ошибке средства не вернуть. Подробности: <a href="docs/DONATE.md">docs/DONATE.md</a>.</sub>
</details>

## Благодарности и сторонние проекты

* [Denis (@SteelFr0st)](https://github.com/SteelFr0st) — поддержка `vivo OriginOS 7 / Android 17` ([PR #2](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/2)), единые шаблоны приложений (РФ + мир) и фильтры «Разрешено / Запрещено» в разделах Уведомлений и Батареи ([PR #3](https://github.com/Faferer/Android-CN-To-Global-Toolkit/pull/3)).

* [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer) — индекс и релизы Global ColorOS 17 APK, методика bind-mount XML-патчей для Wear OS / GMS / Discover.
* [RemuruSama/OTA-Pulse](https://github.com/RemuruSama/OTA-Pulse) — загрузка официальных OTA OnePlus / OPPO / realme, проверка ARB и извлечение `init_boot` / `boot.img`.
* [komi-store/komi-store](https://github.com/komi-store/komi-store) — открытый магазин-витрина релизов GitHub / Codeberg / Forgejo в 1 клик.
* [joeyandu/ColorGoogle](https://github.com/joeyandu/ColorGoogle) — перенаправление кнопки Search рабочего стола CN ColorOS на Gemini / Google Search.
* [PerformanC/ReZygisk](https://github.com/PerformanC/ReZygisk) и [krilikd-factory/KriZygisk](https://github.com/krilikd-factory/KriZygisk) — open-source реализации Zygisk для KernelSU / APatch / Magisk.
* [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak) — справочные материалы по временному root на OnePlus 16 (PYB110).
* [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool) — внешние приложения, скачиваемые по запросу пользователя напрямую из официальных релизов.

> **Документация для поиска и ИИ:** [`llms.txt`](llms.txt) · [`llms-full.txt`](llms-full.txt) · [Вики для новичков](docs/wiki/README.md) · Windows ADB debloater & CN-to-Global tuner (`OnePlus 16 PYB110 ColorOS 17`, `OPPO`, `realme`, `vivo OriginOS 7`, `Xiaomi HyperOS 3`, `Samsung One UI`): rootless bloatware cleanup, CN push notifications fix (`use_freezer`, `phantom_procs`), ColorOS local OTA grey button fix, `ColorGoogle` desktop search -> Gemini, `ReZygisk`, `KriZygisk`, `Shizuku`, ARB checker.

## Лицензия

MIT, см. `LICENSE`. Проект не связан с производителями телефонов.
