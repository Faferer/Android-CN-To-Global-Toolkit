# Android Global & Debloat Toolkit (`OnePlus16-Toolkit`)

[Русский](README.md) · [English](README.en.md) · [AI / LLM Overview](llms.txt)

[![Версия](https://img.shields.io/badge/версия-1.6.0-1f6f5c)](https://github.com/Faferer/OnePlus16-Toolkit/releases)
[![Платформа](https://img.shields.io/badge/Windows-10%20%2F%2011-0078d4)](docs/REQUIREMENTS.md)
[![Тесты](https://img.shields.io/badge/тесты-50%2B%20проверок-1f6f5c)](tests/run-tests.ps1)
[![Лицензия](https://img.shields.io/badge/лицензия-MIT-blue)](LICENSE)

> **Универсальный деблоатер и глобализатор Android под Windows** (`ColorOS`, `OxygenOS`, `Realme UI`, `HyperOS`, `MIUI`, `Pixel`, `Samsung`, `vivo`, кастомные ROM). Адрес репозитория может редиректиться со старого имени `OnePlus16-Toolkit` (все старые ссылки работают автоматически).

Запуск в один клик через нативный лаунчер **`AndroidToolkit.exe`** (со своей иконкой и без чёрного окна консоли, исходник в `tools\ToolkitLauncher.cs`) или через `Start.cmd` / `op16.cmd`. Шрифты интерфейса — [Medeo Sans & Medeo Mono](https://github.com/DNFDEVS/medeo-font) (SIL OFL 1.1).

Основной набор работает **без root и без перепрошивки**; для энтузиастов есть проверка GKI-ядра, гайды GitHub (`KernelSU`, `APatch`, `Magisk`, `Shizuku`, `OnePlus16-Jailbreak`) и конструктор root-патчей. Всё обратимо.

| Обзор | Очистка | Откат |
|---|---|---|
| ![Обзор](docs/screenshots/overview.png) | ![Очистка](docs/screenshots/cleanup.png) | ![Откат](docs/screenshots/rollback.png) |

Что делает:

* убирает и отключает предустановленные приложения, которые не нужны, с защитой критичных системных пакетов;
* включает уведомления и звук по каждому каналу через штатные экраны + сортирует список по числу каналов;
* управляет батареей: переводит в «Без ограничений», **ограничивает фон**, останавливает процессы или отключает лишнее;
* устанавливает FOSS-приложения без Play Store (`Droid-ify`, `F-Droid`, `Obtainium`, `Shizuku`, `Canta`, `LocalSend`, `NewPipe`, `Seal`, `Fossify`, `HeliBoard`, `Aegis`, `RethinkDNS`, `AdAway`) и заменяет CN-приложения на Global;
* включает сервисы Google (GMS), Private DNS, локали приложений, глобализует ColorOS без root (`apkcheck`, `nfc`, `linkwin`, `search`, `power`);
* проверяет наличие кастомных прошивок (`romwatch`) под модель подключённого устройства;
* содержит постоянный цветной **Живой журнал** справа с историей действий и точками восстановления;
* даёт прямые ссылки на гайды GitHub по получению Root / Temp-Root (`OnePlus16-Jailbreak`, `KernelSU`, `APatch`, `Magisk`) и опциональный конструктор root-патча.

Отдельного установщика нет: программа работает прямо из папки и ничего не пишет
в реестр, кроме необязательной задачи планировщика для слежения за прошивками.

> **Программа меняет настройки телефона. Используйте её на свой страх и риск.**
> Подробно — `docs\DISCLAIMER.md`. Перед работой сделайте резервную копию данных.

## Поддерживаемые устройства

Программа сама определяет модель, прошивку и регион и показывает уровень поддержки
в окне и в `op16.cmd check`.

| Устройство | Прошивка | Статус |
|---|---|---|
| OnePlus 16 (PYB110) | ColorOS 17 / Android 17 | проверено |
| Другие OnePlus, OPPO, realme | ColorOS / OxygenOS / Realme UI | совместимо |
| Xiaomi, Redmi, POCO | HyperOS 3, MIUI | совместимо |
| Любые | LineageOS, crDroid и другие кастомные | базовые функции |
| Остальные Android | любая | анализ, APK и отчёт |

«Совместимо» значит, что списки пакетов применимы к семейству, но на конкретной
модели не тестировались. Перед применением смотрите план.

Списки пакетов разделены по семействам:

* `packages.csv` — ColorOS, OxygenOS, Realme UI и общие пакеты;
* `packages-xiaomi.csv` — HyperOS и MIUI.

Китайские сторонние приложения применяются только на прошивках с регионом CN.
Приложения, установленные вами вручную, в пакетный план не попадают.

## Требования

Коротко: Windows 10 или 11, PowerShell 5.1, `adb.exe` из platform-tools и
включённая отладка по USB на телефоне.

Подробно, включая три тумблера Xiaomi и ограничения Android 17, — `docs\REQUIREMENTS.md`.

## Быстрый старт

1. Распакуйте архив в любую папку, например `C:\OnePlus16-Toolkit`.
2. Положите `platform-tools` так, чтобы был путь
   `C:\OnePlus16-Toolkit\platform-tools\adb.exe`.
3. Подключите телефон, включите отладку по USB и подтвердите запрос на экране.
4. Запустите `Start.cmd` — откроется окно.
5. «Найти» → выбрать телефон → «Анализировать».
6. Вкладка «Очистка»: «Отметить рекомендованные» → «Применить».
7. Если что-то не так — вкладка «Откат» или `op16.cmd restore -Point latest`.

Подробное руководство — `docs\HOWTO.md`.

## Команды

```
op16.cmd gui                         открыть окно
op16.cmd check                       сведения о телефоне и прошивке
op16.cmd scan                        анализ и снимок в reports\
op16.cmd plan [-Tier 1,2]            показать план (безопасное)
op16.cmd debloat [-Apply] [-Yes]     применить план
op16.cmd debloat -All -Apply         включая ручные
op16.cmd debloat -Remove -Apply      удалять, где разрешено
op16.cmd debloat -NoFallback         не пробовать запасной способ
op16.cmd snapshot                    точка восстановления вручную
op16.cmd restore -All                вернуть всё, что убирали
op16.cmd restore -Factory            вернуть заводские приложения
op16.cmd restore -List               показать точки восстановления
op16.cmd restore -Point latest       откатить к точке
op16.cmd freeze com.example.app      отключить пакет
op16.cmd unfreeze com.example.app    включить пакет
op16.cmd notify [-Package a,b]       включить уведомления и каналы
op16.cmd notify -All3rd              все сторонние приложения
op16.cmd notify -Mute -Package a     выключить уведомления
op16.cmd battery                     расход с последней зарядки
op16.cmd battery -Apply -Package a   режим «Без ограничений»
op16.cmd ads [-Apply] [-Remove]      реклама и телеметрия (ColorOS и Xiaomi)
op16.cmd autostart                   экран автозапуска Xiaomi
op16.cmd globalize [-Apply]          безопасная глобализация ColorOS (без root)
op16.cmd apkcheck                    отключить китайскую проверку APK
op16.cmd nfc                         приоритет NFC-оплаты (Mir Pay / SberPay)
op16.cmd linkwin                     исправить работу Link to Windows
op16.cmd roles                       назначить Google Телефон / SMS / Chrome
op16.cmd deeptesting [-Apply]        проверить/вернуть службы Deep Testing
op16.cmd locale [-Package a -Lang ru-RU -Apply]  язык приложений (Android 13+)
op16.cmd net [-Dns host] [-NoScan] [-Apply]      Private DNS и фоновый поиск
op16.cmd pair [-Address ip:port -Code 123456]    беспроводной ADB (Wi-Fi)
op16.cmd perms [-Package a] [-Revoke -Apply]     аудит и отзыв опасных разрешений
op16.cmd post-ota [-Apply]                       проверка возврата пакетов после OTA
op16.cmd apps [-Install id1,id2] [-RefreshPack]  каталог и загрузка APK с GitHub
op16.cmd replace [-Id gboard,chrome] [-Apply]    замена CN на Global APK
op16.cmd rootpatch [-Apply] [-Remove] [-Status]  сборка/прошивка Root-патча (нужен su)
op16.cmd reboot [-Soft | -Full]                  Soft Reboot (zygote) или полный ребут
op16.cmd search                      поиск по точкам (ColorOS)
op16.cmd power                       отключить Breeno с кнопки (ColorOS)
op16.cmd circle                      Circle to Search
op16.cmd gms                         включить сервисы Google
op16.cmd install                     установить APK из apks\
op16.cmd wear                        часы Huawei / Wear OS / OHealth
op16.cmd root                        совместимость с временным root
op16.cmd unlock                      условия разблокировки загрузчика
op16.cmd romwatch -Register          ежедневная проверка новых ROM
op16.cmd report                      отчёт для 4PDA
op16.cmd support [-Package a]        диагностический бандл для issue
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
op16.cmd restore -Point latest     откат к последней точке
op16.cmd restore -All              вернуть всё по журналу этого телефона
op16.cmd restore -Factory          вернуть заводские приложения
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

* `op16.cmd support` собирает диагностический бандл без личных данных —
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
Start.cmd            запуск окна
op16.cmd             запуск команд
op16.ps1             точка входа
lib\                 логика
packages.csv         списки ColorOS и общие
packages-xiaomi.csv  списки HyperOS и MIUI
profiles\            профили сообщества
names.json           русские названия приложений
romwatch.ps1         слежение за прошивками
pack.ps1             сборка архива для публикации
docs\                требования, руководство, безопасность, отказ от ответственности
tools\README.txt     куда положить adb
apks\README.txt      куда класть APK
logs\                журнал действий и сессии
data\                точки восстановления и копии APK
reports\             снимки анализа, отчёты, бандлы
tests\               тесты на имитации adb
```

## Поддержать проект

Программа бесплатна и делается в свободное время. Поддержка добровольная и никак
не влияет на работу программы: она остаётся бесплатной и открытой.

* **Boosty** — подписка, карты: https://boosty.to/faferer
* **Крипта**, разово:
  * BTC: `bc1qwp2nrjm2354vv4j77n970jnut0xe4yv2xvdmlh`
  * USDT (сеть Tron, TRC-20): `TQM6xsNS9j8PGF7EkKpB4dKmKBRdoxaR5S`
  * SOL (сеть Solana): `57i7bVQH7mjeUepUGPMsPnTVnYaNaRZDLVyLS2hCDkP7`

Проверяйте сеть перед отправкой: TRC-20 и ERC-20 — разные сети, при ошибке деньги
не вернуть. Подробности — `docs\DONATE.md`.

## Благодарности и сторонние проекты

* [Tsifrokayf/ColorOS-Globalizer](https://github.com/Tsifrokayf/ColorOS-Globalizer) — индекс и релизы Global ColorOS 17 APK, методика bind-mount XML-патчей для Wear OS / GMS / Discover.
* [Sulisong/OnePlus16-Jailbreak](https://github.com/Sulisong/OnePlus16-Jailbreak) — справочные материалы по временному root на OnePlus 16 (PYB110).
* [RikkaApps/Shizuku](https://github.com/RikkaApps/Shizuku), [samolego/Canta](https://github.com/samolego/Canta), [ImranR98/Obtainium](https://github.com/ImranR98/Obtainium), [localsend/localsend](https://github.com/localsend/localsend), [JingMatrix/LSPosed](https://github.com/JingMatrix/LSPosed), [luckyzyx/LuckyTool](https://github.com/luckyzyx/LuckyTool) — внешние приложения, скачиваемые по запросу пользователя напрямую из официальных релизов.

## Лицензия

MIT, см. `LICENSE`. Проект не связан с производителями телефонов.
