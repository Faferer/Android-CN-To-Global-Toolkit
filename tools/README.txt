ADB

Программа ищет adb.exe в таком порядке:

1. Переменная окружения OP16_ADB (полный путь к adb.exe).
2. Папка platform-tools рядом с папкой программы.
3. Папка platform-tools уровнем выше.
4. Эта папка tools\.
5. %LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe
6. C:\platform-tools\adb.exe
7. adb.exe в PATH.

Проще всего: распакуйте platform-tools рядом с op16.ps1 так, чтобы получилось
  OnePlus16-Toolkit\platform-tools\adb.exe

Скачать: https://developer.android.com/tools/releases/platform-tools
