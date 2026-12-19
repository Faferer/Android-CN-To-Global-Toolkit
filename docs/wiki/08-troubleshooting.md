# 🚑 Если что-то сломалось

[← Оглавление Вики](README.md) · [Словарь](01-glossary-root-and-adb.md) · [Локальное OTA](02-local-ota-and-updates.md) · [ColorOS 17 и ColorGoogle](03-coloros-17-and-colorgogle.md) · [Перенос данных и Root](04-migration-and-root-guide.md) · [vivo OriginOS](05-vivo-originos-guide.md) · [Morphe](06-morphe-youtube-reddit.md) · [Plus Key и Circle](07-pluskey-and-circle.md) · [Справочник команд](09-cli-reference.md)

Все симптомы ниже реально встречались на OnePlus 16 CN (ColorOS 17). Причина и лечение проверены на устройстве, а не взяты из теории.

---

## 🖤 Чёрный экран после перезагрузки, телефон не реагирует

**Симптом.** После ребута экран чёрный, касания не работают, но телефон включён (виден в ADB, `sys.boot_completed=1`).

**Причина.** Отключён `com.oplus.appplatform`. SystemUI при старте регистрирует observer на его провайдер `com.oplus.appplatform.settings` и падает с `SecurityException`. Дальше цикл: падение → перезапуск → падение. В логе это видно как сотни падений подряд.

**Лечение:**

```
toolkit.cmd unfreeze com.oplus.appplatform
```

или напрямую:

```
adb shell cmd package install-existing com.oplus.appplatform
adb shell am crash com.android.systemui
```

**Профилактика.** В актуальной базе `appplatform` помечен как `keep`. Если пользуетесь своей базой — не трогайте пакеты, объявляющие ContentProvider.

> [!TIP]
> Проверить, кто объявляет провайдера, можно до отключения:
> `adb shell dumpsys package <пакет> | findstr provider`

---

## 🧩 Виджеты: «Загрузка не выполнена» или пустой список

**Симптом.** В пикере виджетов пусто, либо при добавлении пишет «Загрузка не выполнена».

**Причина.** Отключён движок виджетов. Отвечают за него: `com.oplus.aiwidgets`, `com.oplus.smartengine`, `com.oplus.pantanal.ums`, `com.oplus.ohome`, `com.oplus.customize.coreapp`.

**Лечение:**

```
toolkit.cmd unfreeze com.oplus.aiwidgets
toolkit.cmd unfreeze com.oplus.smartengine
toolkit.cmd unfreeze com.oplus.pantanal.ums
toolkit.cmd unfreeze com.oplus.ohome
toolkit.cmd unfreeze com.oplus.customize.coreapp
```

Затем перезапустите лаунчер (`adb shell am force-stop com.android.launcher`).

**Важно:** пустой список **карточек** в Shelf — это другое. См. следующий пункт.

---

## 📰 Левый экран пустой, нет карточек Buds / ПК

**Симптом.** Левый экран включается, но кроме «Погоды» и «Здоровья» ничего нет. Кнопка «Добавление виджетов» открывает пустой магазин карточек.

**Причина, по которой карточки не грузятся:** это **серверные** карточки, а не локальные виджеты. Им нужно три вещи:

1. **Пакеты цепочки:** `com.oplus.metis`, `com.oplus.obrain`, `com.oplus.matrix`, `com.nearme.instant.card`. Если их нет — в логе `Unknown authority com.oplus.advice.settings.combine.external.ums` и Shelf падает.
2. **Сеть до CN-серверов.** При включённом VPN с fake-IP (Clash, sing-box, INCY) запросы к `ias-feeds-cn.heytapmobi.com` уходят в `240.0.0.61` и таймаутят. Выключите VPN на время.
3. **Вход в аккаунт OnePlus.** Карточки устройств (Buds, ПК) привязаны к аккаунту. Без входа список остаётся пустым: `Accounts: 0`.

**Лечение по шагам:**

```
toolkit.cmd unfreeze com.oplus.metis
toolkit.cmd unfreeze com.oplus.obrain
toolkit.cmd unfreeze com.oplus.matrix
toolkit.cmd unfreeze com.nearme.instant.card
```

Дальше: выключить VPN → открыть Shelf → принять экран согласия «Быстрый просмотр» → войти в аккаунт OnePlus.

> [!NOTE]
> Экран согласия Shelf — обязательный. После `pm clear` он появляется снова, и без «Согласиться и продолжить» карточки не грузятся вообще.

