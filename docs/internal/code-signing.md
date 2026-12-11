> **Internal maintainer doc / не для пользователей.** Цены, требования и черновики заявок на код-подпись.

# Code signing / Код-подпись

Цель — подписать `AndroidToolkit.exe` (и, при желании, установщик), чтобы Windows SmartScreen не показывал «Unknown publisher», а антивирусы реже срабатывали на эвристику. Подпись не делает безопасным `adb.exe` и не отменяет поведенческие детекты.

## Варианты

### 1. Certum Open Source Code Signing

- Страница: https://shop.certum.eu/open-source-code-signing.html
- Бесплатный сертификат для open-source проектов (обычно на 1 год), OSS-лицензия, публичный репозиторий.
- Заявку подаёт владелец проекта; нужна верификация личности/организации.
- Подпись через SimplySign/облачный сертификат + `signtool`.
- Для нашего проекта: MIT, публичный GitHub — формально подходит. Решение за Certum; функциональность (ADB, деблоат, root) они могут проверять.

### 2. SignPath Foundation

- Условия: https://signpath.org/terms
- Бесплатная подпись для OSS через SignPath.io, сертификат выдается SignPath Foundation.
- **Важно:** у них есть правило **«No hacking tools»** — нельзя подписывать софт, который обходит защитные механизмы. Наш тулкит делает деблоат/глобализацию, Temporary Root, FakeCrossProfileTest — это может быть признано нарушением.
- Также нельзя включать **proprietary** компоненты; `adb.exe` из Android platform-tools — не OSI-лицензия, его придётся исключить из подписываемого пакета.
- Требуется Code signing policy на главной странице, роли (author/reviewer/approver), MFA, сборка из исходников.
- **Вывод:** SignPath Foundation для текущего вида проекта, скорее всего, откажет. Подавать имеет смысл только если разделить на «безопасный установщик/лончер» без ADB и без root/exploit-функций.

### 3. Коммерческий OV/EV сертификат

- DigiCert, Sectigo, GlobalSign, Certum и др.; OV ~$200–500/год, EV дороже.
- Требуется юридическое лицо/подтверждение личности, адрес, телефон, иногда нотариальные документы.
- EV сразу даёт репутацию SmartScreen; OV набирает её со временем.
- Для индивидуального разработчика из РФ могут быть ограничения по оплате/верификации; надежнее — юрлицо в стране, которую принимает CA.

### 4. Azure Trusted Signing

- Дешево, но требует организацию с историей в US/Canada/EU/UK; для текущего проекта, скорее всего, не подходит.

## Что нужно подготовить

1. `AndroidToolkit.exe` с метаданными: ProductName, FileDescription, CompanyName, FileVersion/ProductVersion.
2. Подпись в `tools\pack.ps1` или GitHub Actions:
   ```powershell
   signtool sign /fd SHA256 /tr http://timestamp.digicert.com /td SHA256 /a AndroidToolkit.exe
   signtool verify /pa /v AndroidToolkit.exe
   ```
3. Code signing policy на главной странице/в SECURITY:
   - «Free code signing provided by SignPath.io, certificate by SignPath Foundation» — если SignPath;
   - роли: committers/reviewers/approvers — `Faferer`;
   - privacy: тулкит не собирает телеметрию, работает локально через ADB.
4. Не подписывать чужие бинарники: `adb.exe`, `fastboot.exe`, APK. Подписывается только наш exe/установщик.
5. ZIP нельзя подписать Authenticode. Для ZIP — `SHA256SUMS.txt`; при желании GPG/minisign.
6. После подписи: отправить exe в Microsoft Defender false-positive, проверить SmartScreen, добавить VirusTotal-ссылку.

## Черновик заявки (EN)

```
Project: Android CN-to-Global Toolkit
Repository: https://github.com/Faferer/Android-CN-To-Global-Toolkit
License: MIT (OSI-approved)
Description: Open-source Windows/ADB toolkit that helps owners of Chinese Android
phones (ColorOS/OxygenOS/HyperOS/MIUI/OriginOS/One UI) remove preinstalled CN
bloatware, restore Google services and configure notifications/NFC/search.
Binary to sign: AndroidToolkit.exe (launcher), built from this repository.
Build: tools\pack.ps1 on Windows; source and build scripts are public.
No telemetry, no ads, no bundled proprietary code in our executable.
The toolkit uses Google Android platform-tools (adb.exe) as an external dependency;
adb.exe is not covered by this signing request.
Maintainer: Faferer (GitHub), contact: ...
```

