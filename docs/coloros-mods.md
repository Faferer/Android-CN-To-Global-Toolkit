# ColorOS-моды и инструменты: что это и что стоит добавлять

[← README](../README.md) · [Камеры](camera/README.md) · [Вики](wiki/README.md)

> Все модули ниже — **не для новичков**. Root/LSPosed-моды работают внутри SystemUI/SystemServer и могут ломать загрузку после OTA. Перед установкой держите под рукой Safe Mode / отключение LSPosed и точку восстановления.

## Быстрый вывод

| Проект | Что это | Требования | Добавлять в тулкит? |
|---|---|---|---|
| **LuckyTool** | большой LSPosed-мод для ColorOS | Root + LSPosed, ColorOS 12–17 | **Уже в каталоге** |
| **FCMFix ColorOS** | фикс FCM-пушей на CN ColorOS 16/17 | Root + LSPosed | **Да, добавил в каталог** |
| **Status C17** | кастомизация статус-бара/шторки ColorOS 17 | Root + LSPosed, SystemUI | **Уже в каталоге** |
| **Color lyric** | тексты песен в流体云 ColorOS 16/17 | Root + LSPosed, SystemUI + System Framework | **Да, добавил как опциональный** |
| **ColorOS Globalizer** | отдельный глобализатор CN ColorOS | ADB; root для RootPatch | **Нет, но Global Pack и часть root-фич уже используются** |
| **COUI-Kit** | библиотека UI для Android-разработчиков | Android Studio/Compose | **Нет, это не приложение** |
| **PUI Themed ColorOS** | overlay-тема ColorOS 17 | ColorOS 17 + Meta module | **Нет, рискованно и без лицензии** |

---

## 1. ColorOS Globalizer