---

## 🔍 Поиск стал китайским

**Симптом.** Кнопка «Поиск» или свайп открывает китайский поиск с лентами 全网热搜.

**Причина.** Включён `com.heytap.quicksearchbox` — он рисует кнопку и открывает свой `SearchHomeActivity`. Отключить его — кнопка исчезнет совсем; оставить — откроется китайский поиск.

**Решение — перехват.** Кнопка остаётся, но нажатие перенаправляется в Google:

```
toolkit.cmd colorgoogle -Action on
toolkit.cmd colorgoogle -Action status
```

`status` должен показать `enabled=true` и живой `pid`. Если `enabled=false` — агент не запущен, и кнопка снова откроет китайский поиск.

**Проверка:**

```
adb shell dumpsys activity activities | findstr ResumedActivity
```

Должно быть `GoogleAppActivity`, а не `SearchHomeActivity`.

---

## ⌨️ Вернулись китайские клавиатуры

**Симптом.** В списке клавиатур появились `com.oplus.keyboard` и `com.baidu.input_oppo`.

**Лечение (без root):**

```
adb shell pm disable-user --user 0 com.oplus.keyboard
adb shell pm disable-user --user 0 com.baidu.input_oppo
```

Проверьте, что активна нормальная: `adb shell settings get secure default_input_method` — должно быть что-то вроде `helium314.keyboard/.latin.LatinIME`.

---

## 🔒 Аккаунт OPPO/OnePlus: «Среда устройства небезопасна»

**Симптом.** При входе в аккаунт или получении кода пишет «Среда устройства небезопасна».

**Причина.** Это **не** следствие очистки и не разблокированный загрузчик. Аккаунт проверяет наличие root-менеджеров через PackageManager:

`me.weishu.kernelsu`, `com.shark.kty`, `com.sukisu.nova`, `roro.stellar.manager`

Пока хотя бы один установлен, вход отбивается. Загрузчик при этом может быть полностью чистым (`verifiedbootstate=green`, `flash.locked=1`).

**Лечение.** Удалить менеджеры на время входа:

```
adb shell pm uninstall --user 0 me.weishu.kernelsu
adb shell pm uninstall --user 0 com.shark.kty
adb shell pm uninstall --user 0 com.sukisu.nova
adb shell pm uninstall --user 0 roro.stellar.manager
```

Войти в аккаунт. При необходимости поставить менеджеры заново — после успешного входа токен обычно кэшируется.

> [!WARNING]
> Спрятать эти пакеты от проверки **без root невозможно**: она идёт через обычный `PackageManager`, а не через SafetyNet. Обходов «аналогом без детекта» не существует.

---

## 🔋 Приложение не получает уведомления

**Симптом.** Мессенджер молчит, хотя всё разрешено.

**Что проверить по порядку:**

1. `toolkit.cmd notify -Package <пакет>` — каналы и разрешения.
2. `toolkit.cmd pushboost -Apply` — CN Пуш-буст: фон GMS и анти-заморозка.
3. `toolkit.cmd battery -Apply -Package <пакет>` — режим «Без ограничений».
4. Отдельно: ColorOS морозит приложения через **FastFreeze** (`OplusHansManager`). Вайтлист `deviceidle` его не перекрывает — нужен именно режим «Без ограничений» в настройках батареи.

---

## 📶 NFC-оплата не срабатывает на терминале

**Симптом.** Mir Pay / SberPay не оплачивают, особенно на квадратных терминалах Сбера.

**Что делает тулкит:**

```
toolkit.cmd nfc
```

Команда отключает китайские кошельки (`com.finshell.wallet`, `com.unionpay.tsmservice`) и поднимает приоритет оплаты (`nfc_payment_foreground=1`).

**Чего тулкит НЕ делает:** не переключает маршрут `eSE1 → система`. Если проблема именно в этом (терминал обращается к чипу, а карта лежит в системе), нужен отдельный фикс. Пришлите его текст в issue — добавим.

---

## 📶 Полоска жестов стала чёрной или белой (Fake Cross Profile Test)

**Симптом.** После установки Fake Cross Profile Test полоска жестов перестаёт подстраиваться под фон: становится чёрной везде, потом может стать белой. Вместе с ней могут пропасть некоторые вендорские настройки (например, выбор частоты обновления).