## Ограничения

- Подпись не уберет эвристику на ADB/скрипты и не позволит подписать FakeCrossProfileTest (он обязан остаться на тестовом ключе AOSP).
- Сертификат — это юридическая ответственность; заявку и верификацию проходит владелец проекта, не автоматика.
- Пока подписи нет, используйте SHA256 + VirusTotal + отчеты о ложных срабатываниях.

## Цены (2026, за 1 год, официальные прайсы)

| Вариант | Цена | Кому |
|---|---|---|
| Certum Open Source Code Signing (set: карта + ридер) | **€69** | только физлицо, публичный OSS-проект, не для коммерческого софта |
| Certum Standard OV — electronic code (своя карта/ридер) | **€139** | физлицо или организация |
| Certum Standard OV — set (карта + ридер) | **€169** | физлицо или организация |
| Certum Standard OV — cloud (SimplySign) | **€209** | физлицо или организация, без физической карты |
| Certum EV — electronic code (своя карта/ридер) | **€329** | только организация |
| Certum EV — cloud (SimplySign) | **€379** | только организация, нужен физический офис |
| DigiCert OV/EV | от **$696 / $972** в год (по странице; вариант и токен влияют) | OV — физлицо/организация, EV — организация |
| Sectigo | от **$536.25/год** при 5-летнем плане; короче/EV — дороже; реселлеры OV от ~$216 | OV/EV |
| Azure Trusted Signing | **$9.99/мес** | организация с историей в US/Canada/EU/UK, для РФ обычно не подходит |
| SignPath Foundation | бесплатно | OSS, но правило «No hacking tools» + `adb.exe` не OSS — скорее откажут |

Важно с 2026 года: максимальный срок код-сертификата — **459 дней**, multi-year продукты требуют перевыпуска. **EV больше не даёт мгновенную репутацию SmartScreen** (с 2024): и OV, и EV набирают её со временем. EV нужен в основном для подписи драйверов Windows.

## Certum Open Source: пошагово

1. Открыть https://shop.certum.eu/open-source-code-signing.html, добавить set (€69), создать аккаунт Certum Store, оплатить. Способ оплаты/доставки зависит от страны; для РФ могут быть ограничения — уточнять у support.
2. В Certum Store: «Data security products» → активировать сертификат. Выбрать верификацию: автоматическая (рекомендуется), пункт регистрации, нотариус или фото с паспортом в руках (обе стороны документа).
3. Загрузить:
   - паспорт/ID;
   - счёт за коммуналку на своё имя (газ/свет/вода/телефон);
   - URL публичного проекта. В репозитории должно быть видно, что проект ваш: добавьте в README/AUTHORS своё ФИО и ссылку на GitHub-профиль. Без этого Certum может отказать.
4. Дождаться карты cryptoCertum + ридера (курьер), установить proCertum CardManager и драйверы, задать PIN.
5. Подписывать exe:
   ```powershell
   signtool sign /fd SHA256 /tr http://timestamp.digicert.com /td SHA256 /n "Open Source Developer <ФИО>" AndroidToolkit.exe
   signtool verify /pa /v AndroidToolkit.exe
   ```
6. Собрать ZIP после подписи exe, положить `SHA256SUMS.txt`, загрузить в GitHub Release. ZIP отдельно не подписывается Authenticode.

Ограничения OSS-сертификата: только физлицо, поле Organization = «Open Source Developer», нельзя подписывать коммерчески распространяемый софт (иначе отзыв). Тулкит бесплатный/MIT — формально подходит, но решение за Certum.

## Практика для РФ

- Certum — Польша; оплата российскими картами и доставка карты в РФ могут не работать из-за банковских/курьерских ограничений. Это надо уточнять у Certum support до покупки.
- Cloud-вариант (€209 Standard / €379 EV) не требует доставки карты, но оплата и верификация всё равно нужны; для физлица из РФ может не пройти.
- Если есть юрлицо/карта/адрес в стране, которую принимает CA, — процесс реальнее. EV — только организация с физическим офисом.
- SignPath Foundation для текущего тулкита (ADB, деблоат, root, FakeCrossProfileTest) с высокой вероятностью откажет по правилу «No hacking tools»; подавать имеет смысл только на отдельный «безопасный» лончер без ADB/эксплойтов.
