# История версий

## 2.7.28 — 22.12.2026

* **CN Пуш-буст — раздельные чекбоксы:** общий пункт «Разрешить фон не только GMS, но и всем сторонним приложениям» разделён на два независимых: **GMS** (`Play Store, GSF, Поиск, Gmail, Android Auto`) и **все сторонние приложения (`-3`)**. В `Invoke-CnPushBoost` и CLI `pushboost` добавлены `-ThirdOnly` и `-NoGms` (при снятом GMS пакеты Google явно исключаются из ветки `-3`; можно применять только анти-заморозку и/или AOD на vivo).
* **Полная глобализация — синхронизация `GMS Doze`:** в `Invoke-GlobalizePreset -Apply` на ColorOS добавлен вызов `Enable-Gms` (ранее `gms`/`vending` добавлялись в Doze whitelist только на OriginOS), в обзоре отображается строка статуса `GMS Doze` (ColorOS + OriginOS), уточнена подсказка кнопки и добавлено напоминание о полном `CN Пуш-бусте`.
* **Батарея — кнопка «Экономия и советы» и CLI `battery -Optimize`:** добавлен живой аудит системных ключей экономии заряда (`wifi_scan_always_enabled`, `ble_scan_always_enabled`, `mobile_data_always_on`, `network_recommendations_enabled`, `adaptive_battery_management_enabled`, `use_freezer` / `cached_apps_freezer`, `min/peak_refresh_rate`, `screen_off_timeout`, автояркость, число `user`-пакетов в Doze whitelist, `restricted` bucket, топ-3 по оценке `Estimated power use`), советы под прошивку (ColorOS / HyperOS / OriginOS / общий Android) и обратимые переключатели с точкой восстановления. Проверено вживую (read-only) на OnePlus 16 (`PYB110`, ColorOS 17 / Android 17).
* **Локализация и документация:** RU + EN переводы для всех новых строк и подсказок, обновлена справка CLI (`docs/wiki/09-cli-reference.md`).
* **Проверка:** 91/91 тестов.

## 2.7.27 — 19.12.2026

* **Support ZIP теперь на Рабочем столе:** «Что-то не так? Отчёт в один клик» и `toolkit.cmd share` / `support` кладут готовый `support-<дата>.zip` на Рабочий стол, а не в `reports\` внутри тулкита — файл сразу видно и легко прикрепить к issue. Путь можно переопределить переменной `OP16_SUPPORT_DIR`; в автотестах остаётся изолированная папка.
* **Подсказки:** кнопка «Открыть папку журнала / отчётов» уточняет, что текстовые отчёты и скриншоты лежат в `reports\`, а Support ZIP — на Рабочем столе (RU + EN).
* **Проверка:** 89/89 тестов.

## 2.7.26 — 15.12.2026

* **Батарея — время использования и SoT:** в CLI (`battery`) и в таблицу вкладки «Батарея» добавлена колонка **«Время»** (экранное `Foreground activities` и фоновое `Total cpu time` по каждому приложению из `dumpsys batterystats --charged`) плюс общая сводка **«От зарядки»** и **«Экран (SoT)»**, с сортировкой по времени и защитой от случайного массового ограничения системных UID-служб.
* **Каталог и Display Tweaks:** добавлен **`165 Armer`** (`tryptz/Force165hz-Oneplus-15-NoRoot`) в `config/catalog.json` и прямая кнопка в окно «Твики экрана, герцовки, анимаций и сети» (разблокирует 165/185 Гц по приложениям без root на OnePlus/ColorOS через `oplusscreenmode`); убрано ложное предупреждение при отсутствии `system/min_refresh_rate` на Android 17.
* **Безопасность GUI для новичков:** на вкладке «Уведомления» добавлено предупреждение при отключении уведомлений >10 или критичным приложениям (Play Маркет, GMS, Будильник, SMS); ответы Android 17 `new state: default` при очистке больше не красят статус журнала в красный `✗ Ошибка`.
* **Документация и Root/Temp-Root:** обновлены баннер, `social-preview`, таблица поддерживаемых устройств (подтверждённые `vivo OriginOS 7`, `Samsung One UI`, `OnePlus EB2103`), универсальные подсказки на «Обзоре» и внутри «Гайды Root / Temp-Root» (честная граница «без root / Temp-Root / постоянный Root» и кнопка набора 3 APK для совместимых устройств).

## 2.7.25 — 15.12.2026

* **Онбординг для новичков:** новая страница Вики **`docs/wiki/00-start-here.md`** — что скачать с GitHub (Releases → Assets), где вводить команды (нигде — GUI кнопками), пошаговое подключение телефона, что программа делает сама и что нажать на телефоне, порядок «сначала программа, потом аккаунты и перенос», ответы про «не обновляйся», 200 Гц без root и безопасность.
* **Вики и README:** ссылки на «С нуля» в `README.md`, `README.en.md`, `docs/wiki/README.md`, `docs/HOWTO.md`, `docs/FAQ.md`, `llms.txt` и `llms-full.txt`; раздел «Телефон не виден» в `08-troubleshooting.md`.
* **Программа:** встроенная «Вики» получила вкладку **«0. С нуля (новичкам)»**; «Мастер первого запуска» переименован в **«С чего начать (мастер)»**, первый шаг показывает пошаговое подключение и кнопку **«Как подключить телефон (подробно)»**, «Справка» переписана для новичка.
* **Режим USB:** подсказки и диагностика учитывают, что на ColorOS 17 пункт называется **«USB-модем»** (а не «Передача файлов»), и что главное — включённая отладка и подтверждённый запрос на экране.
* **Проверка:** см. `tests/run-tests.ps1`.

## 2.7.22 — 09.12.2026

* **Пользовательская инструкция по антивирусу:** `docs/wiki/10-antivirus.md` — почему ругается SmartScreen/Defender, как запускать из `git clone` и `Start.cmd`, официальный ADB, VirusTotal, отчёт о ложном срабатывании.
* **Публичные материалы почищены:** из релизных заметок убраны внутренние детали подписи и битая VirusTotal-ссылка; внутренний документ по код-подписи больше не попадает в релизный ZIP (исключён в `pack.ps1`).
* **Код не менялся**, проверка: 83/83 тестов.

## 2.7.21 — 09.12.2026

* **Исправлена правда про кромку.** SystemUI на CN берёт жёсткий `array/aod_show_packages` (QQ, WeChat, SMS, контакты); `settings_special_lights` доходит до NotificationService, но не до отрисовки. `edgelight` теперь честно предупреждает: Telegram/exteraGram без root/LSPosed или стороннего edge-light не добавить. Вики и README обновлены.
* **Антивирус:** `SECURITY.md` и вики — почему ругается, как запускать из исходников, официальный ADB и отчёт о ложном срабатывании. Внутренние детали подписи убраны из публичного релиза.
* **Проверка:** 83/83 тестов.

## 2.7.20 — 09.12.2026

* **`edgelight`:** включает `support_notification_light_app` и `support_custom_notification_light_app`, а если цвет кромки `none` — ставит `blue`. В логах `NotificationService` для exteraGram уже видно `isSpecialLightCase, isInList: true`; оставались только мастер-переключатели и цвет.
* **Важно:** кромка рисуется только в doze (экран выключен, AOD), а не на включённом/заблокированном экране. После блокировки подождите 2–3 секунды.
* **Проверка:** 83/83 тестов.

## 2.7.19 — 09.12.2026

* **`edgelight` теперь включает мастер-переключатели кромки и AOD:** `oplus_customize_aod_curved_display_notification_switch`, `oplus_customize_aod_display_notification_msg_switch`, `aod_curved_notification_switch`, `Setting_AodSwitchEnable`. Без них список приложений не давал эффекта.
* **После `enable` нужен ребут** (или `edgelight -Action restartui`) — ColorOS читает список и переключатели при старте. `status` показывает состояние переключателей.
* **GUI Plus Key исправлен:** удержание честно подписано как **Gemini**, а не Circle/MiCTS. Circle на CN требует постоянного root + LSPosed; MiCTS — только триггер.
* **Проверка:** 83/83 тестов.

## 2.7.18 — 09.12.2026

* **Новый `edgelight`:** включает мессенджеры в «Световой сигнал на кромке» и AOD на CN ColorOS. Список приложений хранится в `Settings.Secure → settings_special_lights` (JSON, компонент `com.oplus.notificationmanager`); команда добавляет пакеты для пользователей 0 и 999, делает бэкап и умеет восстанавливать.
* **Экспериментально:** ColorOS может фильтровать по типу уведомления. После `edgelight -Action enable` откройте «Настройки → Главный экран → Световой сигнал на кромке» и проверьте приложения; AOD-иконки на части сборок используют тот же список.
* **Lenovo Legion / ZUI:** официально не поддерживается — нет профиля и базы пакетов; в вики добавлено предупреждение не запускать `debloat`/`globalize` на ZUI.
* **Проверка:** 83/83 тестов.

## 2.7.17 — 09.12.2026

* **Каталог снова обновляется.** Для GitHub-пунктов тулкит при каждой установке запрашивает `releases/latest`, сверяет URL с сохранённым в `*.apk.source` и перекачивает файл, если релиз сменился. Раньше он брал старый APK из `data\downloads` / `data\apk-cache` и не проверял новые версии.
* **Morphe:** стабильный 2.10.2 + новый пункт `Morphe Manager (dev/pre-release)` (2.11.0-dev.x). Если Morphe просит обновление на dev — это pre-release, а не «устаревший пакет».
* **MicroG RE:** добавлен пункт `MicroG RE (для Morphe)` — MorpheApp/MicroG-RE 7.5.0 (пакет `app.revanced.android.gms`). ReVanced GmsCore переименован и описан отдельно; `microG Services` помечен как только для прошивок без GMS.
* **Вики:** раздел про обновления Morphe/microG и про SAI/сторонние установщики (без Shizuku/root они всё равно показывают системный экран установки).
* **Проверка:** 83/83 тестов.

## 2.7.16 — 09.12.2026

* **Исправлена диагностика белого окна установки.** «App installed / App updated» — это системный экран ColorOS, а не Fake Cross Profile Test. Проверено на обоих установщиках: `com.oplus.appdetail` (`InstallFinishActivity`, `layout_process_success`) и `com.android.packageinstaller`. В ночной теме `coui_color_label_primary` = `#e6ffffff` (белый), `coui_color_background_with_card` = `#ffffffff` (белая карточка) — белое на белом. Приложение этот экран не рисует и не может изменить.
* **Как убрать окно:** ставить APK через тулкит — `toolkit.cmd install -Path C:\path\app.apk` или кнопка «Установить .apk…» в GUI. `pm install` / `adb install` не показывают финальный экран вообще. Обновлены подсказки кнопок, каталог и [вики](wiki/08-troubleshooting.md).
* **Fake Cross Profile Test RU:** исправлена именно его собственная тёмная тема и добавлен русский; белое окно после установки APK к нему отношения не имеет. README форка и issue автора обновлены.
* **Проверка:** 83/83 тестов.

## 2.7.15 — 09.12.2026

* **Исправлена загрузка Fake Cross Profile Test RU.** Пункт каталога переведён с GitHub Releases на `raw.githubusercontent.com` (у части пользователей release-ассеты не открываются из-за редиректа на `objects.githubusercontent.com`). Плюс в `Get-CatalogFile` добавлен fallback на `curl.exe`, если `Invoke-WebRequest` не смог скачать файл — это помогает и остальным пунктам каталога.
* **Добавлено предупреждение о побочке:** на части прошивок после установки перестаёт адаптироваться полоска жестов (чёрная/белая) и пропадают некоторые вендорские настройки. Лечение — удалить приложение и перезагрузиться. Предупреждение есть в каталоге, подсказке кнопки и [вики](wiki/08-troubleshooting.md).
* **Проверено на OnePlus 16 / ColorOS 17:** побочку воспроизвести не удалось — настройки не менялись, полоска работала как обычно. Значит, зависит от прошивки/лаунчера; в вики добавлен разбор и recovery-рецепт.
* **Проверка:** 83/83 тестов.