**Причина.** Это не код приложения. Пакет с тестовой подписью CTS заставляет ColorOS отключить часть вендорских модификаций — в том числе адаптивный цвет полоски. Приложение тут только триггер, выбрать «сломать только установщик» нельзя.

**Лечение.** Удалить приложение и перезагрузить телефон — проверено пользователями, полоска возвращается. Если после этого осталась неправильной: переключить навигацию «Жесты → Кнопки → Жесты», проверить `settings get secure oplus_gesture_handle_cui_enable` (должно быть `1`) и перезапустить SystemUI.

> [!NOTE]
> На OnePlus 16 / ColorOS 17 воспроизвести не удалось: после установки и перезагрузки настройки не менялись, полоска работала как обычно. Значит, зависит от конкретной прошивки и лаунчера. Если у вас повторилось — пришлите модель, версию ColorOS и скриншот в issue.

---

## ⬜ Белое окно «App installed / App updated» при установке APK

**Симптом.** В тёмной теме после установки APK появляется белая карточка, а заголовок «App installed» / «App updated» — белый и почти не виден. Кнопки и имя приложения читаются.

**Причина.** Это системный экран ColorOS, а не Fake Cross Profile Test. Проверено на двух установщиках:

- `com.oplus.appdetail` — `InstallFinishActivity`, layout `layout_process_success`;
- `com.android.packageinstaller` — нативный установщик, тот же COUI-стиль.

В ночной теме `color/coui_color_label_primary` = `#e6ffffff` (белый), а `color/coui_color_background_with_card` = `#ffffffff` (белая карточка). Белый текст на белом фоне — баг ресурсов ColorOS. Приложение этот экран не рисует и не может его изменить.

**Что делать.**

- Ставить APK через тулкит: `toolkit.cmd install -Path C:\path\app.apk` или кнопка «Установить .apk / .apks / .xapk» в GUI. Установка идёт через `pm install` / `adb install` — финальное окно не показывается вообще.
- При установке тапом окно будет всегда, пока ColorOS не поправит ресурсы.
- Временный костыль: включить светлую тему на время установки — тогда заголовок чёрный.
- Патч ресурсов через root/overlay возможен (`cmd overlay fabricate`), но не рекомендуется: требует root, влияет на все подписи AppDetail и может сломать OTA.

**Про SAI и другие установщики.** SAI, Universal Installer, App Manager без Shizuku или root всё равно используют системный `PackageInstaller`: подтверждение и экран «App installed / App updated» остаются. С Shizuku или root они ставят через `pm install` и окна не показывают. Тулкит с ПК уже использует `adb install`, поэтому окна нет.

> [!NOTE]
> Тёмная тема самого Fake Cross Profile Test (его информационный экран) — отдельный баг, он исправлен в RU-сборке. Белое окно после установки APK к ней отношения не имеет.

---

## 🔔 Световой сигнал на кромке на CN ColorOS: почему мессенджеры не работают

На CN-прошивке кромку для произвольных приложений **нельзя включить настройками**. SystemUI берёт жёсткий массив `array/aod_show_packages`:

```
com.tencent.mobileqq, com.tencent.mm, com.android.mms, com.android.contacts
```

Только QQ, WeChat, SMS и контакты. `settings_special_lights` (JSON) читает `com.oplus.notificationmanager` / NotificationService для проверки `isSpecialLightCase`, но `CurvedDisplayManager` проверяет свой `mPackages`, собранный из этого массива. Поэтому в логе для Telegram/exteraGram:

```
NotificationService: isSpecialLightCase ... isInList: true
CurvedDisplayManager: ... mPackages.contains(packageName)=false
showCurvedView: don't need to show curved view
```

То есть список приложений обновляется, но до отрисовки кромки не доходит.

Что умеет `edgelight`:

```
toolkit.cmd edgelight -Action status
toolkit.cmd edgelight -Action enable
```

Команда включает мастер-переключатели (`oplus_customize_aod_curved_display_notification_switch`, `oplus_customize_aod_display_notification_msg_switch`, `aod_curved_notification_switch`, `Setting_AodSwitchEnable`), ставит цвет, если выбрано «нет», и заполняет `settings_special_lights`. Это оживит кромку для **встроенных** QQ/WeChat/SMS/контактов, но **не добавит Telegram/exteraGram**: SystemUI их игнорирует.

Кромка рисуется только в **doze** — когда экран выключен и работает AOD. На включённом или только что заблокированном экране её не будет: после блокировки подождите 2–3 секунды. Цвет «нет» (перечёркнутый кружок) тоже отключает сигнал.

