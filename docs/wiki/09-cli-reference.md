# 🧰 Справочник команд (CLI)

[← Оглавление Вики](README.md) · [Словарь](01-glossary-root-and-adb.md) · [Локальное OTA](02-local-ota-and-updates.md) · [ColorOS 17 и ColorGoogle](03-coloros-17-and-colorgogle.md) · [Перенос данных и Root](04-migration-and-root-guide.md) · [vivo OriginOS](05-vivo-originos-guide.md) · [Morphe](06-morphe-youtube-reddit.md) · [Plus Key и Circle](07-pluskey-and-circle.md)

Всё, что делает окно, можно сделать из командной строки. Команды удобны для скриптов, для повторения настройки на втором телефоне и для того, чтобы понять, что программа будет делать, **до** того как она это сделает.

Откройте терминал в папке тулкита и запускайте `toolkit.cmd <команда>`. Список всех команд — `toolkit.cmd help`.

---

## 🔑 Общие правила

| Правило | Что значит |
|---|---|
| **Без `-Apply` — только показывает** | Почти все команды по умолчанию работают в режиме «показать план». Изменения вносятся только с `-Apply`. |
| **`-Serial <id>`** | Если подключено несколько телефонов (например, ваш и чужой), команда иначе может уйти не на то устройство. |
| **Точка восстановления** | Перед первым изменением делайте `snapshot`. Вернуть — `restore -Point latest`. |
| **`-Yes`** | Подтверждает без вопроса. Нужен в скриптах, где некому нажать «да». |

---

## 📱 Диагностика и состояние