**Ссылки:** [репозиторий](https://github.com/Tsifrokayf/ColorOS-Globalizer) · [веб-версия](https://tsifrokayf.github.io/ColorOS-Globalizer/app.html) · [релизы](https://github.com/Tsifrokayf/ColorOS-Globalizer/releases) · [deployments](https://github.com/Tsifrokayf/ColorOS-Globalizer/deployments)

**Что это.** Отдельный инструмент для глобализации китайской ColorOS 15/16/17 на OnePlus/OPPO/realme. Есть три формы:

- **WebUSB-версия** прямо в браузере (Chrome/Edge, WebUSB ADB);
- **локальный ПК-сервер** (Rust-бинарник или Python `server.py`);
- **Android APK** (Compose + Rust JNI).

Умеет: ставить 288 глобальных APK из Global ColorOS 17, отключать CN-дубли, собирать root-патч (GMS unlock, Wear OS fix, Google Discover, Doze whitelist, Extended Desktop, VoLTE/VoWiFi props), ставить свои модули (OP15/16 Hz unlock, UFO Hz Test, Emula, Desktop Mode, Wireless ADB), делать snapshots и soft reboot.

**Про `/deployments`.** Это не новый релиз и не «новая фича». Страница deployments показывает **сборки GitHub Pages** для веб-версии: последний деплой обновляет сайт `tsifrokayf.github.io/ColorOS-Globalizer/`. Скачивать APK/RootPatch всё равно нужно со страницы **Releases** (актуальный релиз — `v1.2.1`).

**Стоит ли добавлять.** Как **второй глобализатор** — нет: он пересекается с `globalize`, `pushboost`, Global Pack 288 и root-патчем тулкита. **Но часть уже взята:**

- **Global Pack 288** — `config/apk-sources.json` тянет их `docs/global_apks_index.json` и mirror `v17.0.1.203`; в каталоге это `Global Pack (288 APK)` с указанием авторства;
- **Root Patch** — `lib/rootmod.ps1` уже делает **Wear OS fix**, **Google Discover (`REGION_NAME=IN`)**, **Global Doze** (`sys_deviceidle_whitelist.xml`), GMS unlock, Extended Desktop и VoLTE/VoWiFi;
- в GUI это кнопка «Конструктор Root-патча» с галочками `WearOS`, `Discover`, `GlobalDoze`.

Поэтому **не надо брать эти идеи повторно** — они уже реализованы. Не взяты только WebUSB-версия, OP15/16 Hz unlock, Emula, snapshots/update-check и прочая обвязка; это либо не нужно, либо рискованно. Лицензия в репозитории **не указана**, поэтому код не копируем; ссылки и атрибуция — да.

---

## 2. LuckyTool

**Ссылки:** [репозиторий](https://github.com/luckyzyx/LuckyTool) · [документация](https://luckyzyx.gitlab.io/LuckyTool_Doc/) · [релизы](https://github.com/Xposed-Modules-Repo/com.luckyzyx.luckytool/releases) · [Telegram](https://t.me/LuckyTool)

**Что это.** Крупный Xposed/LSPosed-мод для ColorOS: системный фреймворк, SystemUI, статус-бар, шторка,锁屏, лаунчер, настройки и 40+ системных приложений. Умеет менять шаги громкости, форсировать split-screen, включать 32-битные приложения, белый список батареи, убирать подтверждение USB-установки, менять часы/иконки/прозрачность, сетку лаунчера, DPI без перезагрузки, язык приложений и т.д.

**Требования.** Root + LSPosed, ColorOS 12–17, arm64-v8a. Тестовая модель автора — OnePlus 15. Часть функций требует root; без LSPosed модуль бесполезен.

**Как пользоваться.**

1. Установить APK из Releases (лучше из LSPosed-репозитория).
2. LSPosed → Модули → включить LuckyTool.
3. В «Области» отметить нужные системные приложения; автор рекомендует выбрать все — модуль сам пропускает неподходящие.
4. Перезагрузить телефон (или перезапустить область).
5. Открыть LuckyTool и включить общий тумблер модуля.
6. Если после OTA не работает — «Переоптимизировать Dex» в меню модуля или в LSPosed.

**Стоит ли добавлять.** **Уже добавлен** в каталог (`luckytool`, группа `Root`, обновление из `Xposed-Modules-Repo/com.luckyzyx.luckytool`). Добавлять второй раз не нужно. Можно только улучшить описание/подсказку: Root + LSPosed, ColorOS 12–17, тест на OnePlus 15, после OTA — переоптимизация Dex.

**Риски.** GPL-3.0; код можно брать только с учётом GPL (наш проект MIT — просто копировать нельзя). Hook'и в SystemUI/SystemServer; при несовпадении с прошивкой возможны bootloop/краши. Всегда иметь Safe Mode.

**Медиаплеер в шторке.** На скриншоте — системный **media session** ColorOS, а не отдельная фича LuckyTool. Он появляется, когда играет музыка; LuckyTool может менять его вид/иконки/фон, но не создаёт сам плеер. Наш PC-тулкит не может «вставить» его в телефон: вкладка «Уведомления» управляет каналами через ADB, а не рисует SystemUI. Можно добавить **PC-кнопки play/pause/next** через `adb shell input keyevent`, но это не плеер и не интеграция LuckyTool.

### Если карточка есть только в «островке», а в шторке её нет

Это известное поведение ColorOS: музыкальная карточка — это `OplusCustomRow` в списке уведомлений, но вне锁屏 система её скрывает, а **流体云** продолжает показывать. У LuckyTool есть точный фикс:

- **LuckyTool → SystemUI / StatusBar → «Show the media player in the notification panel»** (кит. «通知面板显示媒体播放器»).
- Нужны **LSPosed + scope SystemUI**, затем перезагрузка/перезапуск SystemUI.
- Связанные переключатели: «Block swiping away the media player when paused», «Disable music fluid cloud blacklist», «Custom music fluid cloud whitelist».
- После OTA проверить, что крюк совпал; иначе карточка снова исчезнет.

Через ADB/настройки это не включается: нужен именно hook SystemUI, поэтому **Temp-Root не подходит** — после ребута LSPosed не поднимется.

### А без LSPosed/LuckyTool можно?

Да, технически — но готового модуля нет.

- **Zygisk-модуль (root + ZygiskNext/Magisk Zygisk, без LSPosed).** Можно написать нативный модуль, который в процессе `com.android.systemui` хукает те же методы: `OplusCustomRowControllerManager.setMediaControllerVisibility`, `OplusCustomRow.setExpandAnimationRunning` и плагин流体云. Примеры таких SystemUI-хуков для ColorOS 17 уже есть (например, `ampereforest/coloros17-md3-systemui-hook` — Zygisk + LSPlant/Dobby), но под медиакарточку готового нет. Нужен постоянный root и ARM64; после OTA hook может сломаться.
- **Патченый SystemUI/плагин через Magisk/KernelSU overlay.** Теоретически можно, но APK SystemUI подписан платформенным ключом; правка ломает подпись, нужен core patch/обход проверки. Хрупко, не рекомендуется.
- **Другой Xposed-фреймворк** (EdXposed/TaiChi и т.п.) — это тот же Xposed-подход, на Android 17 обычно не вариант.
- **Без root.** Настоящую системную карточку не вернуть. Максимум — сторонний плеер с постоянным уведомлением или Tasker + AutoNotification с кнопками play/pause/next. Это будет обычное уведомление, а не fluid-cloud карточка.
- **ADB/Shizuku.** Не подходит: они не могут hook'ать SystemUI, а настройки для этой карточки в ColorOS нет.

Итог: **без LSPosed — только свой Zygisk-модуль с постоянным root**. Это отдельная разработка, а не галочка в тулките.

---

## 3. COUI-Kit

**Ссылки:** [репозиторий](https://github.com/ItosEO/COUI-Kit) · [документация](https://github.com/ItosEO/COUI-Kit/tree/main/docs) · [Maven Central](https://central.sonatype.com/artifact/io.github.itoseo/coui)

**Что это.** Не приложение и не мод, а **библиотека для Android-разработчиков** на Jetpack Compose: компоненты и эффекты в стиле ColorOS 17 «凝光» — размытие фона, материалы, контурный свет, анимации, кнопки, поиск, шторки. Подключается как `io.github.itoseo:coui` (minSdk 31), есть адаптер под Material 3. Лицензия MPL-2.0.

**Зачем нам.** Только если делать **нативное Android-приложение** тулкита/компаньона. Для PowerShell-тулкита и каталога APK бесполезна. «Спи...ть» код можно в рамках MPL-2.0 (с сохранением лицензии/уведомлений), но проще подключить как зависимость, если появится Android-клиент.

**Стоит ли добавлять.** **Нет**, в каталог не надо — пользователи не смогут «установить библиотеку». Можно добавить ссылку в раздел для разработчиков.

---

## 4. FCMFix ColorOS

**Ссылки:** [репозиторий](https://github.com/ByteJuno/fcmfix-coloros) · [релизы](https://github.com/ByteJuno/fcmfix-coloros/releases) · [как работает](https://github.com/ByteJuno/fcmfix-coloros/blob/master/docs/how-it-works.md) · [Telegram](https://t.me/ByteJuno)

**Что это.** LSPosed-мод, который чинит блокировку **Google FCM** на китайской ColorOS 16/17. После свайпа приложения из недавних или его «остановки» система не даёт FCM разбудить приложение; модуль возвращает эту возможность и не даёт сразу заморозить/отрезать сеть после пуша. Также чинит блокировку сети для GMS/Play в Doze.

**Требования.** Root + LSPosed (libxposed API 100+), CN ColorOS 16/17. Проверено на OnePlus 15 (PLK110); на других моделях может работать, но не гарантировано. Не для Global-прошивок — там использовать upstream `kooritea/fcmfix`.

**Как пользоваться.**

1. Установить APK из Releases.
2. LSPosed → включить модуль.
3. В области видимости выбрать **«Системный фреймворк»** и **`com.oplus.battery`**.
4. Перезагрузить телефон.
5. Открыть FCMFix → разрешить нужные приложения или включить «Авторазрешение приложений с FCM».
6. Проверить, что у приложений включены уведомления.

**Стоит ли добавлять.** **Да.** Это не косметика, а реальный фикс пушей, которых не хватает на CN-прошивках. Добавил в каталог как `fcmfix_coloros` (группа Root), с пометкой «Root + LSPosed; scopes System Framework + com.oplus.battery; после OTA проверить статус». MIT — код можно изучать/переносить с уведомлением, но системный hook лучше не тащить в тулкит.

**Как добавлено.** Это **запись в `config/catalog.json`**: `source_type: github_release`, `repo: ByteJuno/fcmfix-coloros`, `asset_regex: \\.apk$`. GUI/CLI скачивает APK из latest release и устанавливает его на телефон. Внутри тулкита кода FCMFix нет — модуль работает только на телефоне через LSPosed.

**Риски.** Hook в `system_server`; при OTA может не совпасть и упасть в fallback (модуль покажет mismatch). Перед установкой — Safe Mode/отключение LSPosed. APK не просит INTERNET и не гоняет трафик через серверы.

---

## 5. PUI Themed ColorOS

**Ссылки:** [репозиторий](https://github.com/sakurakingfifth-debug/pui-themed-coloros) · [релизы](https://github.com/sakurakingfifth-debug/pui-themed-coloros/releases)

**Что это.** Overlay-тема для **ColorOS 17**: перекрашивает системные элементы в стиле PUI. Ставится как ZIP/overlay и требует **Meta module** (MetaOverlay). Это не LSPosed-мод и не APK-приложение.

**Стоит ли добавлять.** **Нет.** Только визуал, только ColorOS 17, требуется сторонний Meta module, лицензия не указана, возможны конфликты с OTA/другими темами. Для каталога тулкита это плохой кандидат: пользователь может получить нефункциональный UI и не понять, как откатить.

---

## 6. Status C17

**Ссылки:** [репозиторий](https://github.com/SANWU5/c17-statusbar) · [релизы](https://github.com/SANWU5/c17-statusbar/releases) · [English README](https://github.com/SANWU5/c17-statusbar/blob/main/README.en.md)

**Что это.** LSPosed-мод для SystemUI ColorOS 17: статус-бар, часы, иконки, сеть/батарея, шторка, музыкальная карточка,流体云,锁屏/AOD, капсула камеры, шрифты, темы интерфейса. Очень глубокая кастомизация; тестовая модель — OnePlus 13.

**Требования.** Root + LSPosed, ColorOS 17, scope SystemUI. Версия 2.x использует LibXposed API 101; после OTA возможны несовпадения.

**Стоит ли добавлять.** **Уже в каталоге** (`c17_statusbar`, группа Root, обновление из GitHub Releases). Добавлять не нужно. Можно лишь обновить описание: «ColorOS 17 / OnePlus 13 tested; SystemUI scope; после OTA — перезапуск SystemUI/проверка совместимости».

**Риски.** GPL-3.0; код не копировать в MIT-тулкит. Hook SystemUI; при ошибке — чёрный экран/цикл SystemUI. Иметь Safe Mode.

---

## 7. Color lyric

**Ссылки:** [репозиторий](https://github.com/Luckyumimi/Color-lyric) · [релизы](https://github.com/Luckyumimi/Color-lyric/releases)

**Что это.** LSPosed-мод для ColorOS 16/17, который показывает **тексты песен в流体云**: построчная подсветка, две строки, перевод, цвет обложки, настройка стиля. Умеет брать текст из сети, LyricInfo, «词幕» и SuperLyric; есть кэш и AI-перевод.

**Требования.** Root + LSPosed, scope **SystemUI + System Framework**, ColorOS 16/17. Лицензия Apache-2.0.

**Как пользоваться.**

1. Установить APK из Releases.
2. LSPosed → включить модуль, выбрать SystemUI и System Framework.
3. Перезагрузить телефон.
4. В приложении включить «流体云 lyrics», выбрать источник текста и стиль.

**Стоит ли добавлять.** **Можно, но только как опциональную косметику.** Добавил в каталог `color_lyric` с пометкой «Root + LSPosed; SystemUI + System Framework; косметика, после OTA возможны краши». Не включать в пресеты и не ставить новичкам по умолчанию.

**Как добавлено.** Тоже запись в `config/catalog.json` (`github_release`, `Luckyumimi/Color-lyric`, `asset_regex: \\.apk$`): тулкит скачивает APK из релиза и ставит его. Самого кода модуля в тулките нет.

**Риски.** Hook SystemUI; при несовпадении с прошивкой — падение интерфейса. Сетевые запросы за текстом; настройки приватности/переводов проверяйте сами.

---

## Что из этого действительно стоит «взять»

| Идея/код | Лицензия | Можно ли брать |
|---|---|---|
| FCMFix | MIT | Да, с уведомлением; но лучше рекомендовать модуль, не встраивать system_server hook |
| Color lyric | Apache-2.0 | Да, с уведомлением; косметика |
| LuckyTool / Status C17 | GPL-3.0 | Код только с GPL-совместимостью; наш MIT-тулкит просто так не возьмёт |
| COUI-Kit | MPL-2.0 | Да, как библиотеку с уведомлениями; только для Android-клиента |
| ColorOS Globalizer | лицензия не указана | **Код брать нельзя**; Global Pack 288 и root-фичи (Wear OS/Discover/Doze) уже используются |
| PUI Themed | лицензия не указана | **Код брать нельзя**; тема не для каталога |

**Практический вывод:** в каталог добавляем **FCMFix** (фикс) и **Color lyric** (опциональная косметика); **LuckyTool** и **Status C17** уже есть; **Globalizer** оставляем как внешнюю альтернативу, его Global Pack и root-фичи уже используются; **COUI-Kit** — только для разработки; **PUI** — не трогаем.

---

## Temp-Root: что работает после перезагрузки

| Что делаем | Переживает перезагрузку? | Почему |
|---|---|---|
| `pm disable-user` / `pm uninstall --user 0` через `su` | **Да** | Состояние пакета хранится в системе |
| `settings put` / `deviceidle whitelist` | **Да** | Настройки сохраняются |
| Bind-mount / overlay (Discover, Android Auto, замена APK) | **Нет** | Живёт до перезагрузки, нужен persistent root + модуль |
| **LSPosed-модули** (LuckyTool, FCMFix, Status C17, Color lyric) | **Нет с Temp-Root** | LSPosed/Zygisk должен подниматься при загрузке; Temp-Root и `su`-демон теряются после ребута |
| **FCMFix без LSPosed** | **Нет** | Это hook в `system_server`; без активного LSPosed он не работает |
| **Status C17 / Color lyric без LSPosed** | **Нет** | Hook в SystemUI; после ребута модуль не загрузится |
| Magisk/KernelSU/APatch-модуль (постоянный root) | **Да** | Модуль монтируется при каждой загрузке |

**Вывод:** разово с Temp-Root можно **отключить/удалить пакеты** или поменять настройки — это останется. Но **LSPosed-моды так не поставить «навсегда»**: для LuckyTool/FCMFix/Status C17/Color lyric нужен **постоянный root + LSPosed**, иначе после перезагрузки они просто не активны.
