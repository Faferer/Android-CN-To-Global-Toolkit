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