| Команда | Что делает |
|---|---|
| `toolkit.cmd check` | Модель, прошивка, Android, регион, состояние ADB и root. Начинайте с неё. |
| `toolkit.cmd scan` | Полный анализ пакетов + снимок в `reports\`. |
| `toolkit.cmd bg` | Кто реально работает в фоне: процессы и сервисы. |
| `toolkit.cmd battery` | Расход с последней зарядки. |
| `toolkit.cmd unused [-Days 30] [-All]` | Когда приложение запускали последний раз. |
| `toolkit.cmd support [-Package a]` | Собирает диагностический ZIP для issue на GitHub: логи, модель, прошивка, `capabilities.txt` и `verdict.txt` (факты / гипотезы / рекомендации). |
| `toolkit.cmd caps [-Json]` | Что реально доступно на телефоне: root и менеджер, root-модули, Zygisk-провайдер, SUSFS, sysfs CPU, термальные зоны и какие ключи `settings` отсутствуют. |
| `toolkit.cmd share [-NoOpen]` | Одна кнопка для новичка: собирает Support ZIP (кладёт на Рабочий стол), открывает готовый issue на GitHub и выделяет файл в проводнике. Если задан `data\support-upload.json` с `url`, архив ещё и отправляется туда. |
| `toolkit.cmd modguard [-Action arm\|check\|recover\|status] [-Module id]` | Сторож root-модулей: снимок до установки, проверка после перезагрузки, отключение только новых модулей при загрузке с проблемами. |

## 🧹 Очистка

| Команда | Что делает |
|---|---|
| `toolkit.cmd plan [-Tier 1,2]` | Показывает план очистки, ничего не меняя. |
| `toolkit.cmd debloat [-Tier 1,2] [-Apply] [-Yes]` | Убирает рекомендованное. |
| `toolkit.cmd debloat -All -Apply` | Включая ручные (Alipay, WeChat). |
| `toolkit.cmd debloat -Remove -Apply` | Удалять системные пакеты, где прошивка разрешает. |
| `toolkit.cmd debloat -NoFallback` | Не отключать пакет, если удаление отказано. |
| `toolkit.cmd freeze com.example.app` | Отключить один пакет. |
| `toolkit.cmd unfreeze com.example.app` | Включить обратно. |
| `toolkit.cmd leftovers [-Json]` | Что китайское ещё активно и чем заменить. |

## ♻️ Точки восстановления и откат

| Команда | Что делает |
|---|---|
| `toolkit.cmd snapshot` | Сделать точку восстановления вручную. |
| `toolkit.cmd restore -List` | Показать все точки. |
| `toolkit.cmd restore -Point latest` | Откатить к последней. |
| `toolkit.cmd restore -All` | Вернуть всё, что убирали. |
| `toolkit.cmd restore -Settings` | Вернуть только настройки (`settings`, appops, белый список Doze) к первым значениям из журнала — без отката пакетов. |
| `toolkit.cmd restore -Factory` | Вернуть заводские приложения. |
| `toolkit.cmd post-ota [-Apply]` | Проверить, не вернулись ли пакеты после обновления прошивки. |

## 🔔 Уведомления, батарея, автозапуск

| Команда | Что делает |
|---|---|
| `toolkit.cmd notify [-Package a,b] [-Preset ru_all\|ru_banks]` | Разрешить уведомления и каналы. |
| `toolkit.cmd notify -All3rd` | То же для всех сторонних приложений. |
| `toolkit.cmd notify -Mute -Package a` | Выключить уведомления приложения. |
| `toolkit.cmd battery -Apply [-Package a\|-Preset id]` | Режим «Без ограничений». |
| `toolkit.cmd battery -Restrict [-Package a]` | Жёстко ограничить фон. |
| `toolkit.cmd battery -Stop -Package a` | Принудительно остановить. |
| `toolkit.cmd battery -Optimize [-Apply] [-FreezeCached] [-Timeout60] [-AutoRefresh]` | Аудит жора, советы и системная экономия заряда. |
| `toolkit.cmd pushboost [-Apply] [-GmsOnly\|-ThirdOnly] [-NoGms] [-NoFreezer] [-AodWhitelist]` | CN Пуш-буст: раздельно GMS / сторонние (-3), анти-заморозка, AOD vivo. |
| `toolkit.cmd autostart` | Открыть экран автозапуска Xiaomi / vivo. |

## 🎨 Глобализация и внешний вид

| Команда | Что делает |
|---|---|
| `toolkit.cmd globalize [-Apply]` | Безопасная глобализация ColorOS / OriginOS без root. |
| `toolkit.cmd globalstock [-Apply]` | Замена CN-стока на глобальные аналоги 1:1 (Калькулятор, Часы, Погода…). |
| `toolkit.cmd wallpapers [-Apply]` | Wallpaper Engine + отключение CN Theme Store. |
| `toolkit.cmd shelf [-Mode cn\|global\|off] [-Apply]` | Левый экран: китайский / Shelf / убрать. |
| `toolkit.cmd globalsearch [-Mode global\|google\|off] [-Apply]` | Поиск при свайпе вниз. |
| `toolkit.cmd locale [-Package a -Lang ru-RU -Apply]` | Язык отдельного приложения (Android 13+). |
| `toolkit.cmd display [-Action anim05\|maxhz\|feed_off\|wifi_adb_on]` | Твики анимаций, частоты, лент и Wi-Fi ADB. |
| `toolkit.cmd roles` | Назначить Google Телефон / SMS / Chrome. |

## 🚫 Реклама и китайские сервисы

| Команда | Что делает |
|---|---|
| `toolkit.cmd ads [-Apply] [-Remove]` | Реклама ColorOS / Xiaomi / vivo / Samsung. |
| `toolkit.cmd smartads [-Apply] [-MuteChannels] [-UiAuto]` | Умная рекламорезка с сохранением Магазина и Браузера. |
| `toolkit.cmd apkcheck` | Отключить китайскую проверку APK. |
| `toolkit.cmd nfc` | Приоритет NFC-оплаты (Mir Pay / SberPay). |
| `toolkit.cmd power` | Отключить Breeno с кнопки питания. |
| `toolkit.cmd search` | Поиск по точкам на рабочем столе. |

## 🌐 Сеть и подключение

| Команда | Что делает |
|---|---|
| `toolkit.cmd net [-Dns host] [-NoScan] [-Apply]` | Private DNS и фоновый поиск. |
| `toolkit.cmd pair [-Address ip:port -Code 123456]` | Беспроводной ADB. |
| `toolkit.cmd linkwin` | Исправить Link to Windows. |
| `toolkit.cmd gms` | Включить сервисы Google. |
| `toolkit.cmd shizuku [-Install] [-Start]` | Установка и запуск Shizuku через ADB. |

## 📦 Приложения и APK

| Команда | Что делает |
|---|---|
| `toolkit.cmd apps [-Install id1,id2] [-RefreshPack]` | Каталог и установка APK. |
| `toolkit.cmd install [-Path a.apks,b.xapk]` | Установить `.apk` / `.apks` / `.xapk` из `apks\` или по пути. |
| `toolkit.cmd apksources [-Import <папка>] [-Refresh]` | Источники APK: своя папка, кэш, Global Pack, F-Droid. |
| `toolkit.cmd analyze -Path app.apk` | Анализатор APK перед установкой: права и подпись. |
| `toolkit.cmd replace [-Id gboard,chrome] [-Apply]` | Замена CN на Global APK. |
| `toolkit.cmd perms [-Package a] [-Revoke -Apply]` | Аудит и отзыв разрешений. |
| `toolkit.cmd transfer -Export\|-Import dir [-Mode rootless\|rooted] [-AcceptRisk]` | Перенос приложений без дублей. |
| `toolkit.cmd preset [-Import file.json [-Apply]]` | Профили очистки и батареи. |

## 🔓 Root и разблокировка

| Команда | Что делает |
|---|---|
| `toolkit.cmd root [-AiPrompt]` | Совместимость с временным root или промпт ИИ под ваше ядро. |
| `toolkit.cmd rootpatch [-Apply] [-Remove] [-Status]` | Сборка и прошивка Root-патча (нужен `su`). |
| `toolkit.cmd unlock` | Условия разблокировки загрузчика. |
| `toolkit.cmd unlockprep` | Мультивендорная подготовка к разблокировке. |
| `toolkit.cmd deeptesting [-Apply]` | Проверить и вернуть службы Deep Testing. |
| `toolkit.cmd romwatch -Register` | Ежедневная проверка новых ROM под модель. |
| `toolkit.cmd reboot [-Soft \| -Full]` | Soft Reboot (zygote) или полный ребут. |

## ⌨️ Plus Key и Circle to Search

| Команда | Что делает |
|---|---|
| `toolkit.cmd pluskey [-Action status\|start\|stop\|persist\|guide] [-Mode getevent\|macrodroid]` | Боковая кнопка: 1 нажатие — скриншот, 2 — Google, удержание — Gemini. |
| `toolkit.cmd edgelight [-Action status\|enable\|disable\|backup\|restore\|restartui] [-Package a,b]` | Кромка: встроенные QQ/WeChat/SMS/контакты и мастер-переключатели. Для Telegram нужен root/LSPosed или сторонний edge-light. |
| `toolkit.cmd circle` | Проверка и настройка Circle to Search. |
| `toolkit.cmd colorgoogle [-Action status\|start\|stop\|on\|off]` | CN ColorOS: кнопка поиска → Gemini / Google. |

## 🖥️ ПК и медиа

| Команда | Что делает |
|---|---|
| `toolkit.cmd gui` | Открыть окно. |
| `toolkit.cmd screenshot [-Out file.png]` | Скриншот телефона на ПК. |
| `toolkit.cmd type -Text "hello" [-Enter]` | Ввод текста на телефон с клавиатуры ПК. |
| `toolkit.cmd mediabackup [-Out dir]` | Инкрементальный бэкап DCIM / Pictures / Documents. |
| `toolkit.cmd update [-Download]` | Проверка обновлений тулкита на GitHub. |
| `toolkit.cmd report` | Отчёт для 4PDA. |
| `toolkit.cmd wear` | Часы Huawei / Wear OS / OHealth. |
| `toolkit.cmd vivo [-Action autostart\|battery\|nfc\|defaults\|aod\|setedit]` | Быстрые экраны OriginOS / SetEdit. |

---

## 🔁 Типичные сценарии

**Новый CN-телефон, первый запуск**

```
toolkit.cmd check
toolkit.cmd snapshot
toolkit.cmd plan
toolkit.cmd debloat -Apply -Yes
toolkit.cmd globalize -Apply
toolkit.cmd globalstock -Apply
toolkit.cmd notify -Preset ru_all
toolkit.cmd battery -Apply -Preset ru_banks
```

**Проверить, что стало после обновления прошивки**

```
toolkit.cmd post-ota
toolkit.cmd leftovers
```

**Всё сломалось — откатить**

```
toolkit.cmd restore -List
toolkit.cmd restore -Point latest
```

**Собрать Support ZIP для issue**

```
toolkit.cmd support
```

---

## ❓ Вопросы

**Почему команда ничего не сделала?**
Почти все команды без `-Apply` только показывают план. Это сделано специально, чтобы нельзя было испортить телефон случайной командой.

**Команда ушла не на тот телефон.**
Подключено два устройства. Укажите серийник: `toolkit.cmd check -Serial 3B16A500RT700000`.

**Можно всё это сделать мышкой?**
Да, `toolkit.cmd gui` — то же самое окно, что `Start.cmd`. Команды удобны, когда нужно повторить настройку на втором телефоне или записать в скрипт.

---

## См. также

- [Plus Key и Circle to Search](07-pluskey-and-circle.md) — боковая кнопка, Gemini, почему Circle на этой прошивке недоступен.
- [Если что-то сломалось](08-troubleshooting.md) — чёрный экран после ребута, пустые виджеты, китайский поиск.
- [Словарь: Shizuku, root и уровни доступа](01-glossary-root-and-adb.md) — что такое `su`, Temp-Root и зачем он нужен.