Что делать с мессенджерами:

- **Без root:** сторонний edge-light (Always On Edge, aodNotify, Edge Lighting и аналоги) — он рисует свою подсветку по уведомлениям, не используя системный массив. Нужны доступ к уведомлениям, overlay и вайтлист батареи.
- **С постоянным root:** LSPosed-хук на `CurvedDisplayManager`/`mPackages` или RRO/пропатченный SystemUI с расширенным `aod_show_packages`. Temp-Root не подходит: после ребута всё откатится.
- **Глобальная прошивка** использует другой SystemUI/сборку списка; перенести это на CN настройками нельзя.

Задняя «светяшка» (breathing light) — отдельная настройка, не этот массив.

**Lenovo Legion / ZUI.** Тулкит не поддерживает Lenovo Legion (ZUI): нет профиля и базы пакетов. `check`, `install`, `backup`, `screenshot` работают через ADB, но `debloat` / `globalize` / `ads` рассчитаны на ColorOS, OxygenOS, HyperOS, MIUI, OriginOS и One UI — на ZUI их запускать нельзя. Для поддержки нужен дамп `pm list packages` и тесты.

---

## 🛡 Почему антивирус ругается на тулкит

- `AndroidToolkit.exe` не подписан код-сертификатом — Windows SmartScreen показывает предупреждение.
- В ZIP лежит `adb.exe` из Android platform-tools; некоторые антивирусы эвристически ругаются на ADB.
- FakeCrossProfileTest подписан публичным тестовым ключом AOSP — антивирус может помечать его как тестовый/подозрительный.
- Проверяйте SHA256 из релиза и VirusTotal; скачивайте только с GitHub. Подпись кода (OV/EV) убирает SmartScreen, но стоит денег и требует верификации — бесплатно это не решается.

---

## 🔎 Как собрать Support ZIP

Если ничего не помогло — соберите диагностику:

```
toolkit.cmd support
```

Внутри: модель, прошивка, версия тулкита, список пакетов, последние логи. Готовый ZIP появляется **на Рабочем столе** (`support-<дата>.zip`). Приложите ZIP к issue на GitHub — по нему видно, что именно происходит, без десяти вопросов.

---

## 🆘 Аварийное возвращение всего

```
toolkit.cmd restore -List
toolkit.cmd restore -Point latest
```

Если и это не помогло:

```
toolkit.cmd restore -All
toolkit.cmd restore -Factory
```

`restore -All` возвращает всё, что убирал тулкит. `restore -Factory` — заводские приложения. Данные пользователя при этом не стираются.

---

## 📱 Телефон не виден в программе / нет пункта «Передача файлов»

**Симптом.** Нажимаете «Найти», а телефон не появляется; либо в меню USB нет «Передачи файлов».

**Что проверить по порядку:**

1. На телефоне: **Настройки → Об устройстве → Версия** → 7 нажатий на «Номер версии» → **Для разработчиков → Отладка по USB** включена.
2. Экран телефона разблокирован; при подключении кабеля подтверждён запрос **«Разрешить отладку по USB?»** (лучше поставить «Всегда разрешать для этого компьютера»).
3. **Режим USB.** На ColorOS 17 пункт может называться **«USB-модем»** (рядом бывают «По умолчанию» и «Обычная конфигурация»). Если «Передача файлов» нет — выбирайте «USB-модем»; если режим не меняется, это не критично, главное — отладка по USB.
4. Если запрос не появляется: **Для разработчиков → Отозвать авторизацию отладки по USB**, потом переподключить кабель. Пробуйте другой кабель и прямой порт ПК без хаба.
5. Если программа пишет `unauthorized` — не подтверждён запрос на экране; если `offline` — переподключите кабель, разблокируйте экран и смените режим USB.
6. Проверка вручную из консоли: `adb devices` должен показать устройство со словом `device`, а не `unauthorized` или `offline`.

Подробная пошаговая инструкция со скриншотами словами — [«С нуля»](00-start-here.md).

---

## См. также

- [С нуля: скачать, подключить телефон и первый запуск](00-start-here.md)
- [Справочник команд](09-cli-reference.md) — все команды и ключи.
- [Plus Key и Circle to Search](07-pluskey-and-circle.md) — почему Circle недоступен и что вместо него.
- [ColorOS 17 и ColorGoogle](03-coloros-17-and-colorgogle.md) — перехват поиска и NFC.