## 2.7.14 — 09.12.2026

* **Fake Cross Profile Test теперь с русским языком и исправленной тёмной темой.** Каталог ставит сборку из форка [Faferer/fake-cross-profile-test](https://github.com/Faferer/fake-cross-profile-test/releases/latest): переведён весь экран (`values-ru`), вместо дефолтной темы вендора — явные `Theme.Material.Light` / `Theme.Material` (night), поэтому текст больше не белый на белом.
* **Та же подпись и имя пакета**, что у оригинала (universal test key), версия `1.1` (`versionCode 2`) — ставится поверх upstream-сборки и сохраняет эффект нативного установщика.
* **Сборка без Gradle** в форке: `build-apk.ps1` (aapt2 + оригинальный `classes.dex` + apksigner с `test-key`).
* **Проверка:** 83/83 тестов.

## 2.7.13 — 09.12.2026

* **Fake Cross Profile Test теперь видно в тулките.** В «Сервисе» появилась кнопка **«Нативный установщик APK (Fake Cross Profile Test) [ЭКСПЕРИМЕНТ]»** — она открывает каталог сразу с фильтром `#установщик`, где лежит нужный пункт с предупреждением. Плюс в каталоге появился кликабельный тег **`#установщик`**.
* **Исправлено состояние тегов каталога:** при открытии с заданным тегом подсвечивается именно он, а не `#все`.
* **Проверка:** 83/83 тестов.

## 2.7.12 — 09.12.2026

* **В каталог добавлен Fake Cross Profile Test** (`crossprofile`, пакет `com.android.cts.crossprofilepermissioncontrol`) — 50 КБ пустышка с подписью тестового ключа AOSP. На CN ColorOS она заставляет систему перейти на **нативный Android-установщик**: без рекламы, сканирования APK и китайских проверок. Это не root и не отключение антивируса, а баг вендора: система видит пакет, похожий на часть CTS, и частично откатывает свои модификации.
* **Пометка «ЭКСПЕРИМЕНТ»:** установка → перезагрузка; удаление + ребут обычно возвращают всё, но автор предупреждает, что часть изменений может остаться навсегда. Пункт не входит в рекомендованные и в авто-пресеты — только ручная установка из каталога (`apps -Install crossprofile`).
* **Проверка:** 83/83 тестов.

## 2.7.11 — 09.12.2026

* **Вики выросла на три раздела.**
  * **[Справочник команд (CLI)](wiki/09-cli-reference.md)** — все 60+ команд с реальными ключами, сгруппированные по задачам, плюс готовые сценарии: первый запуск, проверка после OTA, аварийный откат.
  * **[Если что-то сломалось](wiki/08-troubleshooting.md)** — разбор реальных поломок с устройства: чёрный экран после ребута (`appplatform` → SystemUI в цикле), «Загрузка не выполнена» в виджетах, пустые карточки Shelf, вернувшийся китайский поиск, «Среда устройства небезопасна» в аккаунте OPPO, пропавшие пуши, NFC на терминалах.
  * **[Plus Key и Circle to Search](wiki/07-pluskey-and-circle.md)** — боковая кнопка, два метода (`getevent` 0% CPU и `macrodroid` с автозапуском), что делать после перезагрузки и честный разбор, почему Circle на CN ColorOS 17 недоступен (MiCTS 2.x — Xposed-модуль, нужен LSPosed и постоянный root).
* **Оглавление вики и обе шапки README** получили ссылки на новые разделы; навигация сквозная между всеми девятью страницами.
* **`llms.txt` / `llms-full.txt`** дополнены новыми разделами и актуальным числом тестов — ИИ-поиск теперь видит справочник и разбор проблем.
* **Исправлена версия в `help`:** заголовок был захардкожен как «2.5» и не совпадал с `VERSION`. Теперь берётся из `VERSION`, а переводимая часть строки вынесена в отдельный ключ — английская справка остаётся без кириллицы.
* **Проверка:** 83/83 тестов, синтаксис и UTF-8 BOM в порядке.

## 2.7.10 — 09.12.2026

* **Plus Key: удержание теперь открывает Gemini, а не MiCTS.** `MiCTS` с версии 2.x — Xposed-модуль (`io.github.libxposed.service.XposedProvider`): без LSPosed он не может вызвать оверлей Circle, а LSPosed требует постоянного root, которого на OnePlus 16 нет. Удержание отдано приложению Gemini (`com.google.android.apps.bard/.shellapp.BardEntryPointActivity`) — оно запускается обычным `am start` и работает без root.
* **Проверено на OnePlus 16:** Gemini открывается и держит сессию; одно нажатие = скриншот, двойное = Google, удержание = Gemini. Диагностика `pluskey -Action status` показывает наличие Gemini вместо MiCTS.
* **Убрано подтверждение запуска ColorOS** (`app_start_confirm_rus_enable=0`), из-за которого Gemini при каждом старте спрашивал разрешение.
* **Обход AppDetail при установке APK**: `Install-LocalApkFile` при активном Temp-Root ставит через `su -c pm install`, поэтому китайский AppDetail больше не перехватывает установку своим экраном «Install».
* **VERSION приведён в соответствие** — файл отставал и показывал 2.7.4 при коммитах 2.7.5–2.7.9.

## 2.7.9 — 09.12.2026

* **КРИТИЧНО: `com.oplus.appplatform` переведён в `keep`.** Без него SystemUI падал в цикле (`SecurityException: Failed to find provider com.oplus.appplatform.settings`, 416 падений подряд), экран оставался чёрным и не реагировал на касания. Это и была «китайская херня» после перезагрузки.

## 2.7.8 — 09.12.2026

* **Shelf-карточки: в `keep` добавлены `com.oplus.metis`, `com.oplus.obrain`, `com.oplus.matrix`, `com.nearme.instant.card`.** Их удаление ломало провайдер `com.oplus.advice.settings.combine.external.ums` (`Unknown authority`), из-за чего левый экран и пикер карточек оставались пустыми.

## 2.7.7 — 09.12.2026

* **Виджеты: `com.oplus.aiwidgets` и `com.oplus.smartengine` переведены в `keep`.** Деблоат их отключал, отсюда «Загрузка не выполнена» и пустой пикер виджетов. Также в `keep`: `com.oplus.ohome`, `com.oplus.customize.coreapp`, `com.heytap.accessory`.

## 2.7.6 — 09.12.2026

* **Установка APK через root в обход AppDetail**, чтобы диалог китайского установщика не блокировал `-Install`.

## 2.7.5 — 09.12.2026

* **Каталог: MiCTS и сторонние установщики.** Добавлены Universal Installer (`app.pwhs.universalinstaller`), App Manager и Package Manager (SmartPack).
* **`pluskey -Action status`** показывает MiCTS/ассистента/доступ к экрану; в GUI появились кнопки «диагностика Circle» и «гайд Circle»; в вики разобраны все четыре варианта Circle с честным итогом по Android 17.

## 2.7.4 — 08.12.2026

* **Новая категория каталога «Обои и темы» + команда `toolkit.cmd wallpapers [-Apply]`.**
  * Ставит FOSS-каталог обоев: **WallFlow** (Wallhaven/Reddit — поиск, скачивание, автосмена) и **Muzei** (живые обои с искусством) из F-Droid.
  * Автоматически **заменяет китайский магазин**: отключает `com.oplus.themestore` и ленту `com.heytap.pictorial` (ColorfulEngine и системный выбор обоев остаются).
  * Кнопка в GUI «Обои: каталог (WallFlow/Muzei) + замена CN», справка и EN-переводы.
* **Theme Store CN — урезанный стаб**: в APK нет ни одной нативной библиотеки (`libconscrypt_jni.so` отсутствует), поэтому его онлайн-загрузка не работает в принципе; заменяется каталогом.
* **Проверено на OnePlus 16:** WallFlow открывается (русский), встроенные «Классические/ColorOS» и выбор фото из галереи работают после отключения Pictorial.

## 2.7.3 — 08.12.2026

* **Починены обои ColorOS.** Причина: `com.heytap.colorfulengine` (движок живых обоев и виджетов) был удалён, и система свалилась на дефолтные живые обои `com.android.wallpaper.livepicker/...MoonWallpaperService`. Пакет восстановлен (`cmd package install-existing com.heytap.colorfulengine`).
* **`com.heytap.colorfulengine` переведён в `keep`** (`packages.csv`): «НЕ удалять и не отключать — без него ломаются живые обои и часть виджетов ColorOS». Раньше он был `recommend=1 disable` и мог снова пропасть при чистке.
* **Как вернуть свои обои:** Настройки → «Обои и стиль» → выбрать свои (после восстановления движка живые/темные обои снова доступны). Система сама прежние обои не восстанавливает.
* **Проверка:** 83/83 тестов, архив 2.7.3.

## 2.7.2 — 08.12.2026

* **Plus Key: второй метод — MacroDroid (переживает перезагрузку).** Теперь `pluskey` — это выбор из двух режимов:
  * `-Mode getevent` (по умолчанию) — наш ADB-демон: 0% CPU, `Wake Locks size=0`, до перезагрузки.
  * `-Mode macrodroid` — MacroDroid стартует сам после ребута, поэтому кнопка работает без Shizuku и ПК. Тулкит проверяет MacroDroid и `READ_LOGS`, выдаёт право через root (если Temp-Root активен) и кладёт пошаговую инструкцию в `/sdcard/PlusKey/MacroDroid.txt`.
  * Команды: `pluskey -Mode macrodroid -Action status|prep|guide`. Кнопка в GUI: «Plus Key: метод MacroDroid (переживает ребут)».
  * Для пользователей без root: `READ_LOGS` выдаётся через aShell + Shizuku (как в известном гайде), но тулкит дополнительно подсказывает **вернуть** тумблер «Disable system optimization» после выдачи — в исходном гайде это не сделано.
* **Уточнение ограничений:** Android 17 блокирует `pm grant READ_LOGS` из обычного ADB (`Neither user 2000 nor current process has GRANT_RUNTIME_PERMISSIONS`), поэтому без root нужен aShell/Shizuku, а с Temp-Root тулкит выдаёт право сам.
* **Проверка:** 83/83 тестов, архив 2.7.2.

## 2.7.1 — 08.12.2026

* **Левый экран, поиск, ColorGoogle и ColorfulEngine — исправлено по живой проверке на OnePlus 16:**
  * **Левый экран теперь реально включается.** Причина пустого экрана: `assistant_space_enable=0` + `key_com_coloros_assistantscreen=0` (тулкит сам их выключал, добивая Breeno). `shelf -Mode cn`/`off` теперь пишут эти флаги через `Set-ShelfSpaceFlag`. Проверено: свайп вправо с первой страницы открывает рабочий экран на русском («Мои сервисы», «Добавление виджетов»).
  * **Глобальный Shelf не ставится и это не лечится root'ом.** `pm install -r -d AssistantScreen.apk` даёт `INSTALL_FAILED_VERSION_DOWNGRADE`: китайская версия `170000045` новее глобальной `17000055` и система не даёт откатить системный образ даже с `su`. Тулкит говорит это прямо.
  * **Поиск при свайпе вниз.** Причина китайского: `com.heytap.quicksearchbox` имеет `priority=1`, глобальный — `0`. Настройки ленты (`key_online_search_items_all_closed`, `featured_info`, `promotion`) и отключение `WebActivity`/`MultiSearchHomeActivity` **не убирают** блок Discover — он рисуется внутри `SearchHomeActivity`. Рабочее решение: отключить CN-пакет; тогда свайп открывает Google на русском. Проверено вживую. Но кнопка «Поиск» на рабочем столе принадлежит CN-пакету, поэтому вместе с ним исчезает — это компромисс, и тулкит его озвучивает.
  * **ColorGoogle.** `start` теперь сам выставляет `desktop_search_google=true` в `home_hold_cts.xml` (иначе агент поднимается с `enabled=false`). Проверено: агент `pid`, `enabled=true`, `redirects` растёт. Добавлены `-Action on|off`. Для работы нужен Google app (Velvet): без него агент пишет `unable to resolve GLOBAL_SEARCH pkg=com.google.android.googlequicksearchbox`.
  * **Google app / Gemini / Lens.** `GoogleVelvet_CTS.apk` (316 МБ), `GoogleGemini.apk`, `GoogleLens.apk`, `ColorfulEngine.apk` ставятся из Global Pack. Google app назначен `android.app.role.ASSISTANT` и добавлен в Doze whitelist (`circle`).
  * **ColorfulEngine** — это движок виджетов и живых обоев ColorOS (`com.heytap.widgetengine.*`, `CwpAidlService`), а не темы значков. Включён обратно; значки меняет тема/лаунчер, не он.
  * **Проверка:** 83/83 тестов, `tools\pack.ps1` зелёный, архив 2.7.1.
  * **Реклама на экране установки APK — вырезана.** Блок «大家还下载» рисовала страница `com.oplus.appdetail/.model.finish.InstallFinishActivity` (плюс снова активный `com.heytap.market`). Отключены: `com.heytap.market`, `com.oplus.appdetail`, `com.oplus.appplatform`, `com.oplus.contentportal`, `com.android.adservices.api`, `com.oplus.matrix`, `com.oplus.obrain`, `com.oppo.ctautoregist`, `com.heytap.vip`, `com.oplus.gleanerservice`, `com.heytap.openid`, `com.heytap.tas`. Минус-экран и выбор виджетов после этого проверены — работают.
  * **Клавиатура OPPO/Breeno (`com.oplus.keyboard`) удалена** (дефолт — Gboard). Добавлена в базу как `uninstall` с пометкой «только при наличии другой».
  * **Merge PR #5 (vivo OriginOS, 20 групп пресетов, фиксы).** Ветка автора не была ребейзнута на v2.7.1 и откатывала Plus Key, клавиатуру, `pantanal`. Смержено как `git apply --3way` его чистого диффа с исключением откатов; после — восстановлена обвязка `pluskey` в `toolkit.ps1`/`gui.ps1`/i18n.
  * **Выбор виджетов («Загрузка не выполнена») — исправлено.** Шторка «Виджеты» — это `com.coloros.assistantscreen`/CardStoreActivity, и ей обязателен `com.oplus.pantanal.ums` (провайдер `cardservice`). Теперь `pantanal.ums` помечен `keep`, `assistantscreen` — не рекомендуется к удалению. Восстановление: `pm install-existing com.oplus.pantanal.ums`. Проверено: список виджетов снова грузится.
  * **Plus Key: удержание → Circle to Search (MiCTS).** Удержание запускает MiCTS (`com.parallelc.micts`), который через VIS поднимает Circle to Search. В логе подтверждено: стартует `com.google.android.apps.search.lens.LensientActivity` (Omni), на экране появляется оверлей с рамкой выделения. Нужно: MiCTS установлен, Google — ассистент по умолчанию (`cmd role add-role-holder`), выдано «Доступ к данным экрана» (`READ_SCREEN_CONTEXT`). Демон сам проверяет/назначает роль Google. Если MiCTS нет — открывается Google. Google app, Gemini и Lens ставятся из Global Pack; Google app добавлен в Doze whitelist (`circle`).
  * **Plus Key: исправлен pid-файл.** После запуска демона от root оставался root-owned `/data/local/tmp/pluskey.pid`, и shell-демон не мог его записать (дубли, `start.sh` не видел процесс). Теперь `Start/Stop` чистят pid-файл через su при необходимости, а демон пишет pid не падая.
  * **Plus Key: запуск без ПК (`pluskey -Action persist`).** Демон теперь перезапускает `getevent` при падении и не допускает дублей. `persist` кладёт `/sdcard/PlusKey/start.sh` + `README.txt` и копию демона; после ребута кнопка поднимается без компьютера: `rish -c "sh /sdcard/PlusKey/start.sh"` (Shizuku) или MacroDroid по `Device Boot`. Проверено на OnePlus 16: остановили демон, подняли через `start.sh` от shell — один экземпляр, повторный вызов идемпотентен, `getevent` сам восстанавливается после `kill -9`. Нагрузка в простое: 0.0% CPU, Wake Locks `size=0`, ~8 МБ RAM.

## 2.7.0 — 07.12.2026

* **Независимость от одного GitHub-репозитория, выбор левого экрана/поиска и честный отчёт по остаткам:**
  * **Мультиисточник APK (`config\apk-sources.json`, `lib\apps.ps1`).** Вместо захардкоженного `Tsifrokayf/ColorOS-Globalizer` — цепочка источников по приоритету: **своя папка `data\user-apks`** → **кэш `data\apk-cache`** → Global Pack → F-Droid → GitHub Releases → прямые ссылки. Первые два работают **офлайн**: пользователь может положить APK сам (`toolkit.cmd apksources -Import "D:\apk"`), и замена не зависит от чужого репозитория. Если индекс Global Pack недоступен — это предупреждение, а не ошибка: FOSS/Google-аналоги и локальные APK продолжают работать. Добавлены `Show-ApkSources`, статус индекса (`data\apk-index-status.json`) и авто-кэширование скачанного.
  * **Левый экран — теперь выбор пользователя (`lib\shelf.ps1`, `toolkit.cmd shelf -Mode cn|global|off`).** `cn` — оставить китайский (снимаются ограничения фона), `global` — поставить глобальный OnePlus Shelf (`AssistantScreen.apk`), `off` — убрать совсем (включая карточку Breeno). Живая проверка показала: китайская версия `170000045` новее глобальной `17000055`, поэтому `global` требует Temp-Root — тулкит говорит это прямо, а не ломает экран.
  * **Поиск при свайпе вниз (`lib\search.ps1`, `toolkit.cmd globalsearch -Mode global|google|off`).** Найдена причина китайского текста: поиск обслуживает `com.heytap.quicksearchbox` (`/product/priv-app/GlobalSearch`). Глобальный `com.oppo.quicksearchbox` в Global Pack есть, но **у него нет кнопки на рабочем столе** — поэтому тулкит теперь проверяет `Test-LauncherVisible` и **не отключает китайский пакет**, если это уберёт кнопку «Поиск» (проверено вживую: отключение убирало кнопку, пришлось вернуть). Вместо этого он честно предлагает режим `google` или `off`.
  * **Отчёт «Что китайское ещё осталось» (`config\cn-alternatives.json`, `lib\leftovers.ps1`, `toolkit.cmd leftovers [-Json]`).** Показывает активные CN-пакеты, **где пользователь их видит** и чем заменить; делит на «заменить / отключить / нужны для работы / нет данных». Уже глобализованные 1:1 пакеты (Калькулятор, Погода, Заметки, Часы…) и фоновый системный шум (`com.oplus.nas.*`) в отчёт не попадают.
  * **GUI («Сервис»):** кнопки «Левый экран: китайский / Shelf / убрать», «Поиск при свайпе вниз», «Что китайское ещё осталось», «Источники APK».
  * **Исправлено по пути:** `Get-ApkCacheDir` больше не затирает `Get-IconsDir`; `Update-GlobalPackIndex` не выбрасывает исключение при недоступном источнике; EN-переводы для всех новых строк (в EN-режиме нет кириллицы).
  * **Проверка:** 80/80 юнит-тестов, `tools\pack.ps1` (синтаксис + UTF-8 BOM) зелёный; на живом OnePlus 16 глобальный `GlobalSearch.apk` установлен через `su` (`Success`), китайский поиск отключён и возвращён, рабочий стол цел.

## 2.6.2 (в разработке) — 07.12.2026

* **Удаление китайщины с root, а не только отключение (главный фикс этого дня):**
  * **Корень бага:** `lib\scan.ps1` включал `$script:UninstallRestricted` по одной лишь версии Android (`sdk >= 37`), без учёта root. Из-за этого на Android 17 даже с активным `su` тулкит уходил в ветку «только отключить», и **59 пакетов остались `disabled`, а не удалёнными**. Проверено на OnePlus 16: `su -c 'pm uninstall -k --user 0 …'` даёт `Success` и пакет уходит из профиля.
  * В `lib\scan.ps1` добавлен `$script:HasRoot`, сообщение теперь честно разделяет «Android 17 + root: удаляются из профиля» и «Android 17 без root: только отключаются».
  * В `lib\debloat.ps1` добавлен `Test-UninstallAllowed` (разрешает `Remove` при root), `Get-Eligibility`/`Get-DefaultAction` используют его вместо сырого `UninstallRestricted`.
  * `Remove-PackageSafe` при Android 17 + root теперь пробует `pm uninstall -k --user 0` через `su`, и только если прошивка отказала — откатывается на `pm disable`.
  * Повторный прогон **доудаляет уже отключённые** пакеты (`уже отключён — удаляю из профиля`) — раньше такие строки пропускались, поэтому второй запуск ничего не чинил.
  * **`Get-KeepMap` защищает пакеты глобальных аналогов 1:1** (`Калькулятор`, `Компас`, `Погода`, `Файлы`, `Диктофон`, `Заметки`, `Часы`, `Панель`, `AssistantScreen`) — их нельзя ни удалять, ни отключать, они обновляются через `globalstock`. На не-ColOROS профилях работает резервный список (функция `Get-GlobalStockReplacements` грузится позже `scan.ps1`).
  * `post-ota` (`lib\globalize.ps1`) тоже больше не считает root-удаление запрещённым.
  * **Alipay:** `com.eg.android.AlipayGphone` переведён в `recommend=0` — больше не попадает в рекомендуемую очистку по умолчанию (пользователь просил его сохранить; отметить галочкой всё ещё можно).
  * В `config\packages.csv` добавлены 21 CN-служба, которых не было в базе и которые держали фон: `com.heytap.mcs`, `com.heytap.openid` (рекламный ID), `com.oplus.onetrace`, `com.oplus.obrain`, `com.oplus.lfeh`, `com.oplus.qualityprotect`, `com.oplus.postmanservice`, `com.oplus.dmp`, `com.oplus.locationproxy`, `com.oplus.eid`, `com.oplus.pay`, `com.coloros.securepay`, `com.oplus.smartengine`, `com.coloros.sceneservice`, `com.heytap.colorfulengine`, `com.heytap.quicksearchbox`, `com.oplus.ambientlightseedling`, `com.oplus.appsense`, `com.oplus.gleanerservice`, `com.oplus.matrix` — все сверены с официальными вердиктами UAD (`Recommended`/`Advanced`).
  * **Рабочий стол ColorOS:** новая функция `Invoke-BreenoCardClean` (`lib\smartads.ps1`, вызывается из `smartads -Apply`) убирает карточку «Рекомендации Breeno» и китайский виджет погоды. Ключ оказался не в `launcher.db`, а в `shared_prefs\GroupCardSharedPreferences.xml` (`BREENO_ADVICE_SWITCH_STATUS`, `METIS_ENHANCE_STATUS`, `DEEP_THINKER_ENHANCE_STATUS`), флагах `card_added` / `breeno_us_card_added` в `com.android.launcher_unique_shared_prefs.xml` и кэше `app_card\com.nearme.quickapp.weather`; плюс выставляются `breenoSwitch`, `assistant_space_enable`, `settings_personalize_recommendations`. Перед правкой делается резервная копия в `/data/local/tmp/launcher-clean-*`.
  * **Живая проверка на OnePlus 16 (`PYB110_17.0.0.134(CN01)`, Android 17):** `debloat -Apply` → **59 из 59 удалено** (`installed=0` для `com.heytap.browser`, `com.taobao.taobao`, `com.opos.ads`, `com.oplus.statistics.rom` и др.), глобальные 1:1-аналоги остались целы, `smartads -Apply` убрал Breeno-карточку и CN-погоду с рабочего стола. Все 77 юнит-тестов проходят.

* **Temp-Root (`Stellar` + `SukiSU Nova` + `Shark-en`), фикс GKI-парсера и межбрендовый фильтр `transfer`:**
  * В `config\catalog.json`, `config\names.json`, `Show-RootInfo` и `Gui-RootGuideDialog` добавлены **`Stellar`** (`roro2239/Stellar`), **`SukiSU Nova`** (`SukiSU-Nova/SukiSU-Nova` со встроенным `NyaZygisk`/`SUSFS`) и **`Shark-en`** (`kpgc10kai/Shark-en`, OneClick Temp-Root без разблокировки загрузчика).
  * Живая проверка **Temp-Root (`Stellar` + `SukiSU Nova` + `Shark-en`) и Root-патча на реальном OnePlus 16 (`PYB110_17.0.0.134`)**:
    * В `lib\rootmod.ps1` исправлено несоответствие ID (`android_cn_global_patch` вместо `op16_global_patch`), добавлена поддержка `/data/adb/modules_update/` (для Temp-Root без полного ребута), исправлен подсчёт всех bind-mount-ов в `Show-RootPatchStatus`, добавлен fallback `umount -l` в `Remove-RootPatch` и включение Android Auto (`com.google.android.projection.gearhead`) при активном `$Gms`.
    * Добавлен 1-кликовый запуск **`Stellar`** по USB ADB (`toolkit.cmd shizuku -Stellar [-Install] [-Start]` и переключатель «Режим Stellar» в окне Shizuku).
  * Исправлен парсер GKI (`Get-GkiKernelInfo` в `lib\device.ps1`): ядра вроде `6.18.21-android17-5-...` и `5.15.194-android13-8-...` теперь отображаются как `Android 17 / GKI 6.18` и `Android 13 / GKI 5.15`, а не `GKI 5` / `GKI 8`.
  * Проверено на двух реальных телефонах (`OnePlus 16 PYB110_17.0.0.134(CN01)` + `Xiaomi 13 Pro HyperOS 3.0 EEA`): в `lib\transfer.ps1` добавлены `com.xiaomi.mipicks`/`com.xiaomi.discover`/`com.oplus.appmarket`, а OEM-пакеты старого бренда автоматически помечаются `[OEM]` и снимаются с выбора по умолчанию.
  * Расширена Вики (`docs\wiki\01-glossary-root-and-adb.md`, `03-coloros-17-and-colorgogle.md`, новый **`04-migration-and-root-guide.md`**), `docs\unlock.md` / `unlock.en.md` и встроенная **`Gui-WikiDialog`** (5 вкладок): добавлены инструкции по `Stellar + SukiSU Nova + Shark-en`, разбор **EDL / `ocdt` / `abl` / `fastboot` vs `fastbootD`** и ARB/`qfuse`, советы по **SberPay / Mir Pay** и полный гид по переезду без root.
  * **Живая проверка безрутового сценария на OnePlus 16 + Xiaomi 13 Pro и UX-апгрейд:**
    * **ColorOS 17 `Smart Shield` (`com.oplus.appdetail`):** на Android 17+ (`$sdkInt -ge 37`) пакет `com.oplus.appdetail` намеренно остаётся включённым (чтобы не исчезала кнопка «Установить» при установке APK); в Вики и консоли добавлено чёткое разделение «что тулкит нажимает по ADB сам, а где требуется ручной тап на экране телефона» (`Install Google Services`, `Smart Shield`, USB-отладка, `One-click root`).
    * **`ColorGoogle` (`Start-ColorGoogleAgent`):** переход на `setsid -d app_process` и раздельный статус — убран 65-секундный таймаут ADB (запуск отрабатывает мгновенно).
    * **Отказоустойчивость ADB и кэш имён (`lib\core.ps1`, `lib\globalize.ps1`):** повтор при кратковременном `device not found`, отсечка `app_name`, точный подсчёт шагов без ложных сообщений `уже отключены` после `state: default`, +`Alipay` / `Doubao AI` / `OnePlus Member` в `config\names.json`.
    * **Каталог приложений (`lib\apps.ps1`, `lib\core.ps1`, `lib\gui.ps1`):** установка поверх устаревшей версии (`-r`) сохраняет данные, а попытка поставить версию ниже уже стоящей на телефоне (`INSTALL_FAILED_VERSION_DOWNGRADE`) не ломается и вежливо оставляет более новую версию.
    * **Окно переноса (`Gui-TransferDialog`):** добавлены иконки приложений (PNG из локальных `.apk` + цветные бейджи), строка **Фильтр**, кнопки **«Выбрать все» / «Снять все» / «Снять OEM/плагины»** и подробное объяснение разницы между Методом 1 («чистая переустановка APK+OBB без `/data/data`») и Методом 2 (`с root`).
    * **Глубокий деблоат предзагрузок `/my_stock/del-app/` и `packages.csv` (`lib\scan.ps1`):** исправлено ложное определение обновлённых и предзагруженных OEM-приложений ColorOS (`HeyTap Music`, `Theme Store`, `Game Center`, `OPPO Store`, `Quick Games`, `Book Mall`) как «установленных пользователем вручную»; добавлены `tv.danmaku.bili` (`Bilibili`), `com.heytap.yoli`, `com.oneplus.bbs`, `com.oneplus.member`, `com.oplus.tips`, `com.oplus.aimemory`, `com.oplus.aipaper`, `com.oplus.aiwidgets`, `com.oplus.aiwriter`, `com.oplus.olc`, `com.oplus.pantanal.ums`, `com.oplus.riderMode`, `com.tick.service`, включены в рекомендуемую очистку `Breeno Speech`, `Pictorial` и `Redtea Roaming`.
    * **Глобальные стоковые аналоги 1:1 (`globalstock` / кнопка «Глобальные стоковые аналоги 1:1»):** автоматическая 1:1 замена китайских Калькулятора, Часов, Погоды, Файлов, Диктофона, Компаса, Боковой панели на глобальные OxygenOS/ColorOS APK из `Global Pack` (ставятся поверх по `-r` без root и без окна Smart Shield!), плюс Chrome/Календарь/Gboard/Fossify для ColorOS, Xiaomi HyperOS и vivo OriginOS.
    * **Мастер и частота экрана (`Gui-DisplayTweaksDialog`, `Gui-SetupWizardDialog`):** в Мастере добавлен выбор системного языка (`Не менять / ru-RU / en-US`), а `Авто-герцовка (LTPO)` отмечена как рекомендуемая (вместо фиксации `maxhz`).
    * **Эскалация `su` в Деблоате, отдельный `ИИ-промпт: Root / Temp-Root`, `AutoSystemBoost` и расширенная Вики по Temp-Root:**
      * В `lib\debloat.ps1` и `lib\scan.ps1` при активном `su` (включая `Temp-Root`) заблокированные на Android 17 системные пакеты (`state: default`: `com.opos.ads`, `com.oplus.olc`, `com.oplus.pantanal.ums`, `com.coloros.assistantscreen` Quick Glance и др.) автоматически отключаются через `su` (и сохраняются после перезагрузки). Добавлен пакет `com.coloros.colordirectservice` (`Breeno Touch`) в рекомендуемую очистку.
      * Разделены промпты для ИИ: **`Get-AiUnlockPrompt`** оставлен строго для разблокировки загрузчика, ARB/EDL и прошивки Custom/Global ROM, а новый **`Get-AiRootPrompt`** (`toolkit.cmd root -AiPrompt` и кнопка **«ИИ-промпт: Root / Temp-Root»** на вкладке Root и в `Gui-RootGuideDialog`) заточен под поиск рабочих методов Temp-Root/Root под конкретное ядро и патч безопасности.
      * В `config\catalog.json` добавлен опциональный root-модуль [`AutoSystemBoost`](https://github.com/krilikd-factory/AutoSystemBoost) для OnePlus, а в `docs\wiki\04-migration-and-root-guide.md` и `Gui-WikiDialog` подробно разжёваны `Stellar + SukiSU Nova + Shark-en`, почему OTA закрывают Temp-Root и почему версии Global APK для 1:1 замены «плавают» без root.

## 2.6.1 — 07.12.2026

**Единые шаблоны приложений (РФ + мир), фильтры «Разрешено / Запрещено» (PR #3 от `@SteelFr0st`) и настройка GitHub Security**

* **Единые шаблоны приложений (РФ + мир) и фильтры «Разрешено / Запрещено» (вклад `@SteelFr0st`, PR #3):**
  * Единый справочник `config\app-presets.json` (`14` групп: `ru_all`, `ru_banks`, `messengers`, `social_video`, `ru_telecom`, `ru_marketplaces`, `ru_gov`, `ru_retail_delivery`, `yandex_eco`, `ai_apps`, `travel_transport`, `fuel_auto`, `google_apps`, `vpn_proxy`) + `lib\presets.ps1` и `+275` имён в `config\names.json`.
  * Пакетное чтение реального статуса уведомлений (`Get-NotificationStateBundle`, `Get-NotificationDeniedAppOps`) и фона (`Get-BatteryStateMap` за 3 лёгкие команды: `deviceidle`, `appops query-op`, `am get-standby-bucket`).
  * Мгновенные фильтры **«Разрешено / Запрещено / Оптимизировано»**, поиск, выбор группы, кнопка **«По профилю группы»**, защита критичных пакетов (`Test-IsBatteryProtectedPackage` + `StaticHardBlock`), единая точка восстановления (`-NoSnapshot`) и CLI `-Preset <id>`.
  * Исправлен сброс подсказок рекомендаций при `Apply-Language` (`Set-GuiText`), добавлены всплывающие подсказки `Set-UiTooltip` (RU + EN).
* **Безопасность и CI GitHub:**
  * Добавлена политика безопасности [`SECURITY.md`](../SECURITY.md), конфигурация [`.github/dependabot.yml`](../.github/dependabot.yml), включены **Private Vulnerability Reporting**, **Dependabot alerts / security updates** и **CodeQL Code Scanning** (`actions` + `csharp`), а в CI-пайплайн добавлена жёсткая проверка UTF-8 BOM и `config\app-presets.json`.

## 2.6.0 — 06.12.2026

**Поддержка vivo OriginOS 7 / Android 17 (PR #2), `OTA-Pulse`, `ColorGoogle`, Вики для новичков и обновление дизайна**

* **Поддержка vivo OriginOS 7 / Android 17 и исправления ядра (вклад `@SteelFr0st`, PR #2):**
  * Добавлен профиль `OriginOS 7` / `FuntouchOS`, защитный список `VivoHardBlock`, каталог `config\packages-vivo.csv` (`50+` безопасных кандидатов), разметка экрана уведомлений OriginOS 7, поддержка `-Fallback` в отладке уведомлений для Android 17 и пакетное чтение `appops` (`Get-AppOpsModesBatch`).
  * Исправлен баг переменной `$Args` -> `$Arguments` в `Write-AdbTrace`, добавлен кэш имён приложений (`Get-AppNames`) и флаг `-NoSnapshot` в `smartads`.
* **Вики для новичков (`docs\wiki\`) и кнопка «Вики» в интерфейсе (`Gui-WikiDialog`, `Gui-LocalOtaGuideDialog`, улучшенные ToolTips):**
  * Крупный UX-апгрейд всплывающих подсказок при наведении (`AutoPopDelay = 25 с`, ширина `420 px`, акцентная полоса и пометки `[Безопасно]` / `[Без root]` / `[Только Root]` на кнопках тулбара и вкладки `Root`).
  * Встроенная пошаговая инструкция **локального обновления ColorOS (.zip)** («Установить на устройство») + **фикс неактивной (серой) кнопки** (отключение Wi-Fi/сети -> системное приложение «Обновление программного обеспечения» -> очистка кэша и данных).
  * В гайдах Root добавлены ссылки с человеческими пояснениями на **[`ReZygisk`](https://github.com/PerformanC/ReZygisk)** (рекомендуемый стандарт) и **[`KriZygisk`](https://github.com/krilikd-factory/KriZygisk)** (форк для OnePlus / Android 17 / RU WebUI) с предупреждением ставить только один Zygisk.
* **Добавлены [`OTA Pulse`](https://github.com/RemuruSama/OTA-Pulse), [`Komi Store`](https://github.com/komi-store/komi-store) и [`ColorGoogle`](https://github.com/joeyandu/ColorGoogle) (`dev.evoker.homeholdcts`):**
  * `Komi Store` (`zed.rainxch.githubstore`, бывший GitHub Store): витрина и установка в 1 клик релизов с GitHub / Codeberg / Forgejo.
  * `OTA Pulse`: официальные OTA OnePlus/OPPO/realme, проверка ARB до прошивки и извлечение `init_boot/boot.img` по HTTP range без скачки 8 ГБ.
  * `ColorGoogle` (активен строго на CN ColorOS 16/17): перенаправление кнопки рабочего стола `Search -> Gemini / Google Search` по ADB (`toolkit.cmd colorgoogle [-Action status|start|stop]`) + совместимость с 4PDA-сборкой `ColorGoogle-16.3.0-Gemini-Search.apk`.
* **Точная обработка `ColorOS 17` / Android 17 и визуальное обновление GitHub (`README`, `FUNDING.yml`, Releases):**
  * Обработка `Package ... new state: default` в `Format-AdbError`, ручной фикс «Экран -1» / Quick Glance при отказе `feed_off`, перевод примечаний в `Invoke-PackageToggleBatch` и чёткий чеклист (`Отладка по USB` + `Передача файлов` обязательны).
  * Новые SVG-баннеры (`assets\readme-banner.svg`, `assets\icon.svg`), единое оформление `README` / `Sponsor this project` и двуязычных заметок релиза.

## 2.5.5 — 06.12.2026

**Передача ADB в `Morphe Desktop` через `PATH` и автоскачка Google Platform-Tools при отсутствии `adb.exe`**

* **Morphe Desktop больше не показывает «Нет ADB» при запуске из тулкита (`Export-AdbToProcessEnv` в `lib\core.ps1`, `lib\apps.ps1`):**
  * Перед запуском ПК-инструментов (`.jar`) тулкит подставляет папку с найденным `adb.exe` (например, соседнюю `platform-tools\`) в начало `PATH`, а также `ANDROID_HOME` / `ANDROID_SDK_ROOT` в текущем процессе — `Morphe Desktop` сразу видит подключённый телефон.
* **Автоскачка официального Android SDK Platform-Tools (`Find-Adb` в `lib\core.ps1`):**
  * Если на чистом ПК в GUI вообще не найден `adb.exe`, тулкит предлагает в один клик скачать `platform-tools-latest-windows.zip` с `dl.google.com` и распаковать его в папку программы.

## 2.5.4 — 06.12.2026

**Исправлено обнаружение Java 21+ после установки Eclipse Temurin MSI (`Morphe Desktop`)**

* **Надёжный поиск `javaw.exe` 21+ без перезапуска тулкита (`Resolve-JavaExeForJar` в `lib\apps.ps1`):**
  * Подтягивает свежий `PATH` из реестра Windows (`Machine`/`User`), проверяет ветки реестра `Adoptium/JavaSoft/Microsoft/Zulu` и `C:\Program Files\Eclipse Adoptium\*\bin`.
  * Читает файл `release` (`JAVA_VERSION`) или запускает `java.exe -version` через `ProcessStartInfo` с перехватом stderr (без падения `NativeCommandError` при `$ErrorActionPreference = 'Stop'`) и не останавливается на старой Java 8/11, если рядом установлена Java 21+.
  * ПК-инструменты каталога (`Morphe Desktop`) теперь запускаются и без подключённого по ADB телефона.

## 2.5.3 — 06.12.2026

**Апгрейд Root-патча (анти-HANS / 8-путевой GMS) и защита новичков от двойного таймаута ADB (`65 с`)**

* **Анти-двойное зависание и переиспользование снимка пакетов (`New-RestorePoint`, `Invoke-DebloatPlan`, `Invoke-Adb`):**
  * Точка восстановления теперь возвращает уже прочитанные списки `Installed` / `Disabled` прямо в `Invoke-DebloatPlan`, убирая 2 лишних прохода `pm list packages --user 0` при каждом применении.
  * При таймауте / обрыве USB внутри `New-RestorePoint` операция не зависает повторно ещё на 65 секунд на втором `Get-PackageSet`, а автоматически пробует `adb reconnect` и сразу показывает понятный чеклист (`Разблокировать экран` -> `USB: Передача файлов` -> `Отключить мониторинг разрешений` -> `Отключить тайм-аут авторизации ADB`).
* **Точная диагностика `unauthorized` и `offline` при нажатии «Найти» (`Get-AdbDeviceDiagnostics`, `Format-AdbError`):**
  * Вместо сухого «Телефон не найден» и непонятных системных ошибок (`SecurityException`, `WRITE_SECURE_SETTINGS`, `adb не ответил за 65 с`) тулкит на русском и английском объясняет, висит ли на экране запрос «Разрешить отладку по USB» или кабель отвалился в `offline`.
* **Улучшения Root-патча (включены из `2.5.2`):**
  * 8-путевой `sed`-патч `unlock-cn-gms` (`/my_bigball`, `/my_heytap`, `/my_product`, `/product`, `/vendor`, `/system`), патч `oplusfeature.region_cn.com.oplus.battery.xml` (анти-HANS + Doze-сеть) и опциональная галочка Global-фич (`com.oppo.features_allnet_android.xml` -> `oppo.version.exp`, `Autofill`, `Lens`, `Assistant`, `Wi-Fi 7`) без тяжёлых чужих APK, сноса программ и подмены модели.

## 2.5.2 — 06.12.2026

**Апгрейд конструктора Root-патча (`lib\rootmod.ps1`): анти-HANS пуш-фикс, 8-путевой `unlock-cn-gms` и Global-фичи ColorOS**

* **8-путевой точечный `unlock-cn-gms` вместо перезаписи одного файла:**
  * Скрипт `apply.sh` теперь ищет оригинальные XML на всех возможных разделах (`/my_bigball`, `/my_heytap`, `/my_product`, `/product`, `/vendor`, `/system`), копирует оригинал и вырезает `cn.google.services` / `services_updater` через `sed` — без затирания заводских фич конкретной модели.
* **Анти-HANS и Doze-сеть (`oplusfeature.region_cn.com.oplus.battery.xml`):**
  * По умолчанию в собираемый Root-модуль добавлен точечный `bind-mount` патч, отключающий `oplus.software.hans_restriction` (агрессивный freezer уведомлений ColorOS) и `oplus.software.deviceidle_network_optimization`.
* **Новая опция «Global-фичи: Google Lens, Автозаполнение, Assistant, Wi-Fi 7» (`-ExpFeatures`):**
  * Корректно вставляет `oppo.version.exp`, `android.software.autofill`, `oppo.exp.default.browser`, `com.oplus.assistantscreen.google_play_exp` внутрь `<permissions>` файла `com.oppo.features_allnet_android.xml`, добавляет `oplus_google_lens_config.xml`, `ro.opa.eligible_device=true`, `ro.oplus.wifi.11be_disabled=0` и `persist.dbg.allow_ims_off=1` — без 1.3 ГБ чужих APK, без подмены названия устройства (`OnePlus 15T`) и без сноса пользовательских приложений.

## 2.5.1 — 06.12.2026

**Блок «Прошивки, разблокировка и Root» в Сервисе, список кастомных ROM, чистый EN/RU ИИ-промпт с мгновенным копированием и отказ от жёсткой привязки к PYB110**

* **Вкладка «Сервис»: выделен отдельный блок «Прошивки, разблокировка и Root» (`lib\gui.ps1`):**
  * Перегруженная 9-кнопочная секция «Поддержка» и «Программы» выровнены до **6 сбалансированных карточек** (~5–7 кнопок в каждой), что убирает вертикальную «дырку» при 2/3-колоночной вёрстке и выносит все прошивочные функции на видное место.
* **Поиск живых кастомных прошивок внутри окна «Проверить прошивки и кастомные ROM» (`Find-CustomRomCandidates`, `Gui-RomGuideDialog`):**
  * При открытии показывает найденные под кодовое имя телефона сборки **LineageOS** (официальный индекс), **crDroid OTA**, репозитории **GitHub** (с рейтингом ★) и прямые ссылки XDA / 4PDA с переходом по двойному клику и поддержкой `Get-RomFlashFlow` в EN и RU.
* **Ускорение, чистый EN/RU и надёжное копирование «Промпт для ИИ (Unlock / Root / ROM)»:**
  * Расширен сам промпт: добавлен 4-й раздел — подбор живых **кастомных прошивок (LineageOS, crDroid, PixelOS, xiaomi.eu)** и безопасный **переход CN -> Global ROM** (правила ARB, закрытия загрузчика и порядок Recovery -> Format Data -> sideload).
  * Полностью разделены EN и RU ответы в `Get-OnePlusArbStatus`, `Get-MultiVendorUnlockStatus` и `Get-AiUnlockPrompt` (кириллица больше не просачивается в английский промпт).
  * Убраны лишние 5 последовательных вызовов `getprop` и тяжелое сканирование словаря `Invoke-MsgScan` перед модальным окном; добавлена синхронизация активного телефона при переключении выпадающего списка (`SelectedIndexChanged`) и копирование через `Clipboard.SetDataObject(..., 8, 50)` — уведомление появляется мгновенно.
* **Снята жёсткая привязка к `OnePlus 16 PYB110` и `ColorOS-Globalizer` (`Show-RootInfo`, `Gui-RootGuideDialog`, `tools\romwatch.ps1`):**
  * На других моделях OnePlus/OPPO/realme/Samsung больше не показываются чужие предупреждения про `CVE-2026-98260 / PYB110` и сторонний `ColorOS-Globalizer`; корректно различается Global OnePlus (`OEM Unlock -> fastboot` без Deep Testing) и CN OPPO/OnePlus/realme (`Deep Testing`), а `romwatch.ps1` больше не подставляет `PYB110` по умолчанию при отсутствии аргументов.

## 2.5.0 — 06.12.2026

**Адаптивный перенос блоков (1–3+ колонки), сворачиваемая «История / ROM», автоустановка Java 21 для Morphe Desktop и вердикт разблокировки Bootloader**

* **Адаптивная сетка вкладок «Сервис» и «Root» (`lib\gui.ps1`):**
  * Вместо жёстко зафиксированных 2 колонок все карточки разделов помещены в переносимый поток (`FlowLayoutPanel WrapContents=true`): при растягивании окна или на широком мониторе карточки автоматически выстраиваются в 3 и более колонок, а при сужении — в 1 колонку.
* **Скрываемая панель «История телефона и ROM watch» (`Gui-ToggleHistoryPane`):**
  * Панель истории под живым логом по умолчанию свёрнута (живой вывод команд получает 100% высоты) и открывается/закрывается в 1 клик кнопкой **`История/ROM`** в шапке лога, кнопкой во вкладке **«Сервис»** или кнопкой **`✕ Закрыть`** на самой панели.
* **Единый экран выбора APK (`Анализ -> Установка`) и автоустановка Java 21 (`lib\apps.ps1`, `lib\gui-tools.ps1`):**
  * Убрано дублирование одиночного выбора APK в «Сервис»: кнопка открывает инспектор прав/подписи, причём установка разрешена всегда (даже если разбор манифеста дал предупреждение).
  * Для **`Morphe Desktop` (`.jar`)** при отсутствии или старой версии Java (< 21) тулкит предлагает скачать официальный установщик **Eclipse Temurin JRE 21 (`.msi`)** через Adoptium API и запустить мастер установки (или открывает страницу загрузки в браузере).
* **Технический вердикт разблокировки загрузчика и «Промпт для ИИ» (`Get-MultiVendorUnlockStatus`, `Get-AiUnlockPrompt`, `unlockprep -AiPrompt`):**
  * Читает аппаратные/системные флаги (`verifiedbootstate`, `flash.locked`, `ro.oem_unlock_supported`, `sys.oem_unlock_allowed`, `warranty_bit` Knox, регион CSC, ARB OnePlus) и выносит чёткий вердикт (честно отмечая ограничения серверных квот Xiaomi/Deep Testing).
  * Кнопка **«Промпт для ИИ (Root/Unlock)»** на вкладке `Root` (и в диалоге `unlockprep`) собирает всю телеметрию телефона (модель, код, ядро GKI, регион, флаги bootloader, ARB) и копирует в буфер обмена готовый подробный запрос для ChatGPT / Gemini / Claude / DeepSeek, чтобы ИИ дал пошаговый гайд именно под эту модель и версию ядра.

## 2.4.1 — 06.12.2026

**Фикс бэкапа APK на Android 14–17 (`base.digests: Permission denied`), видимая полоса разблокировки на `Root` и поиск по модели**

* **Исправлено предупреждение `копия APK не сохранилась (base.digests: Permission denied / skipping oat)` (`Backup-PackageApk` в `lib\debloat.ps1`):**
  * Вместо выгрузки всей папки `/data/app/.../` (где лежат системные `oat/` и закрытые SELinux-файлы `base.digests`) тулкит теперь вытягивает строго каждый `.apk` (основной и split-APK) по путям из `pm path`. Сторонние приложения больше не падают в запасное отключение и сохраняют полный бэкап для отката.
* **Исправлена видимость кнопок разблокировки и гайдов на вкладке `Root` (`lib\gui.ps1`, `lib\gui-tools.ps1`):**
  * На узких окнах и при масштабировании DPI вторая колонка с гайдами разблокировки могла уходить вправо за скроллбар: добавлена панель быстрого доступа прямо под баннером статуса (`Разблокировка + ARB`, `Гайды Root / Temp-Root`, `Прошивки: Unlock -> ROM`, `Поиск гайда модели (XDA)`), сам блок гайдов поставлен первым, а секции переносятся на новую строку автоматически (`WrapContents`).
  * Добавлено дублирование кнопок разблокировки / Root во вкладку «Сервис» и прямой поиск инструкций под конкретную модель телефона на XDA Forums и 4PDA.

## 2.4.0 — 05.12.2026

**Отдельная вкладка `Root`, реальная частота матрицы экрана, статус «Не требуется / До перезагрузки» и маршрут `ROM -> Разблокировка -> Прошивка`**

* **Выделенная вкладка `Root` (`lib\gui.ps1`):**
  * Все функции, требующие `su` (Конструктор Root-патча, Overlay / Google Discover bind-mount, Qualcomm EFS бэкап, Soft Reboot, Перенос `/data/data`, LSPosed-модули), а также подготовка к разблокировке (ARB, Deep Testing, гайды Root) перенесены из «Сервис» на отдельную вкладку `Root` с живым баннером статуса `su`.
  * Кнопки на обеих вкладках автоматически помечаются и отключаются с объяснением причины после анализа устройства (`[Нет Root]`, `[Не требуется]`, `[Только ColorOS]`).
* **Реальные твики экрана + срок действия и подсказки (`lib\analyzer.ps1`, `lib\gui-tools.ps1`):**
  * Убрано хардкодное «Принудительно 120 Гц»: `Get-DisplayCapabilities` читает `supportedModes` из `dumpsys display` и подставляет реальный максимум матрицы (например `90 Гц` на `OnePlus Nord CE` или `120/144 Гц` на флагманах), а для 60-герцовых экранов помечает «Не требуется».
  * У каждого твика и блока отмечено время жизни (`[Постоянно]`, `[До перезагрузки]` для Wi-Fi ADB и Shizuku, `[После OTA проверить]`, `[Однократно]`) и расширена всплывающая подсказка при наведении.
* **Умная применимость глобализации (`Get-GlobalizationStatus`, `lib\globalize.ps1`, `lib\extras.ps1`):**
  * Больше нет ложных сбоев вроде `supportIndicatorEntryMenu -> null` на Global OxygenOS или прошивках без китайских параметров: чеклист показывает статус `Применён` / `Не применён` / `Не требуется` / `Только ColorOS` и причину, а `search`, `power`, `apkcheck` и `ads` корректно пропускают отсутствующие ключи.
* **Маршрут `ROM Watch -> Разблокировка загрузчика -> Установка ROM` (`Get-RomFlashFlow`, `Gui-RomGuideDialog`, `tools\romwatch.ps1`):**
  * Если под устройство найдены кастомные прошивки или пользователь открывает раздел прошивок, тулкит ведёт по 2 этапам: сначала **Этап 1 (разблокировка загрузчика и правила бренда / ARB / Knox)**, затем **Этап 2 (пошаговая установка Recovery и `adb sideload`)** со ссылками на LineageOS Wiki / найденный ROM.
* **CN ColorOS Пуш-буст и обновлённый Circle to Search (`Invoke-CnPushBoost`, `Gui-CnPushBoostDialog`, `Show-CircleInfo`):**
  * Кнопка/команда `pushboost` без установки `CrossProfileTestApp`/`ACBridge` добавляет GMS и сторонние приложения в Doze whitelist + `RUN_ANY_IN_BACKGROUND`, отключает `settings_enable_monitor_phantom_procs` и `use_freezer` и напоминает про поломку пушей при клонировании Clone Phone, «замочек» в недавних и настройку ярлыков Gmail.
  * `Circle to Search` (`circle`) теперь автоматически вносит `com.google.android.googlequicksearchbox` в Doze whitelist и дополнен рецептом быстрого запуска на CN ColorOS 16/17 без лага 3–5 сек (`Key Mapper: Launch voice assistant -> MiCTS` + `Vivid N.G.`).

## 2.3.0 — 05.12.2026

**Калибровка Samsung One UI (`SM-A546E`) и OnePlus (`EB2103`), аудит неиспользуемых приложений (`unused` / Last Used) и Morphe Desktop (`.jar`)**

* **Распознавание Samsung One UI, CSC-региона и региона OxygenOS (`lib\device.ps1`):**
  * По данным реальных устройств и Support ZIP добавлена поддержка `ro.build.version.oneui` (`90000` -> `One UI 9.0`, статус `Совместимо`), кода региона Samsung CSC (`ro.csc.sales_code`, например `XME`) и региона OxygenOS (`ro.vendor.oplus.regionmark` / `ro.oplus.pipeline_key`).
  * В `lib\core.ps1` исправлен разбор `cmd overlay lookup` на прошивках, где пакет возвращает пустой `app_name` (устранено смещение подписей в кэше `labels-*.json`).
* **Samsung в Умной рекламорезке (`lib\smartads.ps1`, `lib\analyzer.ps1`):**
  * Добавлены реальные ad-SDK Samsung (`com.aura.oobe.samsung*` AppCloud, `knox.analytics.uploader`, `mapsagent`), промо-каналы уведомлений (`com.samsung.android.themestore`) и `com.samsung.android.app.spage` (`Samsung Free`) в очистку бокового экрана `feed_off`.
* **Аудит давно неиспользуемых приложений (`Get-AppUsageStats`, `Gui-UnusedAppsDialog`, `toolkit.cmd unused`):**
  * Читает `dumpsys usagestats` (`lastTimeUsed`, `appLaunchCount`), ставит «Никогда не открывалось» и самые давние программы первыми и позволяет безопасно удалить или отключить ненужное с бэкапом APK и точкой восстановления.
* **Карточка и кнопка `Morphe Desktop (.jar)` (`config\catalog.json`, `lib\apps.ps1`, `lib\gui.ps1`):**
  * Скачивает свежий универсальный `.jar` из `MorpheApp/morphe-desktop` и запускает внешний ПК-патчер (требуется Java 21+) прямо из вкладки «Сервис» или Каталога приложений.

## 2.2.0 — 05.12.2026

**Управление Shizuku по ADB, фикс `Performing Streamed Install`, поддержка `.apkm` (APKMirror) и переработанная 2-колоночная вкладка «Сервис»**

* **Менеджер Shizuku по ADB (`Get-ShizukuStatus`, `Invoke-ShizukuManage`, `Gui-ShizukuDialog`, `toolkit.cmd shizuku`):**
  * Показывает статус Shizuku (не установлен / остановлен / запущен), скачивает актуальный APK с GitHub (`RikkaApps/Shizuku`), устанавливает и запускает сервер через ADB (`start.sh` или `libshizuku.so`) без root.
* **Исправлен баг `Performing Streamed Install` при установке APK (`Invoke-Adb`, `Install-LocalApkFile`):**
  * `Invoke-Adb -AllowFail` больше не теряет `stderr` (теперь всегда видна точная причина вроде `INSTALL_FAILED_USER_RESTRICTED` или `INSTALL_FAILED_VERIFICATION_FAILURE` вместо голой строки `Performing Streamed Install`).
  * Добавлен автоматический fallback через `adb push /data/local/tmp/ -> pm install -r -d -t`, если прошивка обрывает потоковую установку.
* **Поддержка `.apkm` (APKMirror) и карточка APKMirror в Каталоге:**
  * Инсталлятор и Анализатор APK теперь напрямую принимают бандлы `.apkm` рядом с `.apks` / `.xapk` / split-папками.
* **Переработанная вкладка «Сервис» в GUI:**
  * Убраны дублирующие кнопки рекламы и мелкие блоки с «воздухом» (в т.ч. «Xiaomi» → **«Прошивки: ColorOS, HyperOS / MIUI и Часы»**); все функции аккуратно сбалансированы в 2 равные колонки.

## 2.1.0 — 05.12.2026

**ARB-чекер OnePlus, Матрица разблокировки всех брендов, Умная рекламорезка (`smartads`), Ускорение Каталога v6 + GCam + Подсказки**

* **Проверка Anti-Rollback (ARB) для OnePlus (`Get-OnePlusArbStatus`, интеграция `oparb.pages.dev`):**
  * Кэширует `Bartixxx32/OnePlus-antirollchecker/data/database.json` и при проверке (`check`, «Анализировать», «Подготовка к разблокировке») показывает текущий индекс `ARB` и предупреждение о риске кирпича перед откатом/OTA.
* **Расширенная матрица статуса разблокировки загрузчика (`Get-MultiVendorUnlockStatus`, `unlockprep`):**
  * Покрывает **OnePlus (CN vs Global + ARB)**, **OPPO / realme (`Deep Testing`)**, **Xiaomi / Redmi / POCO** (`HyperOS Bypass` + `MiUnlockTool`), **vivo / iQOO** (закрыт OEM -> путь Shizuku), **Honor (`MagicOS`)**, **Samsung Galaxy** (предупреждение Knox `0x1` e-fuse), **Pixel / Nothing / Motorola**, **RedMagic / Meizu / Lenovo**.
* **Умная рекламорезка без сноса Магазина, Браузера и обновлений (`lib\smartads.ps1`, `smartads`, `Gui-SmartAdsDialog`):**
  * Работает на **ColorOS, HyperOS, OriginOS (vivo), MagicOS (Honor) и Samsung**: отключает только системные флаги рекламы и чистые `ad-SDK`, точечно глушит **маркетинговые каналы уведомлений** (сохраняя загрузки/обновления/заказы) и при включении `-UiAuto` автоматически выключает рекламные тумблеры на экранах настроек (`UIAutomator`).
* **Каталог v6, ускоренный параллельный поиск и UI-подсказки:**
  * Параллельный онлайн-поиск (`RunspacePool`: F-Droid + IzzyOnDroid с ранжированием релевантности + GitHub `android apk`) и многопоточная догрузка PNG-иконок (`Invoke-CatalogIconsParallel`).
  * Добавлены **GCam Hub** (CelsoAzevedo — BSG MGC / BigKaka AGC / Shamim, `#camera`) и LSPosed-модули (`ColorOSNotifyIcon`, `MIUINativeNotifyIcon`, `Sumi`, `Status C17`, `HyperIsland`).
  * Контекстные всплывающие подсказки (**RU/EN + Dark/Light**, задержка `450 мс`) на элементах «Сервис» и в Магазине (`Откл. CN`, `Найти в сети`, `Иконки`, `Global Pack`).

## 2.0.0 — 05.12.2026

**IzzyOnDroid (~1 400 APK), Анализатор APK (Binary AXML), Инкрементальный бэкап DCIM, Чеклист глобализации (11 пунктов), Твики 0.5x/120 Гц/Wi-Fi ADB и Мульти-разблокировка загрузчика**

* **Живой индекс IzzyOnDroid (`Update-IzzyIndex`):** скачивание и кэширование индекса `index-v1.jar` (~1 400 FOSS-приложений в `data\izzy-slim.json` на 24 ч) в поиске Магазина v5 вместе с F-Droid, GitHub и Global Pack.
* **Каталог v5 без официального RuStore:** убран официальный APK RuStore и его источник; добавлены **[Morphe Patches](https://morphe-patches.software/)** (включая гайд для форка RuStore с вырезанной слежкой) и **[TikTok You](https://ttyou.app/kb/)** + полная EN-локализация.
* **Анализатор APK перед установкой (`Inspect-LocalApk`, `analyze`):** встроенный C# парсер бинарного `AndroidManifest.xml` (AXML) для `.apk` / `.apks` / `.xapk` до установки: показывает пакет, `versionCode`, `minSdk`/`targetSdk`, SHA-256 файла и подписи, опасные разрешения (`READ_SMS`, `BIND_ACCESSIBILITY_SERVICE`, `REQUEST_INSTALL_PACKAGES` и др.) и установленную версию на телефоне + кнопку «Установить на телефон».
* **Быстрый бэкап медиа с дозаливкой (`Invoke-MediaBackup`, `mediabackup`):** выгрузка `DCIM`, `Pictures`, `Documents`, `Download` с автоматическим пропуском уже скопированных на ПК файлов с тем же размером.
* **Чеклист твиков глобализации (11 пунктов) и Твики экрана/сети (`Gui-GlobalizeChecklistDialog`, `Gui-DisplayTweaksDialog`, `display`):**
  * наглядный статус 11 твиков (`Применён` / `Не применён`) и пакетное применение без root;
  * ускорение анимаций `0.5x` / `1.0x`, принудительные `120 Гц` / Авто, отключение китайского бокового экрана (`Breeno Feed` / `Mi Minus Screen`), открытие Параметров разработчика и `*#*#4636#*#*`, включение **Wi-Fi ADB (TCP 5555)** в 1 клик.
* **Подготовка к разблокировке загрузчика (все бренды) и Root-патч v2:**
  * поддержка OnePlus/OPPO/realme (`Deep Testing` + восстановление 12 служб), Xiaomi/Redmi/POCO (`com.xiaomi.account`, `com.miui.cloudservice`, `com.xiaomi.finddevice`, Mi Unlock Bypass) и Pixel/AOSP (`OEM Unlock`);
  * в диалоге `Конструктор Root-патча` добавлены **«Удалить Overlay»** (`umount -l` без удаления модуля) и безопасный **«Qualcomm EFS (бэкап LTE/5G)»** с резервным копированием `policyman/*.xml` вместо слепой перезаписи модема на сторонних устройствах.

## 1.9.0 — 05.12.2026

**Магазин v4: живой онлайн-поиск (F-Droid / GitHub / RuStore), настоящие иконки со шкалой прогресса, VPN / Morphe / MicroG RE / SAI / TikTok и зелёный CI**

* **Онлайн-поиск в магазинах прямо из окна каталога (`Search-OnlineAppStores`):**
  * Кнопка **«Найти в сети»** ищет по живым API **F-Droid**, **GitHub Releases** и **RuStore** (+ поиск по `Global Pack`), подгружает настоящие иконки/описания и устанавливает F-Droid / GitHub APK на телефон по USB-кабелю в 1 клик (а для RuStore открывает карточку или устанавливает официальный клиент RuStore).
* **Настоящие иконки приложений + шкала прогресса и кнопка «Стоп»:**
  * Убраны случайные аватары разработчиков (`github.com/<owner>.png`) — подключены прямые PNG-иконки из F-Droid и `raw.githubusercontent.com/.../ic_launcher.png` + кэш с хэшем URL.
  * Добавлен плавный `ProgressBar` со счётчиком `N / M` и отзывчивым интерфейсом во время загрузки иконок.
* **Новый раздел «VPN и обход блокировок» и расширение до 56+ программ (`config/catalog.json` v4):**
  * Добавлены: `v2rayNG`, `Husi`, `NekoBox`, `Happ`, `sing-box`, `AmneziaVPN`, `AmneziaWG`, `Karing`, `Morphe Manager`, `MicroG RE (ReVanced GmsCore)`, `microG Services`, `TikTok (без проверки SIM-региона)`, `SAI (Split APKs Installer)`, `RuStore`, `Mihon` с полным **EN-переводом**.
  * 288 системных пакетов `ColorOS-Globalizer` вынесены в отдельную папку `Global Pack ColorOS (288 APK)`, чтобы не захламлять основной каталог.
* **Исправлен GitHub Actions CI:** добавлен явный `exit 0` и сброс `$LASTEXITCODE` в `tests/run-tests.ps1` и поправлен шаг условий в `.github/workflows/notify-telegram.yml`.

## 1.8.0 — 05.12.2026

**Перенос телефона (2 режима + анти-дубли), Магазин v3 с иконками и поиском, Мастер первого запуска, `.apks/.xapk`, живые фоновые процессы, пресеты и автообновление**

* **Перенос приложений и данных (`lib\transfer.ps1` + GUI-диалог):**
  * **Метод 1 (оба телефона без root):** выгрузка и перенос сторонних APK, Split-APK (`install-multiple`), OBB-кэша с честным описанием ограничений Android 12+ (приватные `/data/data` без root не передаются).
  * **Метод 2 (оба телефона с root / `su`):** полный перенос включая `/data/data` (логины, сессии, сохранения), с обязательным предупреждением о сохранении данных на ПК, подтверждением условий и жёсткой блокировкой, если `su` не обнаружен на источнике или приёмнике.
  * **Защита от дублей и разбор ошибок:** сравнение `versionCode` и источника (`Google Play` vs sideload), пропуск дублей после встроенного переноса, подробная таблица результатов с расшифровкой ошибок подписи/ABI/SDK и отчётом в `reports\`.
* **Магазин / Каталог приложений v3 (`config\catalog.json`, `Gui-CatalogDialog`):**
  * Расширен до 46 проверенных приложений (`Cromite`, `Bitwarden`, `KeePassDX`, `Metrolist`, `Auxio`, `BravePipe`, `Mihon`, `Termux`, `Organic Maps`, `Syncthing-Fork`, `Nextcloud`, `Thunderbird`, `DAVx5`, `OwnDroid`, `App Manager`, `FUTO Keyboard`, `AnkiDroid`, `KernelSU / APatch / Magisk Managers` и др.).
  * Добавлены **иконки приложений** (автокэш в `data\icons\` + офлайн-бейджи), **живой поиск**, **8 папок-групп** и **кликабельные `#хештеги`**.
  * Полная поддержка **EN** для всех названий, групп, тегов и описаний.
* **Поддержка `.apks` / `.xapk` / split-папок (`Install-LocalPackageBundle`):** установка бандлов с `install-multiple` и автоматическим копированием `.obb` (из `apks\` или через выбор файла в GUI).
* **Мастер первого запуска (`Gui-SetupWizardDialog`):** пошаговая настройка нового CN-телефона в 5 шагов из вкладки «Обзор».
* **Пресеты (`profiles\*.json`):** экспорт и импорт списков очистки/батареи с предпросмотром совпадений и точкой восстановления.
* **Живой монитор фоновых процессов («Активные в фоне» в «Батарее»):** просмотр запущенных сервисов и RAM (`dumpsys activity services` + `ps`) с быстрой остановкой и ограничением.
* **Ввод текста с ПК и скриншот (`Gui-RemoteInputDialog`), Проверка обновлений тулкита (`update` / GitHub Releases) и GitHub Actions уведомления в Telegram для новых Issues (`.github\workflows\notify-telegram.yml`).**

## 1.7.0 — 05.12.2026

**Ребрендинг, чистая структура репозитория и полировка UI**

* **Новое имя проекта:** `Android CN-to-Global Toolkit` (`Faferer/Android-CN-To-Global-Toolkit`).
  Все основные точки входа унифицированы (`AndroidToolkit.exe`, `Start.cmd`, `toolkit.cmd`, `toolkit.ps1`).
* **Чистая структура репозитория:** списки и каталоги перенесены в `config\`
  (`catalog.json`, `names.json`, `packages.csv`, `packages-xiaomi.csv`, `ui-lexicon.json`),
  служебные скрипты (`pack.ps1`, `romwatch.ps1`, `build-launcher.ps1`, `ToolkitLauncher.cs`)
  собраны в `tools\`.
* **Исправлен скроллбар при переключении Светлая ↔ Тёмная тема:** кастомный скроллбар
  `Op16DarkScrollOverlay` теперь стилизуется и перерисовывается для **обеих** тем
  мгновенно при смене темы; также добавлен перекрас уже выведенных строк в Живом журнале.
* **Исправлено обрезание текста в кнопках:** `New-ServiceButton` и кнопки в окне
  «Получить Root» автоматически рассчитывают высоту под `Medeo Sans` с `WordBreak`
  при старте и при переключении `RU ↔ EN`, без срезания заглавных букв.
* Обновлены актуальные скриншоты в `docs\screenshots\`, `README.md`, `README.en.md` и `llms.txt`.

## 1.6.0 — 05.12.2026

**Нативный EXE-лаунчер, шрифты Medeo, тёмная тема и мультивендорность**

* **Нативный лаунчер `AndroidToolkit.exe`** с фирменной иконкой (`assets\app.ico`) без
  чёрного окна консоли (открытый исходный код: `tools\ToolkitLauncher.cs` + `tools\build-launcher.ps1`).
* **Типографика Medeo (`DNFDEVS/medeo-font`, SIL OFL 1.1):** интерфейс переведён на
  `Medeo Sans` и `Medeo Mono` с полной поддержкой кириллицы и латиницы.
* **Исправлены скроллбары в тёмной теме:** включён `AllowDarkModeForWindow` и
  `SetPreferredAppMode`, тёмная тема теперь корректно красит полосы прокрутки в
  `FlowLayoutPanel`, `DataGridView`, `TextBox` и `RichTextBox`.
* **Гибкое окно и цветной «Обзор»:** правый **Живой журнал** размещён в перетаскиваемом
  `SplitContainer` (ширину можно менять мышью), вкладка «Обзор» переведена на цветной
  `RichTextBox`, кнопки «Сервиса» увеличены (без обрезания двух строчек).
* **Полный английский перевод** диалогов каталога приложений (все FOSS / Global / Root
  описания), окна «Получить Root», «Обзора» и справки `Show-RootInfo`.
* **Мультивендорный Root / GKI и диагностика:** распознавание брендов `Google Pixel`,
  `Samsung`, `vivo / iQOO`, `Nothing`, `Honor`, `Motorola`, проверка GKI-ветки ядра и
  состояния загрузчика в `Show-RootInfo` и в окне гайдов; добавлена кнопка сборки
  **Support ZIP** на вкладку «Сервис», а `New-Report` / `New-SupportBundle` собирают
  расширенные OEM-свойства, список сервисов (`dumpsys -l`) и ролей без личных данных.
* **SEO и AI-поиск:** добавлен файл `llms.txt` в корень репозитория.

## 1.5.0 — 05.12.2026

**Интерфейс, живой журнал и универсальность**

* Постоянная правая панель **Живой журнал** (2 окна: цветной поток выполнения с иконками
  `[✓]`/`[!]`/`[✗]` + статус-бейджем «✓ Готово / ! Предупреждения / ✗ Ошибка» и нижнее
  окно «История телефона и ROM watch»). Отдельная вкладка «Журнал» удалена, кнопки в
  «Сервисе» сразу дают наглядную обратную связь.
* Исправлена сортировка по числу каналов на вкладке «Уведомления» (`SortCompare` по
  числовому `Tag` и фильтр «По числу каналов»).
* Переработана вкладка «Батарея»: автозагрузка расхода и статуса Doze при анализе,
  колонка «Фон» («Без ограничений» / «Обычный»), числовая сортировка `mAh`, новые
  действия: **Ограничить фон**, **Без ограничений**, **Остановить (force-stop)** и
  **Отключить**.
* Умный `romwatch.ps1`: поиск кастомных прошивок под **текущую модель и кодовое имя**
  подключённого устройства (а не только OnePlus 16 / PYB110), обязательный честный
  итоговый вывод с источниками и ручными ссылками; понятные названия кнопок автопроверки.
* Убрана лишняя кнопка «Условия разблокировки»; добавлено окно **Получить Root /
  Temp-Root (гайды GitHub)** со ссылками на `OnePlus16-Jailbreak`, `CVE-2026-98260`,
  `KernelSU`, `APatch`, `Magisk`, `Shizuku`, `LSPosed` и установкой Shizuku в 1 клик.
* Расширенный каталог FOSS-приложений без Play Store (`catalog.json` v2): **Droid-ify**,
  **F-Droid**, **Obtainium**, **Shizuku**, **Canta**, **LocalSend**, **NewPipe**, **Seal**,
  **ReVanced Manager**, **Breezy Weather**, линейка **Fossify**, **Material Files**,
  **HeliBoard**, **Aegis**, **RethinkDNS**, **AdAway** + фильтр категорий в GUI.
* Универсальное позиционирование интерфейса для Android / ColorOS / OxygenOS / Realme UI /
  HyperOS с сохранением репозитория `Faferer/OnePlus16-Toolkit`.

## 1.4.0 — 05.12.2026

**Глобализация и новые команды (идеи из ColorOS-Globalizer и др.)**

* Пакет твиков ColorOS (без root) с точками восстановления: `globalize`, `apkcheck`,
  `nfc`, `linkwin`, `roles`, `deeptesting`, расширение `ads` на ColorOS.
* `locale` (per-app язык для Android 13+), `net` (Private DNS и отключение фонового
  сканирования Wi-Fi/BLE), `pair` (беспроводная отладка ADB по Wi-Fi).
* `perms` (аудит и отзыв опасных разрешений) и `post-ota` (проверка и повторное
  применение очистки после обновления прошивки).
* Каталог приложений `catalog.json` и команды `apps` / `replace`: скачивание
  и Global APK по запросу с GitHub без хранения бинарников в репозитории.
* Опциональный конструктор Root-патча `rootpatch` (Global GMS, Wear OS / OnePlus Watch /
  Galaxy Watch fix, Google Discover, Doze Whitelist) и `reboot -Soft` при наличии `su`.

**Надёжность и откат**

* `search` больше не откатывает `supportIndicatorEntryMenu=1`, если точки рабочего стола
  скрыты или экран заблокирован.
* Единый `Invoke-Adb` с повтором при обрыве и трассировкой `logs\adb.jsonl`, внешний
  словарь `ui-lexicon.json`, учёт клонов / доп. профилей (`pm list users`), расширенные
  колонки `breaks`, `alt`, `method`, `verified_on` в `packages.csv`.

## 1.3.0 — 04.12.2026

**Международный выпуск (EN) и оформление интерфейса**

* Полная двуязычность интерфейса и сообщений (`RU` ↔ `EN`) через словарь
  `lib\i18n.ps1`, `lib\i18n-dict.ps1` и `lib\i18n-extra.ps1`.
* Тёмная тема (Win32 `DwmSetWindowAttribute`, кастомные рамки, скроллбары и вкладки).

## 1.2.0 — 04.12.2026

**Поддержка прошивок**

* Определение семейства, прошивки и региона: OnePlus, OPPO, realme, Xiaomi
  (Redmi, POCO), кастомные ROM и остальной Android.
* HyperOS и MIUI: отдельный список `packages-xiaomi.csv`, определение версии и
  региона, уровень «совместимо».
* Списки разделены по семействам и регионам: китайские сторонние приложения
  применяются только на прошивках с регионом CN.
* Приложения, установленные пользователем, в пакетный план не попадают.
* Два уровня защиты: запрещённые пакеты нельзя тронуть даже с `-Force`,
  защищённые — можно снять ключом.
* Для Xiaomi запрещены центр безопасности, рабочий стол, управление батареей,
  сервисный фреймворк, аккаунт, облако, установщик пакетов, обои, обновление
  системы, темы, мастер настройки и системные оверлеи.
* Команды `ads` и `autostart` для Xiaomi; `power` и `search` на Xiaomi честно
  сообщают, что неприменимы.

**Откат**

* Точки восстановления: снимок состояния пакетов, настроек, appops и белого
  списка перед каждым изменением.
* `restore -Point`, `restore -List`, `snapshot`.
* Журнал, файлы удаления и точки восстановления привязаны к устройству:
  `restore -All` больше не тянет записи чужого телефона.
* Перед удалением стороннего приложения сохраняется копия APK; если её не
  удалось сохранить, пакет не удаляется.
* Изменения настроек, appops и белого списка журналируются со значениями до и
  после и откатываются.
* Уведомления автоматически не возвращаются — программа перечисляет пакеты для
  ручной настройки.

**Android 17 и HyperOS**

* Понятные сообщения для `only root can delete system app` и
  `Cannot disable system packages`.
* При запрете отключения программа пробует удалить пакет для профиля, а если
  запрещено и это — честно сообщает, что пакет недоступен без root.

**Исправления**

* `-Serial` заработал для всех команд, включая разрушающие.
* План больше не предлагает «вернуть» уже отключённые приложения.
* В окне «Отметить рекомендованные» больше не отмечает удалённые пакеты —
  раньше два клика отменяли всю очистку.
* Чекбоксы фиксируются перед чтением, смена телефона сбрасывает состояние,
  живой вывод и журнал разнесены по разным панелям.
* `battery -Apply` понимает экраны Android 12+ и не меняет телефон вслепую.
* Уведомления: пустой `dumpsys` больше не считается успехом, каналы с низкой
  важностью не считаются ошибкой.
* Установка APK передаёт `-s`, увеличен таймаут, показывается причина ошибки.
* Имена пакетов проверяются перед подстановкой в shell.
* `romwatch` различает «источник недоступен» и «нового нет».

**Окно**

* Вкладки «Обзор» и «Откат», светлая и тёмная темы, учёт масштаба экрана.
* Счётчики, предупреждения и список доступных функций на вкладке «Обзор».

**Сообщество**

* `op16.cmd support` собирает диагностический бандл без личных данных.
* Папка `profiles\` для собственных списков и защит без правки кода.
* Шаблоны issues в `.github\ISSUE_TEMPLATE\`.

**Документация**

* `docs\REQUIREMENTS.md`, `docs\HOWTO.md`, `docs\DISCLAIMER.md`.
* Переписаны `README.md`, `docs\SAFETY.md`, `docs\FAQ.md`.

**Тесты**

* 30 проверок на имитации adb: варианты HyperOS CN и EEA, блокировки Android 17,
  несколько устройств, точки восстановления, дымовой тест окна.

## 1.1.0 — 04.12.2026

**Совместимость**

* Определение модели, семейства и прошивки: OnePlus, OPPO, realme, кастомные ROM.
* Уровни поддержки в окне и `check`: проверено / совместимо / кастомная прошивка / не проверено.
* Особенности конкретных сборок вынесены в таблицу, а не зашиты в код.
* Экраны уведомлений понимают `com.coloros.notificationmanager` (ColorOS до 14)
  и `com.oplus.notificationmanager`.
* Feature-XML ищется по нескольким путям — кнопка питания работает на большем
  числе сборок.
* Списки очистки расширены пакетами ColorOS 12–17 для OPPO и realme.
* Инструменты root показываются только для проверенной модели.

**Окно**

* Шапка, карточка устройства и цветной статус поддержки.
* Поиск по приложениям и пакетам.
* Кнопка «Вернуть всё» — откат прямо из окна.
* Аккуратные таблицы, кнопки и индикатор работы.

**Тесты**

* Проверка профилей: OnePlus 16, OPPO на ColorOS, кастомная прошивка.

## 1.0.0 — 26.11.2026

Первый выпуск.

**Очистка**

* Динамическое определение кандидатов: предзагрузка `/my_preload/del-app/`,
  системные, сторонние.
* Защита по ролям по умолчанию, текущей клавиатуре и статическому списку
  критичного.
* Защита конкретной сборки: журнал обоев на `PYB110_17.0.1.201(CN01)`.
* Удаление с откатом на отключение.
* Проверка результата по фактическому состоянию телефона.
* Колонка `recommend` в `packages.csv`: пачкой убирается только безопасное.
* Возврат `restore -All` по журналу и `restore -Factory` по состоянию системы.

**Уведомления**

* Включение разрешения и каждого канала через экран ColorOS.
* Проверка через `dumpsys notification`.
* Выключение навязчивых уведомлений.
* Список приоритетных приложений: мессенджеры, почта, банки, Госуслуги.

**Батарея**

* Отчёт о расходе с последней зарядки.
* Режим «Без ограничений» через штатный экран с повторной проверкой.
* Запасной вариант через `appops` и `deviceidle whitelist`.

**Сервис**

* Google и Play Store.
* Поиск по точкам на рабочем столе.
* Отключение Breeno с кнопки питания с проверкой feature-XML.
* Circle to Search.
* Установка APK и split-APK.
* Часы Huawei, Wear OS, OHealth.
* Проверка совместимости с временным root.
* Условия разблокировки загрузчика.
* Отчёт для темы.

**Прочее**

* Окно на WinForms: Очистка, Уведомления, Батарея, Сервис, Журнал.
* Командная строка для автоматизации.
* Слежение за кастомными прошивками с уведомлением Windows.
* Журнал `history.jsonl`, блокировка на устройство, отчёт сессии.
* Сборка архива `pack.ps1` с контрольной суммой.
