# analyzer.ps1 - Анализатор APK перед установкой (права, SDK, SHA-256 подписи), инкрементальный бэкап DCIM/Documents и твики экрана/анимаций/бэндов.

if (-not ('Op16ApkInspector' -as [type])) {
    Add-Type -AssemblyName 'System.IO.Compression', 'System.IO.Compression.FileSystem', 'System.Security' -ErrorAction SilentlyContinue
    $op16ApkCs = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;

public class Op16ApkInfo {
    public string PackageName = "";
    public long VersionCode = 0;
    public string VersionName = "";
    public int MinSdk = 0;
    public int TargetSdk = 0;
    public List<string> Permissions = new List<string>();
    public string CertSha256 = "";
    public string CertSubject = "";
    public string FileSha256 = "";
    public bool HasV2SigBlock = false;
    public int SplitCount = 1;
    public long SizeBytes = 0;
}

public static class Op16ApkInspector {
    public static Op16ApkInfo Inspect(string path) {
        var info = new Op16ApkInfo();
        var fi = new FileInfo(path);
        info.SizeBytes = fi.Length;

        using (var sha = SHA256.Create())
        using (var fs = File.OpenRead(path)) {
            info.FileSha256 = BitConverter.ToString(sha.ComputeHash(fs)).Replace("-", "");
        }

        string apkToInspect = path;
        string tempApk = null;
        try {
            if (!path.EndsWith(".apk", StringComparison.OrdinalIgnoreCase)) {
                using (var bundle = ZipFile.OpenRead(path)) {
                    ZipArchiveEntry baseEntry = null;
                    int count = 0;
                    foreach (var e in bundle.Entries) {
                        if (e.FullName.EndsWith(".apk", StringComparison.OrdinalIgnoreCase)) {
                            count++;
                            if (baseEntry == null || e.Name.Equals("base.apk", StringComparison.OrdinalIgnoreCase))
                                baseEntry = e;
                        }
                    }
                    info.SplitCount = Math.Max(1, count);
                    if (baseEntry != null) {
                        tempApk = Path.Combine(Path.GetTempPath(), "actg_inspect_" + Guid.NewGuid().ToString("N").Substring(0, 8) + ".apk");
                        baseEntry.ExtractToFile(tempApk, true);
                        apkToInspect = tempApk;
                    } else {
                        return info;
                    }
                }
            }

            info.HasV2SigBlock = CheckV2SigBlock(apkToInspect);

            using (var zip = ZipFile.OpenRead(apkToInspect)) {
                var man = zip.GetEntry("AndroidManifest.xml");
                if (man != null) {
                    using (var ms = new MemoryStream())
                    using (var es = man.Open()) {
                        es.CopyTo(ms);
                        ParseAxml(ms.ToArray(), info);
                    }
                }

                foreach (var e in zip.Entries) {
                    if (e.FullName.StartsWith("META-INF/", StringComparison.OrdinalIgnoreCase) &&
                        (e.Name.EndsWith(".RSA", StringComparison.OrdinalIgnoreCase) ||
                         e.Name.EndsWith(".DSA", StringComparison.OrdinalIgnoreCase) ||
                         e.Name.EndsWith(".EC", StringComparison.OrdinalIgnoreCase))) {
                        using (var ms = new MemoryStream())
                        using (var es = e.Open()) {
                            es.CopyTo(ms);
                            var cmsType = Type.GetType("System.Security.Cryptography.Pkcs.SignedCms, System.Security", false);
                            if (cmsType != null) {
                                var cms = Activator.CreateInstance(cmsType);
                                cmsType.GetMethod("Decode", new Type[] { typeof(byte[]) }).Invoke(cms, new object[] { ms.ToArray() });
                                var certs = cmsType.GetProperty("Certificates").GetValue(cms, null) as System.Collections.ICollection;
                                if (certs != null && certs.Count > 0) {
                                    foreach (var certObj in certs) {
                                        var cert = certObj as System.Security.Cryptography.X509Certificates.X509Certificate2;
                                        if (cert != null) {
                                            info.CertSubject = cert.Subject ?? "";
                                            using (var sha = SHA256.Create()) {
                                                info.CertSha256 = BitConverter.ToString(sha.ComputeHash(cert.RawData)).Replace("-", "");
                                            }
                                            break;
                                        }
                                    }
                                }
                            }
                        }
                        break;
                    }
                }
            }
        } finally {
            if (tempApk != null && File.Exists(tempApk)) {
                try { File.Delete(tempApk); } catch { }
            }
        }
        return info;
    }

    private static bool CheckV2SigBlock(string apkPath) {
        try {
            byte[] tail = new byte[Math.Min(65536, (int)new FileInfo(apkPath).Length)];
            using (var fs = File.OpenRead(apkPath)) {
                fs.Seek(-tail.Length, SeekOrigin.End);
                fs.Read(tail, 0, tail.Length);
            }
            string marker = Encoding.ASCII.GetString(tail);
            return marker.Contains("APK Sig Block 42");
        } catch {
            return false;
        }
    }

    private static void ParseAxml(byte[] data, Op16ApkInfo info) {
        if (data.Length < 16) return;
        int pos = 8; // skip RES_XML_TYPE header
        var strings = new List<string>();
        var resIds = new List<int>();

        while (pos + 8 <= data.Length) {
            ushort chunkType = BitConverter.ToUInt16(data, pos);
            uint headerSize = BitConverter.ToUInt16(data, pos + 2);
            uint chunkSize = BitConverter.ToUInt32(data, pos + 4);
            if (chunkSize < 8 || pos + chunkSize > data.Length) break;

            if (chunkType == 0x0001) { // RES_STRING_POOL_TYPE
                int strCount = BitConverter.ToInt32(data, pos + 8);
                uint flags = BitConverter.ToUInt32(data, pos + 16);
                int strStart = BitConverter.ToInt32(data, pos + 20);
                bool isUtf8 = (flags & (1 << 8)) != 0;
                int offsetsBase = pos + (int)headerSize;
                int poolBase = pos + strStart;
                for (int i = 0; i < strCount && offsetsBase + i * 4 + 4 <= data.Length; i++) {
                    int sOff = BitConverter.ToInt32(data, offsetsBase + i * 4);
                    int abs = poolBase + sOff;
                    if (abs < 0 || abs >= pos + (int)chunkSize) { strings.Add(""); continue; }
                    strings.Add(ReadPoolString(data, abs, isUtf8));
                }
            } else if (chunkType == 0x0180) { // RES_XML_RESOURCE_MAP_TYPE
                int cnt = ((int)chunkSize - (int)headerSize) / 4;
                for (int i = 0; i < cnt; i++) {
                    resIds.Add(BitConverter.ToInt32(data, pos + (int)headerSize + i * 4));
                }
            } else if (chunkType == 0x0102) { // RES_XML_START_ELEMENT_TYPE
                int nameIdx = BitConverter.ToInt32(data, pos + 20);
                ushort attrStart = BitConverter.ToUInt16(data, pos + 24);
                ushort attrSize = BitConverter.ToUInt16(data, pos + 26);
                ushort attrCount = BitConverter.ToUInt16(data, pos + 28);
                string tag = (nameIdx >= 0 && nameIdx < strings.Count) ? strings[nameIdx] : "";
                int aBase = pos + (int)headerSize - 16 + 16; // attributes immediately follow 36-byte START_ELEMENT
                aBase = pos + 16 + attrStart;
                for (int a = 0; a < attrCount && aBase + (a + 1) * attrSize <= pos + (int)chunkSize; a++) {
                    int off = aBase + a * attrSize;
                    int aNameIdx = BitConverter.ToInt32(data, off + 4);
                    int aRawIdx = BitConverter.ToInt32(data, off + 8);
                    byte valType = data[off + 15];
                    int valData = BitConverter.ToInt32(data, off + 16);
                    string aName = (aNameIdx >= 0 && aNameIdx < strings.Count) ? strings[aNameIdx] : "";
                    int resId = (aNameIdx >= 0 && aNameIdx < resIds.Count) ? resIds[aNameIdx] : 0;
                    string sVal = (valType == 0x03 && valData >= 0 && valData < strings.Count)
                        ? strings[valData]
                        : (aRawIdx >= 0 && aRawIdx < strings.Count ? strings[aRawIdx] : "");

                    if (tag == "manifest") {
                        if (aName == "package") info.PackageName = sVal;
                        else if (aName == "versionCode" || resId == 0x0101021b) info.VersionCode = (uint)valData;
                        else if (aName == "versionName" || resId == 0x0101021c) info.VersionName = sVal;
                    } else if (tag == "uses-sdk") {
                        if (aName == "minSdkVersion" || resId == 0x0101020c) info.MinSdk = (valType == 0x03) ? SafeInt(sVal) : valData;
                        else if (aName == "targetSdkVersion" || resId == 0x01010270) info.TargetSdk = (valType == 0x03) ? SafeInt(sVal) : valData;
                    } else if (tag == "uses-permission" || tag == "uses-permission-sdk-23") {
                        if ((aName == "name" || resId == 0x01010003) && !string.IsNullOrEmpty(sVal)) {
                            if (!info.Permissions.Contains(sVal)) info.Permissions.Add(sVal);
                        }
                    }
                }
            }
            pos += (int)chunkSize;
        }
    }

    private static int SafeInt(string s) {
        int v = 0; int.TryParse(s, out v); return v;
    }

    private static string ReadPoolString(byte[] data, int abs, bool isUtf8) {
        try {
            if (isUtf8) {
                int len1 = data[abs++];
                if ((len1 & 0x80) != 0) { abs++; } // utf16 len
                int byteLen = data[abs++];
                if ((byteLen & 0x80) != 0) { byteLen = ((byteLen & 0x7F) << 8) | data[abs++]; }
                if (abs + byteLen > data.Length) return "";
                return Encoding.UTF8.GetString(data, abs, byteLen);
            } else {
                int charLen = BitConverter.ToUInt16(data, abs);
                abs += 2;
                if ((charLen & 0x8000) != 0) {
                    charLen = ((charLen & 0x7FFF) << 16) | BitConverter.ToUInt16(data, abs);
                    abs += 2;
                }
                int bLen = charLen * 2;
                if (abs + bLen > data.Length) return "";
                return Encoding.Unicode.GetString(data, abs, bLen);
            }
        } catch {
            return "";
        }
    }
}
'@
    if ($PSVersionTable.PSEdition -eq 'Core') {
        Add-Type -TypeDefinition $op16ApkCs
    } else {
        Add-Type -ReferencedAssemblies 'System.IO.Compression', 'System.IO.Compression.FileSystem', 'System.Security' -TypeDefinition $op16ApkCs
    }
}

function Inspect-LocalApk {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { throw ('Файл не найден: ' + $Path) }
    $raw = [Op16ApkInspector]::Inspect($Path)

    $dangerMap = @(
        'READ_SMS', 'SEND_SMS', 'RECEIVE_SMS', 'READ_CALL_LOG', 'WRITE_CALL_LOG',
        'PROCESS_OUTGOING_CALLS', 'BIND_ACCESSIBILITY_SERVICE', 'SYSTEM_ALERT_WINDOW',
        'REQUEST_INSTALL_PACKAGES', 'QUERY_ALL_PACKAGES', 'READ_CONTACTS',
        'ACCESS_FINE_LOCATION', 'ACCESS_BACKGROUND_LOCATION', 'CAMERA', 'RECORD_AUDIO'
    )
    $risks = New-Object System.Collections.Generic.List[string]
    foreach ($p in @($raw.Permissions)) {
        foreach ($d in $dangerMap) {
            if ($p -match ($d + '$')) { [void]$risks.Add($d); break }
        }
    }

    $installedVer = 0L
    $installedSigNote = 'Не установлено на подключённом телефоне'
    $isInstalled = $false
    if ($raw.PackageName -and ($script:Serial -or @(Get-Devices).Count -gt 0)) {
        try {
            Ensure-Device
            $dump = Invoke-Sh ('dumpsys package ' + $raw.PackageName) -AllowFail
            if ($dump -and $dump -notmatch 'Unable to find package') {
                $isInstalled = $true
                if ($dump -match 'versionCode=(\d+)') { $installedVer = [long]$matches[1] }
                $instLine = ''
                if ($dump -match 'installerPackageName=(\S+)') { $instLine = $matches[1] }
                $installedSigNote = 'Уже установлено (vCode ' + $installedVer + $(if ($instLine) { ', источник: ' + $instLine } else { '' }) + ')'
            }
        } catch { }
    }

    $sigText = if ($raw.CertSha256) {
        'v1/JAR + ' + $(if ($raw.HasV2SigBlock) { 'v2/v3' } else { 'no-v2' }) + ' | Cert SHA256: ' + $raw.CertSha256
    } elseif ($raw.HasV2SigBlock) {
        'APK Signature Scheme v2/v3 (без legacy v1 META-INF)'
    } else {
        'Подпись не распознана (возможно, тестовый/неподписанный билд)'
    }

    return [pscustomobject]@{
        FileName         = [IO.Path]::GetFileName($Path)
        SizeMb           = [Math]::Round($raw.SizeBytes / 1MB, 2)
        SplitCount       = $raw.SplitCount
        PackageName      = $raw.PackageName
        VersionCode      = $raw.VersionCode
        VersionName      = $raw.VersionName
        MinSdk           = $raw.MinSdk
        TargetSdk        = $raw.TargetSdk
        Permissions      = @($raw.Permissions)
        DangerousPerms   = @($risks | Sort-Object -Unique)
        SignatureInfo    = $sigText
        CertSubject      = $raw.CertSubject
        CertSha256       = $raw.CertSha256
        FileSha256       = $raw.FileSha256
        IsInstalled      = $isInstalled
        InstalledVersion = $installedVer
        DeviceStatus     = $installedSigNote
    }
}

function Invoke-MediaBackup {
    <#
    .SYNOPSIS
      Инкрементальный бэкап DCIM / Pictures / Documents / Download на ПК с пропуском уже скопированных файлов (дозаливка).
    #>
    param(
        [string[]]$Folders = @('DCIM', 'Pictures', 'Documents'),
        [string]$OutputDir = '',
        [scriptblock]$OnProgress = $null
    )
    Ensure-Device
    $prof = Get-DeviceProfile
    $baseOut = if ($OutputDir) { $OutputDir } else { Join-Path $script:DataDir ('media-backup\' + ($prof.Model -replace '[^A-Za-z0-9_-]', '_')) }
    if (-not (Test-Path -LiteralPath $baseOut)) { New-Item -ItemType Directory -Path $baseOut -Force | Out-Null }

    $copied = 0
    $skipped = 0
    $failed = 0
    $totalBytes = 0L

    Head ('Инкрементальный бэкап медиафайлов с ' + $prof.Model)
    foreach ($f in $Folders) {
        $cleanF = ($f -replace '[^A-Za-z0-9_/-]', '').Trim('/')
        if (-not $cleanF) { continue }
        $remoteRoot = '/sdcard/' + $cleanF
        # Перечисляем файлы с размером (%s размер в байтах, двоеточие без кавычек совместимо с toybox и Windows)
        $rawList = Invoke-Sh ('find ' + $remoteRoot + ' -type f -exec stat -c %s:%n {} + 2>/dev/null') -AllowFail
        if (-not $rawList) { $rawList = Invoke-Sh ('find ' + $remoteRoot + ' -type f') -AllowFail }
        $entries = New-Object System.Collections.Generic.List[object]
        foreach ($line in @($rawList -split "`r?`n")) {
            $t = $line.Trim()
            if (-not $t -or $t -match 'No such file|Permission denied') { continue }
            if ($t -match '^(\d+)[:\|](/sdcard/.+)$') {
                $entries.Add([pscustomobject]@{ Size = [long]$matches[1]; Path = $matches[2] })
            } elseif ($t -match '^(/sdcard/.+)$') {
                $entries.Add([pscustomobject]@{ Size = -1L; Path = $matches[1] })
            }
        }
        Say ('  ' + $cleanF + ': ' + (T 'файлов = ') + $entries.Count)
        foreach ($e in $entries) {
            $rel = ($e.Path -replace '^/sdcard/', '').Replace('/', '\')
            $localFile = Join-Path $baseOut $rel
            $localParent = Split-Path -Parent $localFile
            if (-not (Test-Path -LiteralPath $localParent)) { New-Item -ItemType Directory -Path $localParent -Force | Out-Null }
            if (Test-Path -LiteralPath $localFile) {
                $curLen = (Get-Item -LiteralPath $localFile).Length
                if (($e.Size -lt 0 -and $curLen -gt 0) -or ($e.Size -ge 0 -and $curLen -eq $e.Size)) {
                    $skipped++
                    if ($OnProgress) { & $OnProgress $e.Path 'skip' $copied $skipped }
                    continue
                }
            }
            try {
                Invoke-Adb -Arguments @('-s', $script:Serial, 'pull', $e.Path, $localFile) -Timeout 300 | Out-Null
                if (Test-Path -LiteralPath $localFile) {
                    $copied++
                    $totalBytes += (Get-Item -LiteralPath $localFile).Length
                    if ($OnProgress) { & $OnProgress $e.Path 'copy' $copied $skipped }
                } else {
                    $failed++
                }
            } catch {
                $failed++
                Warn ('  [!] ' + $e.Path + ' -> ' + $_.Exception.Message)
            }
        }
    }
    $mb = [Math]::Round($totalBytes / 1MB, 1)
    Ok ((T 'Бэкап завершён: новых = ') + $copied + ' (' + $mb + ' MB), ' + (T 'пропущено дублей = ') + $skipped + $(if ($failed -gt 0) { ', ' + (T 'ошибок = ') + $failed } else { '' }))
    Say ('  Папка на ПК: ' + $baseOut)
    return [pscustomobject]@{ OutputDir = $baseOut; Copied = $copied; Skipped = $skipped; Failed = $failed; Megabytes = $mb }
}

function Get-VivoFeedFlagItems {
    return @(
        @{ Ns = 'system'; Key = 'hiboard_enabled'; Val = '0'; Package = 'com.vivo.hiboard' }
        @{ Ns = 'secure'; Key = 'simple_hiboard_enabled'; Val = '0'; Package = 'com.vivo.hiboard' }
        @{ Ns = 'global'; Key = 'smart_launcher'; Val = '0'; Package = 'com.vivo.hiboard' }
    )
}

function Get-ActiveFeedState {
    param($Profile, $Installed, $Disabled)
    $feedPkgs = @('com.coloros.assistantscreen', 'com.heytap.pictorial', 'com.mi.globalminusscreen', 'com.miui.android.fashiongallery', 'com.samsung.android.app.spage', 'com.vivo.hiboard')
    $present = @($feedPkgs | Where-Object { $Installed.ContainsKey($_) })
    $active = New-Object System.Collections.Generic.List[string]
    if ($Profile -and $Profile.IsVivo) {
        $items = Get-VivoFeedFlagItems
        $vivoFlags = @{}
        $cmd = ($items | ForEach-Object { "echo `"$($_.Ns)/$($_.Key)=`$(settings get $($_.Ns) $($_.Key))`"" }) -join '; '
        $out = Invoke-Sh $cmd -AllowFail
        foreach ($line in @($out -split "`r?`n")) {
            if ($line -match '^([^=]+)=(.*)$') { $vivoFlags[$Matches[1].Trim()] = $Matches[2].Trim() }
        }
        foreach ($pkg in $present) {
            if ($Disabled.ContainsKey($pkg)) { continue }
            if ($pkg -eq 'com.vivo.hiboard') {
                $isOn = $false
                foreach ($pf in $items) {
                    $fv = $vivoFlags[$pf.Ns + '/' + $pf.Key]
                    if ($fv -and $fv -ne 'null' -and $fv -ne $pf.Val) { $isOn = $true; break }
                }
                if ($isOn) { [void]$active.Add($pkg) }
            } else {
                [void]$active.Add($pkg)
            }
        }
    } else {
        foreach ($pkg in $present) {
            if (-not $Disabled.ContainsKey($pkg)) { [void]$active.Add($pkg) }
        }
    }
    return [pscustomobject]@{ Present = $present; Active = $active.ToArray() }
}

function Get-DisplayCapabilities {
    param($Profile = $null, $Installed = $null, $Disabled = $null)
    Ensure-Device
    if (-not $Profile) { $Profile = Get-DeviceProfile }
    if (-not $Installed) { $Installed = Get-PackageSet }
    if (-not $Disabled) { $Disabled = Get-PackageSet @('-d') }

    $disp = Invoke-Sh 'dumpsys display' -AllowFail
    $rateSet = New-Object System.Collections.Generic.HashSet[int]
    foreach ($line in @($disp -split "`r?`n")) {
        if ($line -match 'supportedModes|DisplayModeRecord|DisplayMode\{|mBaseDisplayInfo|refreshRate=|fps=') {
            foreach ($m in [regex]::Matches($line, '(?:fps|refreshRate)=([0-9]+(?:\.[0-9]+)?)')) {
                $v = 0.0
                if ([double]::TryParse($m.Groups[1].Value, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v)) {
                    $hz = [int][Math]::Round($v)
                    if ($hz -ge 45 -and $hz -le 240) { [void]$rateSet.Add($hz) }
                }
            }
            foreach ($am in [regex]::Matches($line, 'alternativeRefreshRates=\[([^\]]+)\]')) {
                foreach ($tok in ($am.Groups[1].Value -split ',')) {
                    $v = 0.0
                    if ([double]::TryParse($tok.Trim(), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v)) {
                        $hz = [int][Math]::Round($v)
                        if ($hz -ge 45 -and $hz -le 240) { [void]$rateSet.Add($hz) }
                    }
                }
            }
        }
    }
    $rates = @($rateSet | Sort-Object)
    $maxHz = if ($rates.Count -gt 0) { [int]$rates[$rates.Count - 1] } else { 0 }
    $minHz = if ($rates.Count -gt 0) { [int]$rates[0] } else { 0 }

    $curAnim = (Invoke-Sh 'settings get global window_animation_scale' -AllowFail).Trim()
    $curMin = (Invoke-Sh 'settings get system min_refresh_rate' -AllowFail).Trim()
    $curPeak = (Invoke-Sh 'settings get system peak_refresh_rate' -AllowFail).Trim()
    $curVivoHz = if ($Profile -and $Profile.IsVivo) { (Invoke-Sh 'settings get global vivo_screen_refresh_rate_mode' -AllowFail).Trim() } else { '' }

    $feedState = Get-ActiveFeedState -Profile $Profile -Installed $Installed -Disabled $Disabled
    $feedPresent = $feedState.Present
    $feedActive = $feedState.Active
    $su = (Invoke-Sh 'command -v su || echo none' -AllowFail).Trim()

    return [pscustomobject]@{
        Profile          = $Profile
        Rates            = $rates
        MaxHz            = $maxHz
        MinHz            = $minHz
        SupportsHighHz   = ($rates.Count -gt 1 -or $maxHz -gt 60)
        CurAnimScale     = $(if ($curAnim -and $curAnim -ne 'null') { $curAnim } else { '1.0' })
        CurMinHz         = $(if ($curMin -and $curMin -ne 'null') { $curMin } else { '' })
        CurPeakHz        = $(if ($curPeak -and $curPeak -ne 'null') { $curPeak } else { '' })
        CurVivoHzMode    = $(if ($curVivoHz -and $curVivoHz -ne 'null') { $curVivoHz } else { '' })
        FeedPresentCount = $feedPresent.Count
        FeedActiveCount  = $feedActive.Count
        HasRoot          = ($su -and $su -ne 'none')
    }
}

function Get-GlobalizationStatus {
    Ensure-Device
    $prof = Get-DeviceProfile
    $feat = Get-FeatureSupport -Profile $prof
    $pkgs = Get-PackageSet
    $disabled = Get-PackageSet @('-d')

    $isOff = { param($p) (-not $pkgs.ContainsKey($p)) -or $disabled.ContainsKey($p) }
    $getSet = { param($ns, $k) ((Invoke-Sh ('settings get ' + $ns + ' ' + $k) -AllowFail).Trim()) }

    $anim = & $getSet 'global' 'window_animation_scale'
    $dns = & $getSet 'global' 'private_dns_mode'
    $dnsHost = & $getSet 'global' 'private_dns_specifier'
    $nfc = & $getSet 'secure' 'nfc_payment_foreground'
    $adSw = & $getSet 'system' 'oplus_customize_ad_switch'
    $apkV = & $getSet 'global' 'package_verifier_enable'
    $srch = & $getSet 'global' 'supportIndicatorEntryMenu'
    $pwr = & $getSet 'secure' 'speech_assist_power_wakeup'
    $gmsSet = & $getSet 'global' 'oplus_gms_enable'

    $feedState = Get-ActiveFeedState -Profile $prof -Installed $pkgs -Disabled $disabled
    $feedPresent = $feedState.Present
    $feedActive = $feedState.Active

    $linkPkgs = @('com.oplus.heysynergy', 'com.oplus.synergy')
    $linkPresent = @($linkPkgs | Where-Object { $pkgs.ContainsKey($_) })
    $linkActive = @($linkPresent | Where-Object { -not $disabled.ContainsKey($_) })

    $adPkgsColor = @('com.opos.ads', 'com.oplus.statistics.rom', 'com.oplus.metis', 'com.oplus.logkit', 'com.oplus.crashbox', 'com.oplus.commercial', 'com.nearme.instant.platform')
    $adPkgsMi = @('com.miui.msa.global', 'com.miui.systemAdSolution', 'com.miui.analytics')
    $adPkgsVivo = @('com.vivo.ad', 'com.vivo.easyshare.ad', 'com.vivo.apprecommend')
    $adActiveColor = @($adPkgsColor | Where-Object { $pkgs.ContainsKey($_) -and -not $disabled.ContainsKey($_) })
    $adActiveMi = @($adPkgsMi | Where-Object { $pkgs.ContainsKey($_) -and -not $disabled.ContainsKey($_) })
    $adActiveVivo = @($adPkgsVivo | Where-Object { $pkgs.ContainsKey($_) -and -not $disabled.ContainsKey($_) })
    $vivoAdFlagsOk = $true
    if ($prof.IsVivo) {
        $adProfVivo = Get-SmartAdProfile -Profile $prof
        foreach ($fl in $adProfVivo.Flags) {
            $curFl = & $getSet $fl.Ns $fl.Key
            if ($fl.Key -in @('vivo_ad_switch', 'personalized_ad_enabled')) {
                if ($curFl -ne $fl.Val) { $vivoAdFlagsOk = $false; break }
            } elseif ($curFl -and $curFl -ne 'null' -and $curFl -ne $fl.Val) {
                $vivoAdFlagsOk = $false; break
            }
        }
    }

    $hasNfcHw = $true
    try {
        $hw = (Invoke-Sh 'pm has-feature android.hardware.nfc' -AllowFail).Trim()
        if ($hw -eq 'false') { $hasNfcHw = $false }
    } catch { }

    $pwrBind = $null
    try { $pwrBind = Get-PowerBinding } catch { }

    # Проверка ролей Google
    $roleDialer = (Invoke-Sh 'cmd role get-role-holders --user 0 android.app.role.DIALER' -AllowFail).Trim()
    $roleSms = (Invoke-Sh 'cmd role get-role-holders --user 0 android.app.role.SMS' -AllowFail).Trim()
    $hasGoogleRoleApps = ($pkgs.ContainsKey('com.google.android.dialer') -or $pkgs.ContainsKey('com.google.android.apps.messaging') -or $pkgs.ContainsKey('com.android.chrome'))
    $rolesDone = (($roleDialer -match 'com\.google\.android\.dialer') -or -not $pkgs.ContainsKey('com.google.android.dialer')) -and (($roleSms -match 'com\.google\.android\.apps\.messaging') -or -not $pkgs.ContainsKey('com.google.android.apps.messaging'))

    $makeRow = {
        param([string]$Id, [string]$Title, [string]$Category, [bool]$Applied, [bool]$Eligible, [string]$StatusKind, [string]$StatusText, [string]$Persist, [string]$Desc)
        [pscustomobject]@{
            Id          = $Id
            Title       = $Title
            Category    = $Category
            Applied     = $Applied
            Eligible    = $Eligible
            StatusKind  = $StatusKind   # Applied | Pending | NotNeeded | NotSupported
            StatusText  = $StatusText
            Persistence = $Persist
            Desc        = $Desc
        }
    }

    $items = New-Object System.Collections.Generic.List[object]

    # 1. Боковой экран Breeno / Minus Screen
    if ($feedPresent.Count -eq 0) {
        $items.Add((& $makeRow 'breeno_feed' 'Боковой свайп: убрать китайский Breeno Feed / Minus Screen' 'Экран' $false $false 'NotNeeded' 'Не требуется' 'Постоянно (после OTA проверить)' 'На этой прошивке нет Breeno Feed / OriginOS Minus Screen / Samsung Free'))
    } elseif ($feedActive.Count -eq 0) {
        $items.Add((& $makeRow 'breeno_feed' 'Боковой свайп: убрать китайский Breeno Feed / Minus Screen' 'Экран' $true $false 'Applied' 'Применён' 'Постоянно (после OTA проверить)' 'Боковой рекламный экран уже отключён'))
    } else {
        $items.Add((& $makeRow 'breeno_feed' 'Боковой свайп: убрать китайский Breeno Feed / Minus Screen' 'Экран' $false $true 'Pending' 'Не применён' 'Постоянно (после OTA проверить)' ('Отключит: ' + ($feedActive -join ', '))))
    }

    # 2. GMS
    $idleList = if (Get-Command -Name 'Get-DeviceIdleWhitelist' -ErrorAction SilentlyContinue) {
        @(Get-DeviceIdleWhitelist)
    } else {
        @((Invoke-Sh 'cmd deviceidle whitelist' -AllowFail) -split "`r?`n" | ForEach-Object { if ($_ -match ',([A-Za-z0-9_.]+),') { $Matches[1] } })
    }
    $gmsActive = $pkgs.ContainsKey('com.google.android.gms') -and (-not $disabled.ContainsKey('com.google.android.gms'))
    $gmsWhitelisted = ($idleList -contains 'com.google.android.gms')
    if ($gmsActive -and ($gmsSet -ne '0') -and (-not $prof.IsCn)) {
        $items.Add((& $makeRow 'gms_doze' 'Активировать GMS + проверка Play Маркета' 'Google' $true $false 'Applied' 'Уже так (Global)' 'Постоянно' 'На Global-прошивке сервисы Google уже встроены и активны'))
    } elseif ($gmsActive -and ($gmsSet -ne '0') -and (-not $prof.IsVivo -or $gmsWhitelisted)) {
        $gmsDesc = if ($prof.IsColorOs) { 'oplus_gms_enable=1 + Doze whitelist для GMS/Play' } else { 'GMS активен + Doze whitelist для GMS/Play' }
        $items.Add((& $makeRow 'gms_doze' 'Активировать GMS + проверка Play Маркета' 'Google' $true $true 'Applied' 'Применён' 'Постоянно' $gmsDesc))
    } else {
        $items.Add((& $makeRow 'gms_doze' 'Активировать GMS + проверка Play Маркета' 'Google' $false $true 'Pending' 'Не применён' 'Постоянно' 'Включит Google Mobile Services и белый список Doze'))
    }

    # 3. Link to Windows
    $lwInstalled = $pkgs.ContainsKey('com.microsoft.appmanager') -and (-not $disabled.ContainsKey('com.microsoft.appmanager'))
    $lwWhitelisted = ($idleList -contains 'com.microsoft.appmanager')
    if ($linkPresent.Count -eq 0 -and -not $lwInstalled) {
        $items.Add((& $makeRow 'linkwin' 'Link to Windows: снять китайский перехват (HeySynergy)' 'Google' $false $false 'NotNeeded' 'Не требуется' 'Постоянно' 'Нет китайского перехватчика HeySynergy и не установлен Link to Windows'))
    } elseif ($linkActive.Count -eq 0 -and ((-not $lwInstalled) -or $lwWhitelisted)) {
        $items.Add((& $makeRow 'linkwin' 'Link to Windows: снять китайский перехват (HeySynergy)' 'Google' $true $false 'Applied' 'Уже так' 'Постоянно' 'HeySynergy отсутствует или отключён, Link to Windows настроен'))
    } else {
        $lwDesc = if ($prof.IsColorOs) { 'Отключает HeySynergy и снимает фон с Link to Windows' } else { 'Разрешает фон, уведомления и Doze whitelist для Link to Windows' }
        $items.Add((& $makeRow 'linkwin' 'Link to Windows: снять китайский перехват (HeySynergy)' 'Google' $false $true 'Pending' 'Не применён' 'Постоянно' $lwDesc))
    }

    # 4. NFC
    $vivoPayOff = (-not $prof.IsVivo) -or ((& $isOff 'com.vivo.pay') -and (& $isOff 'com.vivo.quickpay'))
    if (-not $hasNfcHw) {
        $items.Add((& $makeRow 'nfc' 'NFC-оплата (Mir Pay / SberPay / T-Pay приоритет)' 'Платежи' $false $false 'NotSupported' 'Нет NFC' 'Постоянно' 'Устройство не сообщает о наличии NFC-чипа'))
    } elseif (($nfc -eq '1') -and (& $isOff 'com.finshell.wallet') -and (& $isOff 'com.unionpay.tsmservice') -and $vivoPayOff) {
        $nfcDesc = if ($prof.IsVivo) { 'nfc_payment_foreground=1, vivo Pay / UnionPay TSM отключены или отсутствуют' } else { 'nfc_payment_foreground=1, FinShell/UnionPay отключены или отсутствуют' }
        $items.Add((& $makeRow 'nfc' 'NFC-оплата (Mir Pay / SberPay / T-Pay приоритет)' 'Платежи' $true $false 'Applied' 'Применён' 'Постоянно' $nfcDesc))
    } else {
        $nfcPendDesc = if ($prof.IsVivo) { 'nfc_payment_foreground=1 + отключение com.vivo.pay / com.vivo.quickpay и UnionPay TSM' } else { 'nfc_payment_foreground=1 + отключение FinShell и UnionPay TSM' }
        $items.Add((& $makeRow 'nfc' 'NFC-оплата (Mir Pay / SberPay / T-Pay приоритет)' 'Платежи' $false $true 'Pending' 'Не применён' 'Постоянно' $nfcPendDesc))
    }

    # 5. Реклама и телеметрия оболочки
    if (-not ($prof.IsColorOs -or $prof.IsXiaomi -or $prof.IsVivo)) {
        $items.Add((& $makeRow 'ads' 'Отключить китайскую рекламу и телеметрию оболочки' 'Приватность' $false $false 'NotNeeded' 'Через Умную рекламорезку' 'Постоянно (после OTA проверить)' ('На ' + $prof.RomName + ' реклама ColorOS/MIUI отсутствует; используйте «Умная рекламорезка» или AdGuard DNS')))
    } elseif ($prof.IsVivo) {
        if ($adActiveVivo.Count -eq 0 -and $vivoAdFlagsOk) {
            $items.Add((& $makeRow 'ads' 'Отключить китайскую рекламу и телеметрию оболочки' 'Приватность' $true $false 'Applied' 'Применён' 'Постоянно (после OTA проверить)' 'Рекламные флаги и демоны OriginOS отключены'))
        } else {
            $items.Add((& $makeRow 'ads' 'Отключить китайскую рекламу и телеметрию оболочки' 'Приватность' $false $true 'Pending' 'Не применён' 'Постоянно (после OTA проверить)' 'Отключение рекламных флагов, рекомендаций и демонов OriginOS / FuntouchOS'))
        }
    } elseif (($prof.IsColorOs -and $adActiveColor.Count -eq 0 -and ($adSw -eq '0' -or -not $prof.IsCn)) -or ($prof.IsXiaomi -and $adActiveMi.Count -eq 0)) {
        $items.Add((& $makeRow 'ads' 'Отключить китайскую рекламу и телеметрию оболочки' 'Приватность' $true $false 'Applied' 'Применён' 'Постоянно (после OTA проверить)' 'Системные рекламные пакеты уже отключены или отсутствуют'))
    } else {
        $items.Add((& $makeRow 'ads' 'Отключить китайскую рекламу и телеметрию оболочки' 'Приватность' $false $true 'Pending' 'Не применён' 'Постоянно (после OTA проверить)' 'Отключение рекламных флагов и телеметрии ColorOS / HyperOS'))
    }

    # 6. Китайская проверка APK ColorOS
    $sdkIntCk = 0
    [void][int]::TryParse([string]$prof.Sdk, [ref]$sdkIntCk)
    if (-not $prof.IsColorOs) {
        $items.Add((& $makeRow 'apkcheck' 'Отключить китайскую проверку установки APK' 'Система' $false $false 'NotNeeded' 'Не требуется' 'Постоянно' 'Китайская проверка безопасности APK ColorOS (appdetail) на этой прошивке отсутствует'))
    } elseif (-not $prof.IsCn -and (& $isOff 'com.oplus.appdetail')) {
        $items.Add((& $makeRow 'apkcheck' 'Отключить китайскую проверку установки APK' 'Система' $true $false 'Applied' 'Не требуется (Global)' 'Постоянно' 'На Global-прошивке com.oplus.appdetail отсутствует; Play Protect управляется на экране разработчика'))
    } elseif (($apkV -eq '0') -and (($sdkIntCk -ge 37) -or (& $isOff 'com.oplus.appdetail'))) {
        $items.Add((& $makeRow 'apkcheck' 'Отключить китайскую проверку установки APK' 'Система' $true $false 'Applied' 'Применён' 'Постоянно' 'Флаги проверки APK отключены (на ColorOS 17 appdetail сохраняется для кнопки «Установить»)'))
    } else {
        $items.Add((& $makeRow 'apkcheck' 'Отключить китайскую проверку установки APK' 'Система' $false $true 'Pending' 'Не применён' 'Постоянно' 'Отключает китайский флаг проверки APK (и appdetail на ColorOS <= 16)'))
    }

    # 7. Роли Google
    if (-not $hasGoogleRoleApps) {
        $items.Add((& $makeRow 'roles' 'Назначить Google Телефон / Сообщения / Chrome по умолчанию' 'Контакты' $false $false 'NotNeeded' 'Нет приложений' 'Постоянно' 'Установите Google Телефон / Сообщения / Chrome из Play Store или Каталога'))
    } elseif ($rolesDone) {
        $items.Add((& $makeRow 'roles' 'Назначить Google Телефон / Сообщения / Chrome по умолчанию' 'Контакты' $true $false 'Applied' 'Применён' 'Постоянно' 'Google Телефон / Сообщения уже назначены по умолчанию'))
    } else {
        $items.Add((& $makeRow 'roles' 'Назначить Google Телефон / Сообщения / Chrome по умолчанию' 'Контакты' $false $true 'Pending' 'Не применён' 'Постоянно' 'cmd role DIALER / SMS / BROWSER на приложения Google'))
    }

    # 8. Поиск по точкам рабочего стола ColorOS
    if (-not $feat.SearchDots) {
        $items.Add((& $makeRow 'search' 'Вернуть поиск по точкам рабочего стола (ColorOS)' 'Экран' $false $false 'NotSupported' 'Только ColorOS' 'Постоянно' 'Работает только на лаунчере ColorOS (на этой прошивке недоступно)'))
    } elseif ($srch -eq '1') {
        $items.Add((& $makeRow 'search' 'Вернуть поиск по точкам рабочего стола (ColorOS)' 'Экран' $true $false 'Applied' 'Применён' 'Постоянно' 'supportIndicatorEntryMenu=1 уже активен'))
    } elseif ((-not $prof.IsCn) -and ($srch -notin @('0', '1'))) {
        $items.Add((& $makeRow 'search' 'Вернуть поиск по точкам рабочего стола (ColorOS)' 'Экран' $false $false 'NotNeeded' 'Не требуется (Global)' 'Постоянно' 'На этой сборке OxygenOS/Global ключ supportIndicatorEntryMenu не используется (глобальный поиск в Настройках рабочего стола)'))
    } else {
        $items.Add((& $makeRow 'search' 'Вернуть поиск по точкам рабочего стола (ColorOS)' 'Экран' $false $true 'Pending' 'Не применён' 'Постоянно' 'Включает supportIndicatorEntryMenu=1 для поиска по точкам'))
    }

    # 9. Кнопка питания Breeno
    if (-not $feat.PowerButton -or $null -eq $pwrBind) {
        $items.Add((& $makeRow 'power' 'Отключить китайский Breeno с кнопки питания' 'Кнопка' $false $false 'NotNeeded' 'Не требуется' 'Постоянно' 'На этой прошивке нет привязки китайского Breeno к кнопке питания'))
    } elseif ($pwr -eq '0') {
        $items.Add((& $makeRow 'power' 'Отключить китайский Breeno с кнопки питания' 'Кнопка' $true $false 'Applied' 'Применён' 'Постоянно' 'speech_assist_power_wakeup=0 уже отключён'))
    } else {
        $items.Add((& $makeRow 'power' 'Отключить китайский Breeno с кнопки питания' 'Кнопка' $false $true 'Pending' 'Не применён' 'Постоянно' 'speech_assist_power_wakeup=0 — убирает Breeno с удержания кнопки'))
    }

    # 10. Анимации 0.5x
    $items.Add((& $makeRow 'anim_05' 'Ускорить анимации системы до 0.5x' 'Экран' ($anim -eq '0.5') $true $(if ($anim -eq '0.5') { 'Applied' } else { 'Pending' }) $(if ($anim -eq '0.5') { 'Применён' } else { 'Не применён' }) 'Постоянно (пока не измените)' 'window / transition / animator scale = 0.5'))

    # 11. Приватный DNS AdGuard
    $isAdg = ($dns -eq 'hostname' -and $dnsHost -match 'adguard')
    $dnsSt = if ($isAdg) { 'Applied' } elseif ($dns -eq 'hostname') { 'Applied' } else { 'Pending' }
    $dnsTxt = if ($isAdg) { 'Применён' } elseif ($dns -eq 'hostname') { ('Другой DNS (' + $dnsHost + ')') } else { 'Не применён' }
    $items.Add((& $makeRow 'dns_adguard' 'Приватный DNS AdGuard (блокировка рекламы без root)' 'Сеть' ($dns -eq 'hostname') $true $dnsSt $dnsTxt 'Постоянно' 'private_dns_specifier = dns.adguard-dns.com'))

    # 12. Белый список иконок AOD (vivo OriginOS)
    if (-not $prof.IsVivo) {
        $items.Add((& $makeRow 'vivo_aod' 'OriginOS: белый список иконок уведомлений на AOD' 'Экран' $false $false 'NotNeeded' 'Только vivo OriginOS' 'Постоянно' 'Белый список allow_notification_applist_v3 нужен только на vivo / iQOO (OriginOS)'))
    } else {
        $aodSt = Get-VivoAodWhitelistState
        $aodCands = @(Get-VivoAodCandidatePackages -Mode 'important' -Installed $pkgs -Disabled $disabled)
        $aodMiss = @($aodCands | Where-Object { -not $aodSt.ExistingSet.ContainsKey($_) })
        if ($aodCands.Count -eq 0) {
            $items.Add((& $makeRow 'vivo_aod' 'OriginOS: белый список иконок уведомлений на AOD' 'Экран' $false $false 'NotNeeded' 'Нет кандидатов' 'Постоянно' 'Установите мессенджеры или банки — они будут добавлены в AOD'))
        } elseif ($aodMiss.Count -eq 0) {
            $items.Add((& $makeRow 'vivo_aod' 'OriginOS: белый список иконок уведомлений на AOD' 'Экран' $true $false 'Applied' 'Применён' 'Постоянно' ('Все важные приложения (' + $aodCands.Count + ') уже в ' + $aodSt.Key)))
        } else {
            $items.Add((& $makeRow 'vivo_aod' 'OriginOS: белый список иконок уведомлений на AOD' 'Экран' $false $true 'Pending' 'Не применён' 'Постоянно' ('Добавит ' + $aodMiss.Count + ' важных приложений в ' + $aodSt.Key)))
        }
    }

    return $items.ToArray()
}

function Invoke-DisplayTweaks {
    param(
        [ValidateSet('status', 'anim05', 'anim10', 'maxhz', 'autohz', 'feed_off', 'dev_menu', 'radio_menu', 'wifi_adb_on')][string]$Action = 'status',
        [string]$Hz = 'auto',
        [switch]$NoSnapshot
    )
    Ensure-Device
    switch ($Action) {
        'anim05' {
            $snap = $null
            try { $snap = New-RestorePoint -Reason 'display-anim05' } catch { }
            Set-SettingsSafe @(
                @{ Ns = 'global'; Key = 'window_animation_scale'; Val = '0.5' }
                @{ Ns = 'global'; Key = 'transition_animation_scale'; Val = '0.5' }
                @{ Ns = 'global'; Key = 'animator_duration_scale'; Val = '0.5' }
            )
            Ok 'Анимации ускорены до 0.5x [Постоянно, до смены или сброса].'
            if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        }
        'anim10' {
            $snap = $null
            try { $snap = New-RestorePoint -Reason 'display-anim10' } catch { }
            Set-SettingsSafe @(
                @{ Ns = 'global'; Key = 'window_animation_scale'; Val = '1.0' }
                @{ Ns = 'global'; Key = 'transition_animation_scale'; Val = '1.0' }
                @{ Ns = 'global'; Key = 'animator_duration_scale'; Val = '1.0' }
            )
            Ok 'Анимации возвращены к стандарту (1.0x) [Постоянно].'
            if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        }
        'maxhz' {
            $caps = Get-DisplayCapabilities
            $targetHz = $Hz
            if (-not $targetHz -or $targetHz -eq 'auto') {
                if ($caps.MaxHz -gt 0) { $targetHz = [string]$caps.MaxHz } else { $targetHz = '90' }
            }
            $hzInt = 0
            [void][int]::TryParse($targetHz, [ref]$hzInt)
            if ($caps.Rates.Count -le 1 -and $caps.MaxHz -eq 60) {
                Warn 'Матрица этого устройства поддерживает только 60 Гц — фиксация повышенной герцовки не требуется.'
                return
            }
            if ($caps.MaxHz -gt 0 -and $hzInt -gt $caps.MaxHz) {
                Warn ((T 'Запрошено ') + $hzInt + (T ' Гц, но системный потолок дисплея по dumpsys display равен ') + $caps.MaxHz + (T ' Гц (более высокие игровые частоты, например 185 Гц, прошивка открывает только для поддерживаемых игр). Ставлю ') + $caps.MaxHz + (T ' Гц.'))
                $targetHz = [string]$caps.MaxHz
            }
            $snap = $null
            try { $snap = New-RestorePoint -Reason 'display-maxhz' } catch { }
            $hzSettings = @(
                @{ Ns = 'system'; Key = 'peak_refresh_rate'; Val = $targetHz }
            )
            if ($caps.Profile -and $caps.Profile.IsVivo) {
                $hzSettings += @{ Ns = 'global'; Key = 'vivo_screen_refresh_rate_mode'; Val = $targetHz }
            }
            Set-SettingsSafe $hzSettings
            try {
                $minRes = Set-ToolSetting -Namespace 'system' -Key 'min_refresh_rate' -Value $targetHz
                Ok ('  system/min_refresh_rate = ' + $minRes)
            } catch {
                Say '  system/min_refresh_rate не используется на этой версии прошивки (достаточно peak_refresh_rate).'
            }
            $supTxt = if ($caps.Rates.Count -gt 0) { ' (' + (T 'матрица: ') + ($caps.Rates -join '/') + ' ' + (T 'Гц') + ')' } else { '' }
            Ok ((T 'Установлена максимальная герцовка: ') + $targetHz + ' ' + (T 'Гц') + $supTxt + (T ' [Постоянно, LTPO/режим энергосбережения может снижать в простое].'))
            if ($caps.Profile -and $caps.Profile.IsColorOs) {
                Say '  Примечание: для 165/185 Гц по конкретным приложениям (включая 185 Гц на OnePlus 16 PYB110) без root поставьте 165 Armer из Каталога приложений.'
            }
            if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        }
        'autohz' {
            $snap = $null
            try { $snap = New-RestorePoint -Reason 'display-autohz' } catch { }
            $autoSettings = @(
                @{ Ns = 'system'; Key = 'min_refresh_rate'; Val = '' }
                @{ Ns = 'system'; Key = 'peak_refresh_rate'; Val = '' }
            )
            $prof = Get-DeviceProfile
            if ($prof -and $prof.IsVivo) {
                $autoSettings += @{ Ns = 'global'; Key = 'vivo_screen_refresh_rate_mode'; Val = '1' }
            }
            Set-SettingsSafe $autoSettings
            Ok 'Возвращена адаптивная герцовка (Авто) [Постоянно].'
            if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
        }
        'feed_off' {
            $prof = Get-DeviceProfile
            if ($prof -and $prof.IsVivo) {
                $installed = Get-PackageSet
                $disabled = Get-PackageSet @('-d')
                $feedState = Get-ActiveFeedState -Profile $prof -Installed $installed -Disabled $disabled
                $hasMag = ($installed.ContainsKey('com.vivo.magazine') -and -not $disabled.ContainsKey('com.vivo.magazine'))
                if ($feedState.Active.Count -eq 0) {
                    Ok 'Левый экран OriginOS (HiBoard) уже выключен — действие не требуется.'
                    if ($hasMag) { Say '  Примечание: журнал обоев (com.vivo.magazine) на OriginOS 7 отключается только вручную: Настройки -> Экран блокировки и обои -> Плакаты экрана блокировки.' }
                    return
                }
                $snap = $null
                if (-not $NoSnapshot) {
                    try { $snap = New-RestorePoint -Reason 'feed-off' } catch { }
                }
                $flagItems = @(Get-VivoFeedFlagItems | Where-Object { $installed.ContainsKey($_.Package) })
                if ($flagItems.Count -gt 0) {
                    Set-SettingsSafe $flagItems
                }
                if ($script:LastSettingsResult -and $script:LastSettingsResult.Failed -eq 0) {
                    Ok 'Настройки левого экрана OriginOS выключены [Постоянно, проверить после OTA].'
                } elseif ($script:LastSettingsResult) {
                    Warn ('Не все настройки левого экрана применились (' + $script:LastSettingsResult.Ok + ' из ' + $script:LastSettingsResult.Total + ').')
                }
                if ($hasMag) { Say '  Примечание: журнал обоев (com.vivo.magazine) на OriginOS 7 отключается только вручную: Настройки -> Экран блокировки и обои -> Плакаты экрана блокировки.' }
                if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
                return
            }
            $targets = @('com.coloros.assistantscreen', 'com.heytap.pictorial', 'com.mi.globalminusscreen', 'com.miui.android.fashiongallery', 'com.samsung.android.app.spage')
            $installed = Get-PackageSet
            $disabled = Get-PackageSet @('-d')
            $toDisable = @($targets | Where-Object { $installed.ContainsKey($_) -and -not $disabled.ContainsKey($_) })
            if ($toDisable.Count -eq 0) {
                Ok 'Китайский / фирменный боковой экран (Breeno Feed / Minus Screen / Samsung Free) уже отключён или отсутствует — действие не требуется.'
                return
            }
            $changed = Invoke-PackageToggleBatch -Packages $toDisable -Action 'Disable' -Reason 'feed-off' -Note 'отключение китайского бокового экрана' -NoSnapshot:$NoSnapshot
            if ($changed) {
                Ok 'Боковой экран отключён [Постоянно, после крупного OTA проверить повторно].'
            } else {
                Warn 'Боковой экран не удалось отключить — см. ошибки выше.'
                $prof = Get-DeviceProfile
                if ($prof -and $prof.IsColorOs) {
                    Say 'На ColorOS 16/17 «Экран -1» (Quick Glance) отключается вручную за 5 секунд: зажмите пустое место на рабочем столе -> Ещё -> выключите «Экран -1» / Quick Glance (или используйте Shizuku + Canta).'
                }
            }
        }
        'dev_menu' {
            Invoke-Sh 'am start -a android.settings.APPLICATION_DEVELOPMENT_SETTINGS' -AllowFail | Out-Null
            Ok 'Открыты параметры разработчика на телефоне [Однократное действие].'
        }
        'radio_menu' {
            Invoke-Sh 'am start -n com.android.phone/.settings.RadioInfo' -AllowFail | Out-Null
            Invoke-Sh 'am start -n com.android.settings/.RadioInfo' -AllowFail | Out-Null
            Ok 'Отправлен запрос на открытие меню сети (*#*#4636#*#*) [Однократное действие].'
        }
        'wifi_adb_on' {
            Invoke-Adb -Arguments @('-s', $script:Serial, 'tcpip', '5555') -Timeout 15 | Out-Null
            $ipRaw = Invoke-Sh 'ip route' -AllowFail
            $ip = ''
            foreach ($rl in @($ipRaw -split "`r?`n")) {
                if ($rl -match 'src\s+(\d+\.\d+\.\d+\.\d+)') { $ip = $matches[1]; break }
            }
            if (-not $ip -and $ipRaw.Trim() -match '^\d+\.\d+\.\d+\.\d+$') { $ip = $ipRaw.Trim() }
            if ($ip -match '^\d+\.\d+\.\d+\.\d+$') {
                Invoke-Adb -Arguments @('connect', ($ip + ':5555')) -Timeout 15 -AllowFail | Out-Null
                Ok ('Wi-Fi ADB включён и подключён по ' + $ip + ':5555 [До перезагрузки телефона] — теперь кабель можно отключить!')
            } else {
                Ok 'Порт ADB TCP/5555 открыт на телефоне [До перезагрузки]. Подключитесь по IP: adb connect <IP>:5555'
            }
        }
        default {
            $caps = Get-DisplayCapabilities
            $ratesStr = if ($caps.Rates.Count -gt 0) {
                ($caps.Rates -join ' / ') + ' ' + (T 'Гц (макс. ') + $caps.MaxHz + ' ' + (T 'Гц)')
            } else { (T 'не определена') }
            Head ('Твики экрана и оболочки (' + $caps.Profile.Model + ')')
            Say ((T '  Частоты матрицы:  ') + $ratesStr)
            Say ('  Шкала анимаций:   ' + $caps.CurAnimScale)
            Say ('  Герцовка мин/пик: ' + $(if ($caps.CurMinHz) { $caps.CurMinHz } else { (T 'авто') }) + ' / ' + $(if ($caps.CurPeakHz) { $caps.CurPeakHz } else { (T 'авто') }))
            if ($caps.CurVivoHzMode) {
                Say ('  Режим vivo Hz:    ' + $(if ($caps.CurVivoHzMode -eq '1') { (T 'авто (1)') } else { $caps.CurVivoHzMode + ' ' + (T 'Гц') }))
            }
        }
    }
}

function Get-OnePlusArbStatus {
    param(
        $Profile,
        [switch]$ForceRefresh
    )
    if (-not $Profile) { $Profile = Get-DeviceProfile }
    if ($Profile.Family -ne 'OnePlus') { return $null }

    $cache = Join-Path $script:DataDir 'oneplus-arb.json'
    $rawJson = $null
    if ($env:OP16_ARB_MOCK) {
        $rawJson = $env:OP16_ARB_MOCK
    } elseif (-not $ForceRefresh -and (Test-Path -LiteralPath $cache)) {
        try {
            if (((Get-Date) - (Get-Item -LiteralPath $cache).LastWriteTime).TotalHours -lt 24) {
                $rawJson = Get-Content -LiteralPath $cache -Raw -Encoding UTF8
            }
        } catch { }
    }
    if (-not $rawJson -and -not $env:OP16_OFFLINE) {
        try {
            try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
            $url = 'https://raw.githubusercontent.com/Bartixxx32/OnePlus-antirollchecker/main/data/database.json'
            $rawJson = Invoke-RestMethod -Uri $url -TimeoutSec 6 -UseBasicParsing -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit' }
            if ($rawJson -isnot [string]) { $rawJson = ($rawJson | ConvertTo-Json -Depth 6 -Compress) }
            if ($rawJson) { [IO.File]::WriteAllText($cache, $rawJson, [Text.UTF8Encoding]::new($false)) }
        } catch {
            if (Test-Path -LiteralPath $cache) {
                try { $rawJson = Get-Content -LiteralPath $cache -Raw -Encoding UTF8 } catch { }
            }
        }
    }
    $isEn = (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) -and ((Get-Lang) -eq 'en')
    if (-not $rawJson) {
        return [pscustomobject]@{
            Found         = $false
            ModelKey      = $Profile.Model
            BuildMatched  = ''
            ArbIndex      = -1
            MaxArb        = -1
            SafeDowngrade = $null
            StatusText    = $(if ($isEn) { 'ARB database (oparb.pages.dev) unavailable offline' } else { 'База ARB (oparb.pages.dev) недоступна офлайн' })
        }
    }

    try {
        $db = $rawJson | ConvertFrom-Json
        $key = $Profile.Model
        $entry = $db.PSObject.Properties[$key]
        if (-not $entry -and $Profile.Build -match '^([A-Za-z0-9]+)_') {
            $key = $matches[1]
            $entry = $db.PSObject.Properties[$key]
        }
        if (-not $entry) {
            return [pscustomobject]@{
                Found         = $false
                ModelKey      = $Profile.Model
                BuildMatched  = ''
                ArbIndex      = -1
                MaxArb        = -1
                SafeDowngrade = $null
                StatusText    = $(if ($isEn) { "Model $($Profile.Model) is not listed in the ARB database yet" } else { "Модель $($Profile.Model) пока отсутствует в базе ARB" })
            }
        }
        $vers = $entry.Value.versions
        $curArb = -1; $maxArb = 0; $matchedVer = ''; $latestVer = ''; $latestArb = 0
        $normBuild = ([string]$Profile.Build).Trim()
        foreach ($vp in $vers.PSObject.Properties) {
            $vName = [string]$vp.Name
            $vObj = $vp.Value
            $vArb = if ($null -ne $vObj.arb -and $vObj.arb_detected -ne $false) { [int]$vObj.arb } else { -1 }
            if ($vArb -gt $maxArb) { $maxArb = $vArb }
            if ($vObj.status -eq 'current') { $latestVer = $vName; if ($vArb -ge 0) { $latestArb = $vArb } }
            if ($normBuild -and ($vName -eq $normBuild -or $normBuild -like ($vName + '*') -or $vName -like ($normBuild + '*'))) {
                $matchedVer = $vName
                $curArb = $vArb
            }
        }
        $isRisk = ($curArb -gt 0) -or ($maxArb -gt 0 -and ($curArb -lt $maxArb))
        $txt = if ($curArb -ge 0) {
            if ($isEn) {
                'ARB = ' + $curArb + ' (max in DB = ' + $maxArb + $(if ($latestVer) { ', latest: ' + $latestVer } else { '' }) + $(if ($curArb -gt 0) { ' — rolling back to lower ARB will hard-brick!' } else { ' — downgrade across ARB 0 builds is safe' }) + ')'
            } else {
                'ARB = ' + $curArb + ' (макс. в базе = ' + $maxArb + $(if ($latestVer) { ', актуальная: ' + $latestVer } else { '' }) + $(if ($curArb -gt 0) { ' — откат на более ранний ARB вызовет кирпич!' } else { ' — откат между версиями ARB 0 безопасен' }) + ')'
            }
        } else {
            if ($isEn) {
                'Build not matched in DB (max ARB for ' + $key + ' = ' + $maxArb + '; do not downgrade blindly!)'
            } else {
                'Сборка в базе не сопоставлена (макс. ARB для ' + $key + ' = ' + $maxArb + '; не откатывайтесь не глядя!)'
            }
        }
        return [pscustomobject]@{
            Found         = $true
            ModelKey      = $key
            BuildMatched  = $matchedVer
            ArbIndex      = $curArb
            MaxArb        = $maxArb
            LatestBuild   = $latestVer
            LatestArb     = $latestArb
            SafeDowngrade = (-not $isRisk -and $curArb -ge 0)
            StatusText    = $txt
        }
    } catch {
        return [pscustomobject]@{ Found = $false; ModelKey = $Profile.Model; ArbIndex = -1; MaxArb = -1; SafeDowngrade = $null; StatusText = $(if ($isEn) { 'Error parsing ARB database' } else { 'Ошибка разбора базы ARB' }) }
    }
}

function Get-MultiVendorUnlockStatus {
    param(
        [hashtable]$Props = $null,
        [switch]$FastPrompt
    )
    Ensure-Device
    $isEn = (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) -and ((Get-Lang) -eq 'en')
    if (-not $Props) { $Props = Get-PropMap }
    $prof = Get-DeviceProfile -Props $Props
    $pkgs = if ($FastPrompt) { @{} } else { Get-PackageSet }
    $disabled = if ($FastPrompt) { @{} } else { Get-PackageSet @('-d') }

    $oemSup = ([string]$Props['ro.oem_unlock_supported']).Trim()
    $oemAlw = ([string]$Props['sys.oem_unlock_allowed']).Trim()
    $vbState = ([string]$Props['ro.boot.verifiedbootstate']).Trim()
    $locked = ([string]$Props['ro.boot.flash.locked']).Trim()
    $knoxBit = ([string]$Props['ro.boot.warranty_bit']).Trim()
    $cscCode = ([string]$prof.Region).ToUpperInvariant()
    $arbInfo = if ($prof.Family -eq 'OnePlus') { Get-OnePlusArbStatus -Profile $prof } else { $null }

    $svcs = @()
    $guideUrl = 'https://www.xdaforums.com/'
    $brandRule = ''
    $verdict = ''
    $verdictLevel = 'Warn'
    $isUnlockedNow = ($locked -eq '0' -or $vbState -eq 'orange')

    if ($prof.Family -eq 'OnePlus' -or $prof.IsColorOs -or $prof.Family -in @('OPPO', 'realme')) {
        if ($prof.Family -eq 'OnePlus' -and -not $prof.IsCn) {
            $brandRule = if ($isEn) { 'OnePlus (Global/IN/EU): Deep Testing is not required — enable OEM Unlock and run fastboot flashing unlock. Always verify ARB before downgrading!' } else { 'OnePlus (Global/IN/EU): Deep Testing не нужен — включите OEM Unlock и используйте fastboot flashing unlock. Перед откатом проверяйте индекс ARB!' }
            $guideUrl = 'https://oparb.pages.dev/'
            $verdict = if ($oemAlw -eq '1') {
                if ($isEn) { 'Ready to unlock: OEM Unlock already allowed -> fastboot flashing unlock' } else { 'Готов к разблокировке: OEM Unlock уже разрешён -> fastboot flashing unlock' }
            } else {
                if ($isEn) { 'Officially unlockable via fastboot (enable OEM Unlocking in Developer Options)' } else { 'Официально разблокируем через fastboot (включите «Заводская разблокировка» в настройках разработчика)' }
            }
            $verdictLevel = 'Ok'
        } elseif ($prof.Family -eq 'realme') {
            $brandRule = if ($isEn) { 'realme (CN/Global): requires Deep Testing application (check quota availability for your exact model) + 12 account/OTA services.' } else { 'realme (CN/Global): заявка подаётся через Deep Testing (проверьте наличие квот для вашей модели), + 12 служб аккаунта/OTA.' }
            $guideUrl = 'https://github.com/AdaUnlocked/2026-All-Brands-Bootloader-Unlock-Status'
            $svcs = $script:DeepTestingServices
            $verdict = if ($isEn) { 'Depends on realme Deep Testing server quotas (server approval cannot be queried via ADB)' } else { 'Зависит от серверных квот Deep Testing realme (по ADB одобрение сервера проверить нельзя)' }
        } else {
            $brandRule = if ($isEn) { 'OnePlus / OPPO (CN): unlocking requires a CN HeyTap/OPPO account and Deep Testing app (+ 12 system services). Avoid OTA updates while checking ARB or Temp-Root.' } else { 'OnePlus / OPPO (CN): для разблокировки нужны китайский HeyTap/OPPO аккаунт и приложение Deep Testing (+ 12 системных служб). НЕ обновляйте OTA перед проверкой ARB!' }
            $guideUrl = 'https://github.com/AdaUnlocked/2026-All-Brands-Bootloader-Unlock-Status'
            $svcs = $script:DeepTestingServices
            $verdict = if ($isEn) { 'Depends on CN Deep Testing approval / HeyTap account status (server status not visible over ADB)' } else { 'Зависит от одобрения CN Deep Testing / аккаунта HeyTap (серверный статус по ADB не виден)' }
        }
        if ($arbInfo) { $brandRule += "`r`nARB (" + $arbInfo.ModelKey + '): ' + $arbInfo.StatusText }
    } elseif ($prof.IsXiaomi -or $prof.Family -eq 'Xiaomi') {
        $regTag = if ($prof.IsCn) { if ($isEn) { 'CN (requires Mi Community level / quota)' } else { 'CN (требует уровень Mi Community / квоты)' } } else { if ($isEn) { 'Global (Mi Community / 72h-168h)' } else { 'Global (Mi Community / 72ч–168ч)' } }
        $brandRule = if ($isEn) { "Xiaomi / Redmi / POCO ($regTag): bind Mi Account in Mi Unlock Status (via mobile data) + use MiUnlockTool or HyperOS Bypass." } else { "Xiaomi / Redmi / POCO ($regTag): привяжите Mi-аккаунт в «Статус Mi Unlock» (через мобильный интернет!) + используйте MiUnlockTool или HyperOS Bypass." }
        $guideUrl = 'https://github.com/MlgmXyysd/Xiaomi-HyperOS-BootLoader-Bypass'
        $svcs = @(
            @{ Package = 'com.xiaomi.account';       Note = 'Mi Account' }
            @{ Package = 'com.miui.cloudservice';    Note = $(if ($isEn) { 'Xiaomi Cloud (device binding)' } else { 'Xiaomi Cloud (привязка устройства)' }) }
            @{ Package = 'com.xiaomi.finddevice';    Note = $(if ($isEn) { 'Find Device (required for Mi Unlock)' } else { 'Поиск устройства (обязателен для Mi Unlock)' }) }
            @{ Package = 'com.android.updater';      Note = $(if ($isEn) { 'System Updater' } else { 'Системные обновления' }) }
        )
        $verdict = if ($isEn) { 'Depends on Xiaomi server / Mi Community quota and wait timer (72-168h; cannot be checked via ADB)' } else { 'Зависит от сервера Xiaomi / квот Mi Community и таймера ожидания (72–168 ч; по ADB не определить)' }
    } elseif ($prof.Family -eq 'vivo / iQOO') {
        $brandRule = if ($isEn) { 'vivo / iQOO (OriginOS / FuntouchOS): official bootloader unlock is CLOSED by OEM. Use rootless setup (Shizuku + this toolkit) instead.' } else { 'vivo / iQOO (OriginOS / FuntouchOS): официальная разблокировка загрузчика ЗАКРЫТА производителем. Используйте настройку без root (Shizuku + наш тулкит).' }
        $guideUrl = 'https://github.com/AdaUnlocked/2026-All-Brands-Bootloader-Unlock-Status'
        $verdict = if ($isEn) { 'CLOSED by OEM: no official bootloader unlock available' } else { 'ЗАКРЫТО производителем: официальная разблокировка bootloader отсутствует' }
        $verdictLevel = 'Bad'
    } elseif ($prof.Family -eq 'Honor') {
        $brandRule = if ($isEn) { 'Honor (MagicOS): official bootloader unlock is CLOSED by OEM. Rely on ADB / Shizuku + selective ad cleanup without root.' } else { 'Honor (MagicOS): официальная разблокировка загрузчика ЗАКРЫТА производителем. Ориентируйтесь на ADB / Shizuku + точечную очистку рекламы без root.' }
        $guideUrl = 'https://github.com/AdaUnlocked/2026-All-Brands-Bootloader-Unlock-Status'
        $verdict = if ($isEn) { 'CLOSED by OEM: Honor does not provide unlock codes' } else { 'ЗАКРЫТО производителем: Honor не выдаёт коды разблокировки' }
        $verdictLevel = 'Bad'
    } elseif ($prof.Family -eq 'Samsung') {
        $knoxNote = if ($knoxBit -eq '1') { if ($isEn) { ' | Knox e-fuse ALREADY 0x1!' } else { ' | Knox e-fuse УЖЕ 0x1!' } } elseif ($knoxBit -eq '0') { if ($isEn) { ' | Knox currently 0x0 (intact)' } else { ' | Knox сейчас 0x0 (чистый)' } } else { '' }
        $samText = if ($isEn) { 'Samsung Galaxy: unlocking permanently trips Knox e-fuse (0x1 — Samsung Pass/Secure Folder stop forever), and CN/HK/US models block OEM Unlock.' } else { 'Samsung Galaxy: разблокировка необратимо прожигает Knox e-fuse (0x1 — Samsung Pass/Защищённая папка отключатся навсегда), а на CN/HK/US моделях OEM Unlock часто заблокирован.' }
        $brandRule = $samText + $knoxNote
        $guideUrl = 'https://www.xdaforums.com/'
        if ($oemSup -eq '0' -or $cscCode -in @('CHC', 'CHN', 'TGY', 'ATT', 'VZW', 'TMO', 'SPR', 'XAA', 'U1')) {
            $verdict = if ($isEn) { "Blocked on region ($cscCode) or ro.oem_unlock_supported=0 — OEM Unlock toggle unavailable" } else { "Заблокировано на регионе ($cscCode) или ro.oem_unlock_supported=0 — тумблер OEM Unlock недоступен" }
            $verdictLevel = 'Bad'
        } else {
            $verdict = if ($isEn) { "Unlockable via Download Mode (CSC: $cscCode$knoxNote), BUT permanently blows Knox 0x1!" } else { "Возможен unlock через Download Mode (CSC: $cscCode$knoxNote), НО необратимо сожжёт Knox 0x1!" }
        }
    } elseif ($prof.Family -eq 'Nothing' -or $prof.Family -eq 'Google Pixel' -or $prof.Family -eq 'Motorola') {
        $hint = if ($prof.Family -eq 'Motorola') { if ($isEn) { ' + unlock code from Motorola portal (fastboot oem unlock CODE)' } else { ' + код разблокировки на портале Motorola (fastboot oem unlock CODE)' } } else { '' }
        $brandRule = ($prof.Family + $(if ($isEn) { ': official OEM Unlock in Developer Options -> fastboot flashing unlock' } else { ': официальная поддержка OEM Unlock в настройках разработчика -> fastboot flashing unlock' }) + $hint + '.')
        $guideUrl = 'https://developer.android.com/tools/releases/platform-tools'
        $verdict = if ($oemSup -eq '0') { if ($isEn) { 'Carrier-locked bootloader (ro.oem_unlock_supported=0)' } else { 'Заблокировано операторским загрузчиком (ro.oem_unlock_supported=0)' } } else { if ($isEn) { 'Officially supported (OEM Unlock -> fastboot)' } else { 'Официально поддерживается (OEM Unlock -> fastboot)' } }
        $verdictLevel = if ($oemSup -eq '0') { 'Bad' } else { 'Ok' }
    } elseif ($prof.Model -match '^(NX\d+|M\d+|TB|ZUI)' -or $prof.Fingerprint -match '(?i)nubia|redmagic|meizu|lenovo') {
        $brandRule = if ($isEn) { 'RedMagic / Nubia / Meizu / Lenovo: most recent CN builds restrict bootloader unlocking — verify your exact variant before updating.' } else { 'RedMagic / Nubia / Meizu / Lenovo: большинство современных CN-версий ограничено по BL Unlock — проверяйте актуальный статус перед обновлением системы.' }
        $guideUrl = 'https://github.com/AdaUnlocked/2026-All-Brands-Bootloader-Unlock-Status'
        $verdict = if ($isEn) { 'Restricted on most CN variants — verify exact model on XDA/4PDA' } else { 'Ограничено для большинства CN-версий — требуется проверка конкретной модели на XDA/4PDA' }
    } else {
        $brandRule = ($prof.Family + ': ' + $(if ($isEn) { 'check the OEM Unlocking toggle in Developer Options and verify your exact model in the 2026 matrix.' } else { 'проверьте переключатель «Заводская разблокировка (OEM Unlock)» в параметрах разработчика и статус вашей модели в матрице 2026.' }))
        $guideUrl = 'https://github.com/AdaUnlocked/2026-All-Brands-Bootloader-Unlock-Status'
        $verdict = if ($oemSup -eq '0') { if ($isEn) { 'Likely locked (ro.oem_unlock_supported=0)' } else { 'Вероятно заблокировано (ro.oem_unlock_supported=0)' } } else { if ($isEn) { 'Check OEM Unlocking toggle manually (OEM quotas/policy cannot be read over ADB)' } else { 'Проверьте наличие тумблера OEM Unlock вручную (точные квоты/политика OEM по ADB недоступны)' } }
    }

    if ($isUnlockedNow) {
        $verdict = if ($isEn) { 'BOOTLOADER ALREADY UNLOCKED (flash.locked=0 / verifiedbootstate=orange)' } else { 'ЗАГРУЗЧИК УЖЕ РАЗБЛОКИРОВАН (flash.locked=0 / verifiedbootstate=orange)' }
        $verdictLevel = 'Ok'
    } elseif ($oemSup -eq '0' -and $verdictLevel -ne 'Bad') {
        $verdict = if ($isEn) { 'Hardware/carrier locked (ro.oem_unlock_supported=0)' } else { 'Аппаратно/операторски заблокирован (ro.oem_unlock_supported=0)' }
        $verdictLevel = 'Bad'
    }

    $svcRows = foreach ($s in $svcs) {
        $p = [string]$s.Package
        $st = if ($disabled.ContainsKey($p)) { if ($isEn) { 'Disabled (needs restore)' } else { 'Отключена (нужно вернуть)' } } elseif ($pkgs.ContainsKey($p)) { if ($isEn) { 'Active' } else { 'Активна' } } else { if ($isEn) { 'Not found' } else { 'Не найдена' } }
        [pscustomobject]@{ Package = $p; Note = $s.Note; Status = $st; NeedsRestore = ($disabled.ContainsKey($p)) }
    }

    return [pscustomobject]@{
        Profile          = $prof
        OemSupported     = $oemSup
        OemAllowed       = $oemAlw
        BootState        = $(if ($isUnlockedNow) { if ($isEn) { 'Unlocked' } else { 'Разблокирован' } } else { if ($isEn) { 'Locked' } else { 'Заблокирован' } })
        IsUnlocked       = $isUnlockedNow
        Verdict          = $verdict
        VerdictLevel     = $verdictLevel
        BrandRule        = $brandRule
        GuideUrl         = $guideUrl
        Arb              = $arbInfo
        Services         = @($svcRows)
        NeedsRestoreList = @($svcRows | Where-Object { $_.NeedsRestore } | ForEach-Object { $_.Package })
    }
}

function Find-CustomRomCandidates {
    param(
        $Profile = $null,
        [switch]$SkipNetwork
    )
    if (-not $Profile) { $Profile = Get-DeviceProfile }
    $codename = ([string]$Profile.Device).Trim()
    $model = ([string]$Profile.Model).Trim()
    $family = ([string]$Profile.Family).Trim()
    $items = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    $sourcesOk = 0
    $isEn = (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) -and ((Get-Lang) -eq 'en')

    function Add-RomCandidate {
        param([string]$Source, [string]$Title, [string]$Note, [string]$Url)
        if (-not $Url -or $seen.ContainsKey($Url)) { return }
        $seen[$Url] = $true
        $items.Add([pscustomobject]@{ Source = $Source; Title = $Title; Note = $Note; Url = $Url })
    }

    if (-not $SkipNetwork -and -not $env:OP16_OFFLINE -and ($codename -or $model)) {
        try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
        # 1. Official LineageOS build targets list (fast single text file)
        if ($codename) {
            try {
                $lin = Invoke-RestMethod -Uri 'https://raw.githubusercontent.com/LineageOS/hudson/main/lineage-build-targets' -TimeoutSec 5 -UseBasicParsing -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit' }
                $sourcesOk++
                $rxLin = '(?im)^' + [regex]::Escape($codename) + '\s+\S+\s+(\S+)\s+(\S+)'
                $mLin = [regex]::Match([string]$lin, $rxLin)
                if ($mLin.Success) {
                    $branch = $mLin.Groups[1].Value
                    $nLin = if ($isEn) { 'Official LineageOS builds & install guide' } else { 'Официальные сборки LineageOS и инструкция' }
                    Add-RomCandidate -Source 'LineageOS (Official)' -Title "LineageOS ($branch) — $codename" -Note $nLin -Url "https://wiki.lineageos.org/devices/$codename/"
                }
            } catch { }

            # 2. Official crDroid OTA JSON (Android 16 / 15)
            foreach ($crBr in @('16.0', '15.0')) {
                try {
                    $crUrl = "https://raw.githubusercontent.com/crdroidandroid/android_vendor_crDroidOTA/$crBr/$codename.json"
                    $crObj = Invoke-RestMethod -Uri $crUrl -TimeoutSec 4 -UseBasicParsing -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit' }
                    $sourcesOk++
                    $crRes = if ($crObj -and $crObj.response) { @($crObj.response)[0] } else { $null }
                    $ver = if ($crRes -and $crRes.version) { [string]$crRes.version } else { $crBr }
                    $mnt = if ($crRes -and $crRes.maintainer) { [string]$crRes.maintainer } else { '' }
                    $nCr = if ($mnt) { "Maintainer: $mnt" } else { 'Official crDroid OTA' }
                    Add-RomCandidate -Source 'crDroid (Official)' -Title "crDroid $ver ($codename)" -Note $nCr -Url "https://crdroid.net/downloads#$codename"
                    break
                } catch { }
            }
        }

        # 3. GitHub search (custom ROMs, PixelOS, Evolution X, TWRP, device trees)
        $term = if ($codename -and $codename.Length -ge 3) { $codename } else { $model }
        if ($term) {
            try {
                $q = [uri]::EscapeDataString($term) + '+lineage+OR+crdroid+OR+pixelos+OR+twrp+OR+rom'
                $gh = Invoke-RestMethod -Uri ("https://api.github.com/search/repositories?q=$q&sort=stars&order=desc&per_page=8") -TimeoutSec 5 -UseBasicParsing -Headers @{ 'User-Agent' = 'Android-CN-To-Global-Toolkit'; 'Accept' = 'application/vnd.github+json' }
                $sourcesOk++
                $noise = '(?i)jailbreak|exploit|cve-|case|wallpaper|charger|kernelsu|magisk'
                $romRx = '(?i)\brom\b|lineage|crdroid|evolution|pixelos|rising|derp|nameless|aosp|gsi|twrp|orangefox|recovery|device.?tree|xiaomi\.eu'
                $termRx = '(?i)' + ((@($codename, $model) | Where-Object { $_ -and $_.Length -ge 3 } | ForEach-Object { [regex]::Escape($_) }) -join '|')
                foreach ($it in @($gh.items)) {
                    $txt = "$($it.full_name) $($it.description)"
                    if ($termRx -and $txt -notmatch $termRx) { continue }
                    if ($txt -match $noise) { continue }
                    if ($txt -notmatch $romRx) { continue }
                    Add-RomCandidate -Source "GitHub ($($it.stargazers_count)★)" -Title ([string]$it.full_name) -Note ([string]$it.description) -Url ([string]$it.html_url)
                    if ($items.Count -ge 10) { break }
                }
            } catch { }
        }
    }

    # Always include curated direct lookup portals for this exact phone
    $qSearch = (@($family, $model, $codename, 'custom rom') | Where-Object { $_ -and $_ -ne 'Другое' }) -join ' '
    if ($codename) {
        $nWiki = if ($isEn) { 'Official wiki & install page (if supported)' } else { 'Официальная вики и инструкция (если поддерживается)' }
        Add-RomCandidate -Source 'LineageOS Wiki' -Title "LineageOS Devices — $codename" -Note $nWiki -Url "https://wiki.lineageos.org/devices/$codename/"
    }
    if ($qSearch) {
        $nXda = if ($isEn) { 'Threads, Global ROMs, Recovery & custom builds' } else { 'Темы XDA: Global ROM, Recovery и кастомные сборки' }
        Add-RomCandidate -Source 'XDA Forums' -Title "XDA: $qSearch" -Note $nXda -Url ('https://xdaforums.com/search/?q=' + [uri]::EscapeDataString($qSearch))
        $n4pda = if ($isEn) { 'Discussions, Global cross-flash guides & firmwares' } else { 'Обсуждения 4PDA, переход на Global и прошивки' }
        Add-RomCandidate -Source '4PDA / Search' -Title "4PDA: $model ($codename)" -Note $n4pda -Url ('https://www.google.com/search?q=' + [uri]::EscapeDataString((@($family, $model, $codename, '4pda', 'прошивка') | Where-Object { $_ }) -join ' '))
    }

    return [pscustomobject]@{
        Items     = $items.ToArray()
        SourcesOk = $sourcesOk
        Codename  = $codename
        Model     = $model
    }
}

function Get-AiUnlockPrompt {
    param(
        [hashtable]$Props = $null,
        $CustomRoms = $null
    )
    Ensure-Device
    $isEn = (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) -and ((Get-Lang) -eq 'en')
    if (-not $Props) { $Props = Get-PropMap }
    $u = Get-MultiVendorUnlockStatus -Props $Props -FastPrompt
    $p = $u.Profile
    $kern = (Invoke-Sh 'uname -r' -AllowFail).Trim()
    $su = (Invoke-Sh 'command -v su || echo none' -AllowFail).Trim()
    if (-not $su) { $su = 'none' }
    $abi = [string]$Props['ro.product.cpu.abi']
    $vb = [string]$Props['ro.boot.verifiedbootstate']
    $fl = [string]$Props['ro.boot.flash.locked']
    $knox = [string]$Props['ro.boot.warranty_bit']
    $gkiInfo = if (Get-Command -Name 'Get-GkiKernelInfo' -ErrorAction SilentlyContinue) {
        Get-GkiKernelInfo -Kernel $kern
    } else {
        [pscustomobject]@{ IsGki = $false; ShortLabel = '' }
    }
    $gki = if ($gkiInfo.IsGki) { $gkiInfo.ShortLabel } else { if ($isEn) { 'non-GKI / unknown' } else { 'не GKI / неизвестно' } }
    $arbTxt = if ($u.Arb) { $u.Arb.StatusText } else { 'N/A' }
    $famTxt = if ($isEn -and $p.Family -eq 'Другое') { 'Generic' } else { $p.Family }
    $romFoundTxt = if ($CustomRoms -and @($CustomRoms.Items).Count -gt 0) {
        ((@($CustomRoms.Items | Select-Object -First 6 | ForEach-Object { "$($_.Source): $($_.Title)" })) -join '; ')
    } else {
        if ($isEn) { 'not scanned yet (check LineageOS / crDroid / XDA)' } else { 'ещё не проверялись (проверь LineageOS / crDroid / XDA / 4PDA)' }
    }

    if ($isEn) {
        return @"
Analyze Bootloader Unlock AND switching to a Global or Custom ROM specifically for my Android device. (For Kernel/Temp-Root/Root questions I use a separate prompt — focus here on bootloader unlock, ARB, EDL/Deep Testing and ROM flashing.) Do NOT guess blindly — rely strictly on the telemetry below.

=== DEVICE TELEMETRY (from Android CN-to-Global Toolkit) ===
- Brand / Family: $famTxt
- Model / Codename: $($p.Model) ($($p.Device))
- Firmware / Build: $($p.RomName) $($p.RomVersion) | $($p.Build)
- Region / CSC: $(if ($p.Region) { $p.Region.ToUpperInvariant() } else { 'unknown' }) (CN=$($p.IsCn))
- Android / SDK / ABI: Android $($p.Android) (SDK $($p.Sdk)) | $abi
- Kernel / GKI: $kern [$gki]
- Bootloader props: State=$($u.BootState) | verifiedbootstate=$vb | flash.locked=$fl | ro.oem_unlock_supported=$($u.OemSupported) | sys.oem_unlock_allowed=$($u.OemAllowed)
- Knox warranty_bit: $(if ($knox) { $knox } else { 'n/a' })
- OnePlus ARB index: $arbTxt
- ROM candidates detected: $romFoundTxt
- Local verdict: $($u.Verdict)

=== WHAT I NEED FROM YOU ===
1. Bootloader unlock feasibility: Can this exact model + region actually be unlocked right now, or does it require OEM server queues (Deep Testing / Mi Community) or is it permanently locked?
2. Exact Bootloader Unlock steps (OEM-specific steps, wait times, data wipe warnings, Knox e-fuse, fastboot vs fastbootD, or OnePlus ARB anti-rollback checks).
3. Custom ROMs & Global cross-flash guide: Which verified Custom ROMs (LineageOS, crDroid, PixelOS, Evolution X, xiaomi.eu) or official Global/EU/IN stock ROM cross-flash exist for $($p.Model) ($($p.Device)), can the bootloader be relocked safely without bricking/ARB, and what is the exact flash order (Recovery -> Format Data -> 'adb sideload' / Fastboot / local OTA)?
4. Integrity & Banking trade-offs: What breaks after bootloader unlock (Play Integrity Strong, Widevine L1, banking apps) and safe recovery/unbrick notes.
"@
    }

    return @"
Проанализируй возможность разблокировки загрузчика (Bootloader Unlock) И перехода на Global или кастомную прошивку (Custom ROM) именно для моего телефона. (Поиск Root / Temp-Root под ядро вынесен в отдельный промпт — здесь сфокусируйся именно на разблокировке загрузчика, ARB, EDL/Deep Testing и прошивках ROM.) Не выдумывай наугад — опирайся строго на данные ниже и честно предупреди о рисках.

=== ДАННЫЕ УСТРОЙСТВА (из Android CN-to-Global Toolkit) ===
- Бренд / семейство: $famTxt
- Модель / кодовое имя: $($p.Model) ($($p.Device))
- Прошивка / сборка: $($p.RomName) $($p.RomVersion) | $($p.Build)
- Регион / CSC: $(if ($p.Region) { $p.Region.ToUpperInvariant() } else { 'не определён' }) (CN=$($p.IsCn))
- Android / SDK / ABI: Android $($p.Android) (SDK $($p.Sdk)) | $abi
- Ядро / GKI: $kern [$gki]
- Флаги загрузчика: Статус=$($u.BootState) | verifiedbootstate=$vb | flash.locked=$fl | ro.oem_unlock_supported=$($u.OemSupported) | sys.oem_unlock_allowed=$($u.OemAllowed)
- Knox warranty_bit: $(if ($knox) { $knox } else { 'нет' })
- Индекс ARB (OnePlus): $arbTxt
- Найденные ROM-кандидаты: $romFoundTxt
- Предварительный вердикт тулкита: $($u.Verdict)

=== ЧТО МНЕ НУЖНО ОБЪЯСНИТЬ ПОДРОБНО ===
1. Реалистичность разблокировки: реально ли разблокировать загрузчик именно на этой модели и регионе сейчас, или требуются серверные квоты/заявки (Deep Testing / Mi Community / EDL) либо всё жёстко закрыто производителем?
2. Пошаговая инструкция разблокировки Bootloader (точные действия на телефоне и ПК, предупреждения про полное стирание данных, Knox 0x1, проверку ARB перед откатом/OTA, fastboot vs fastbootD).
3. Кастомные прошивки и переход на Global ROM: какие живые кастомные прошивки (LineageOS, crDroid, PixelOS, Evolution X, xiaomi.eu) или официальный переход CN -> Global/EU/IN существуют для $($p.Model) ($($p.Device)), можно ли безопасно закрывать загрузчик после прошивки (и не поймать кирпич / ARB), и каков точный порядок установки?
4. Последствия анлока (Play Integrity Strong, Widevine L1, банки) и восстановление на сток.
"@
}

function Get-AiRootPrompt {
    <#
    .SYNOPSIS
      Формирует отдельный ИИ-промпт строго под поиск актуального Root и Temp-Root (эксплойты без анлока, KernelSU/APatch/Magisk) под конкретную модель, сборку и ядро.
    #>
    Ensure-Device
    $u = Get-MultiVendorUnlockStatus
    $p = $u.Profile
    $kern = (Invoke-Sh 'uname -r' -AllowFail).Trim()
    $kernVer = (Invoke-Sh 'cat /proc/version' -AllowFail).Trim()
    $secPatch = (Invoke-Sh 'getprop ro.build.version.security_patch' -AllowFail).Trim()
    $abi = (Invoke-Sh 'getprop ro.product.cpu.abi' -AllowFail).Trim()
    $su = (Invoke-Sh 'command -v su || echo none' -AllowFail).Trim()
    $gkiInfo = Get-GkiKernelInfo -Kernel $kern
    $gki = if ($gkiInfo.IsGki) { $gkiInfo.ShortLabel } else { 'non-GKI / legacy' }
    $famTxt = if ($p.Family) { $p.Family } else { $p.Brand }
    $stellarRunning = $false
    try { $stellarRunning = [bool](Get-ShizukuStatus -Stellar).Running } catch { }
    $isEn = (Get-Command -Name 'Get-Lang' -ErrorAction SilentlyContinue) -and ((Get-Lang) -eq 'en')

    if ($isEn) {
        return @"
Find all currently working methods to obtain Root or Temporary Root (Temp-Root WITHOUT unlocking the bootloader) specifically for my Android device, exact firmware build, security patch and kernel version below. Do NOT mix in Custom ROM flashing instructions unless root requires unlocked bootloader — explain clearly what Temp-Root vs Permanent Root can achieve here.

=== EXACT KERNEL & BUILD TELEMETRY (from Android CN-to-Global Toolkit) ===
- Brand / Family: $famTxt
- Model / Codename: $($p.Model) ($($p.Device))
- ROM / Build: $($p.RomName) $($p.RomVersion) | $($p.Build)
- Security Patch Level: $(if ($secPatch) { $secPatch } else { 'unknown' })
- Android / SDK / ABI: Android $($p.Android) (SDK $($p.Sdk)) | $abi
- Kernel (uname -r): $kern [$gki]
- Kernel full (/proc/version): $kernVer
- Bootloader Status: $($u.BootState) (verifiedbootstate=$($u.VerifiedBoot), flash.locked=$($u.FlashLocked))
- Current su root: $su | Stellar ADB running: $stellarRunning

=== WHAT TO RESEARCH & EXPLAIN IN DETAIL ===
1. Temporary Root (Temp-Root without Bootloader Unlock!):
   - Are there working kernel/CVE Temp-Root tools for this exact kernel ($kern) and security patch ($secPatch) — e.g., Shark-en + SukiSU Nova + Stellar, CVE-2026-98260, Magisk/KSU LKM injection, etc.?
   - Which EXACT firmware/kernel/security-patch versions support it, and does installing an OTA update close the exploit?
   - Explain clearly what Temp-Root is enough for: permanent 'pm disable/uninstall' of Android 17 protected bloat/ads/telemetry/Quick Glance (persists across reboots!), plus session-only bind-mount patches until reboot vs what strictly needs Permanent Root.
2. Permanent Root (if bootloader is/can be unlocked):
   - Best root manager for $gki ($kern): KernelSU / KernelSU Next / SukiSU / APatch / Magisk.
   - Exact partition to patch ('init_boot.img' vs 'boot.img' vs 'vendor_boot.img') and how to extract it safely from official OTA/payload (e.g. OTA Pulse / payload-dumper-go).
3. Step-by-step instructions with exact app order, verification (SHA-256 / GitHub official links), Zygisk choice (ReZygisk vs KriZygisk, only ONE!), and warnings (bootloop prevention, Play Integrity, anti-rollback).
"@
    }

    return @"
Найди и подробно объясни все актуальные способы получить Root или Временный Root (Temp-Root БЕЗ разблокировки загрузчика!) конкретно под мою модель, версию прошивки, уровень патча безопасности и точную версию ядра ниже. Сфокусируйся именно на получении Root / Temp-Root (не смешивай сюда перепрошивку Custom ROM, для неё есть отдельный промпт).

=== ТОЧНЫЕ ДАННЫЕ ЯДРА И ПРОШИВКИ (из Android CN-to-Global Toolkit) ===
- Бренд / семейство: $famTxt
- Модель / кодовое имя: $($p.Model) ($($p.Device))
- Прошивка / сборка: $($p.RomName) $($p.RomVersion) | $($p.Build)
- Патч безопасности (Security Patch): $(if ($secPatch) { $secPatch } else { 'не определён' })
- Android / SDK / ABI: Android $($p.Android) (SDK $($p.Sdk)) | $abi
- Ядро (uname -r): $kern [$gki]
- Полная строка ядра (/proc/version): $kernVer
- Загрузчик: $($u.BootState) (verifiedbootstate=$($u.VerifiedBoot), flash.locked=$($u.FlashLocked))
- Текущий su root: $su | Сервер Stellar по ADB: $stellarRunning

=== ЧТО МНЕ НУЖНО НАЙТИ И РАЗЖЕВАТЬ ПОШАГОВО ===
1. Временный Root (Temp-Root БЕЗ разблокировки загрузчика и БЕЗ стирания данных!):
   - Есть ли рабочие эксплойты/инструменты под моё ядро ($kern) и патч безопасности ($secPatch) — например, связка Stellar + SukiSU Nova + Shark-en (One-click root), CVE-эксплойты или LKM-инжекторы?
   - На каких ТОЧНО версиях прошивки / датах ядра способ работает, и закроет ли уязвимость очередное OTA-обновление (почему нельзя обновляться по OTA, если нужен Temp-Root)?
   - Чётко объясни, на что хватит Temp-Root: 100% отключение защищённой рекламы/телеметрии/Quick Glance/Breeno на Android 17 (`pm disable/uninstall` с `su` сохраняется и ПОСЛЕ перезагрузки!), а что работает только до ребута (bind-mount модули Android Auto / Wear OS / замена системных APK).
2. Постоянный Root (если загрузчик разблокирован или планируется анлок):
   - Какой root-менеджер лучше под моё ядро ($gki): SukiSU Nova / KernelSU Next / KernelSU / APatch / Magisk?
   - Какой именно образ доставать и патчить (`init_boot.img` или `boot.img`) и откуда его безопасно вытащить (OTA Pulse / payload.bin).
3. Подробная пошаговая инструкция (что куда нажимать на телефоне, какие разрешения выдать), ссылки строго на официальные GitHub/XDA/4PDA источники, какой Zygisk выбрать (`ReZygisk` или `KriZygisk`, строго ОДИН!) и как не поймать бутлуп.
"@
}

function Invoke-RootOverlayRemove {
    Ensure-Device
    if (-not (Test-DeviceRoot)) { throw 'Для удаления overlay/bind-mount с живой системы нужен root (su).' }
    Head 'Снятие активных bind-mount / Overlay (без удаления модуля)'
    $targets = @(
        '/my_product/etc/permissions/oplus_google_cn_gms_features.xml',
        '/my_product/etc/permissions/oplus.feature.control_cn_gms.xml',
        '/my_product/etc/config/sys_gms_download_app_whitelist.xml',
        '/my_region/etc/extension/com.oplus.app-features.xml',
        '/product/etc/permissions/cn.google.services.xml',
        '/system/etc/permissions/cn.google.services.xml',
        '/system_ext/etc/permissions/cn.google.services.xml',
        '/my_product/etc/permissions/cn.google.services.xml'
    )
    foreach ($t in $targets) {
        [void](Invoke-SuShell ('umount -l "' + $t + '" 2>/dev/null || umount "' + $t + '" 2>/dev/null || true'))
    }
    Ok 'Живые bind-mount overlay размонтированы. При желании выполните Soft Reboot.'
}

function Invoke-QualcommEfsBandsCheck {
    param([switch]$BackupOnly)
    Ensure-Device
    if (-not (Test-DeviceRoot)) { throw 'Доступ к EFS / modem policyman требует root (su) или WebUSB DIAG.' }
    Head 'Qualcomm EFS / разблокировка LTE и 5G бэндов'
    $paths = (Invoke-SuShell 'ls /mnt/vendor/persist/rfs/msm/mpss/readonly/vendor/mbn/mcfg_sw/ /mnt/vendor/persist/rfs/msm/mpss/policyman/ 2>/dev/null || find /mnt/vendor/persist /persist -name "*policyman*" -o -name "global_defines.xml" -o -name "generic_band_restrictions.xml" 2>/dev/null').Trim()
    if (-not $paths) {
        Warn 'Файлы Qualcomm EFS policyman (global_defines.xml / generic_band_restrictions.xml) не найдены в /mnt/vendor/persist (возможно, чипсет не Qualcomm или другой путь EFS).'
        Say '  Для ручной/WebUSB-настройки DIAG на OnePlus 16 откройте ColorOS-Globalizer -> Qualcomm EFS.'
        return $null
    }
    $bDir = Join-Path $script:DataDir ('efs-backup\' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
    New-Item -ItemType Directory -Path $bDir -Force | Out-Null
    $foundFiles = @($paths -split "`r?`n" | Where-Object { $_ -match '\.xml$' } | Select-Object -Unique)
    foreach ($rf in $foundFiles) {
        $fn = [IO.Path]::GetFileName($rf)
        $tmpRemote = '/data/local/tmp/' + $fn
        [void](Invoke-SuShell ('cp "' + $rf + '" "' + $tmpRemote + '" && chmod 0644 "' + $tmpRemote + '"'))
        Invoke-Adb -Arguments @('-s', $script:Serial, 'pull', $tmpRemote, (Join-Path $bDir $fn)) -AllowFail | Out-Null
        [void](Invoke-SuShell ('rm -f "' + $tmpRemote + '"'))
    }
    Ok ('Найдено XML-файлов policyman: ' + $foundFiles.Count + '. Бэкап сохранён: ' + $bDir)
    foreach ($rf in $foundFiles) { Say ('  • ' + $rf) }
    Say '  [!] Внимание: универсальная автозапись EFS отключена во избежание слёта модема на других моделях. Редактируйте только по гайду вашей модели с сохранённым бэкапом выше.'
    return $bDir
}

function Get-ShizukuStatus {
    param([switch]$Stellar)
    Ensure-Device
    $pkg = if ($Stellar) { 'roro.stellar.manager' } else { 'moe.shizuku.privileged.api' }
    $daemon = if ($Stellar) { 'stellar_server' } else { 'shizuku_server' }
    $pmPath = (Invoke-Sh ('pm path ' + $pkg) -AllowFail).Trim()
    $installed = ($pmPath -match 'package:(\S+)')
    $apkPath = if ($installed) { $matches[1] } else { '' }
    $psLine = (Invoke-Sh ('ps -A | grep ' + $(if ($Stellar) { 'stellar' } else { 'shizuku' })) -AllowFail).Trim()
    $svcDump = ''
    if (-not $psLine) { $svcDump = (Invoke-Sh ('dumpsys activity services ' + $pkg) -AllowFail).Trim() }
    $running = ($psLine -match ($daemon + '|' + [regex]::Escape($pkg))) -or ($svcDump -match 'ServiceRecord')
    $statusTxt = if (-not $installed) { 'Не установлен' } elseif ($running) { 'Установлен и ЗАПУЩЕН (ADB)' } else { 'Установлен, но остановлен' }
    return [pscustomobject]@{
        Installed  = $installed
        Running    = $running
        ApkPath    = $apkPath
        Package    = $pkg
        Name       = $(if ($Stellar) { 'Stellar' } else { 'Shizuku' })
        StatusText = $statusTxt
    }
}

function Invoke-ShizukuManage {
    param(
        [switch]$Install,
        [switch]$Start,
        [switch]$Open,
        [switch]$Stellar
    )
    Ensure-Device
    $appName = if ($Stellar) { 'Stellar' } else { 'Shizuku' }
    $pkg = if ($Stellar) { 'roro.stellar.manager' } else { 'moe.shizuku.privileged.api' }
    $catId = if ($Stellar) { 'stellar' } else { 'shizuku' }
    $libName = if ($Stellar) { 'libstellar.so' } else { 'libshizuku.so' }
    $st = Get-ShizukuStatus -Stellar:$Stellar
    Head ($(if ($Stellar) { 'Управление Stellar (форк Shizuku по ADB)' } else { 'Управление Shizuku (без root по ADB)' }))
    Say ('  Текущий статус: ' + (T $st.StatusText))

    if ($Install -or ($Start -and -not $st.Installed)) {
        Say ('  Устанавливаю ' + $appName + ' с GitHub...')
        Invoke-AppsCli -Ids @($catId)
        $st = Get-ShizukuStatus -Stellar:$Stellar
        if ($st.Installed) {
            Invoke-Sh ('monkey -p ' + $pkg + ' -c android.intent.category.LAUNCHER 1') -AllowFail | Out-Null
            Start-Sleep -Milliseconds 900
        }
    }

    if ($Start) {
        if (-not $st.Installed) { throw ($appName + ' не установлен.') }
        Say ('  Запускаю сервер ' + $appName + ' через ADB...')
        $shOut = ''
        if (-not $Stellar) {
            $shOut = Invoke-Sh 'sh /sdcard/Android/data/moe.shizuku.privileged.api/start.sh' -AllowFail
        }
        if ($Stellar -or -not $shOut -or $shOut -match 'No such file|not found') {
            $extraArg = if ($Stellar) { '--apk="$P" </dev/null >/data/local/tmp/stellar.log 2>&1' } else { '' }
            $apkDirCmd = 'P=$(pm path ' + $pkg + ' | head -n 1 | cut -d: -f2); D=$(dirname "$P"); LIB=$(find "$D/lib" -name "' + $libName + '" 2>/dev/null | head -n 1); if [ -n "$LIB" ]; then "$LIB" ' + $extraArg + '; else echo "NO_START_SH"; fi'
            $shOut = Invoke-Sh $apkDirCmd -AllowFail
        }
        Start-Sleep -Milliseconds 600
        $st2 = Get-ShizukuStatus -Stellar:$Stellar
        if ($st2.Running -or ($shOut -and $shOut -notmatch 'NO_START_SH|No such file|Permission denied')) {
            if ($Stellar) {
                Ok 'Сервер Stellar активирован через ADB! Программы (Shark-en, Canta и др.) могут запрашивать доступ.'
            } else {
                Ok 'Сервер Shizuku активирован через ADB! Программы (Canta, OwnDroid и др.) могут запрашивать доступ.'
            }
        } else {
            Warn ('Откройте ' + $appName + ' на экране телефона 1 раз, затем повторите запуск через ADB.')
            Invoke-Sh ('monkey -p ' + $pkg + ' -c android.intent.category.LAUNCHER 1') -AllowFail | Out-Null
        }
        $st = $st2
    } elseif ($Open -and $st.Installed) {
        Invoke-Sh ('monkey -p ' + $pkg + ' -c android.intent.category.LAUNCHER 1') -AllowFail | Out-Null
        Ok ($appName + ' открыт на телефоне.')
    }
    return $st
}

function Get-AppUsageStats {
    param(
        [int]$MinDaysUnused = 0,
        [switch]$IncludeSystem
    )
    Ensure-Device
    $prof = Get-DeviceProfile
    $third = Get-PackageSet @('-3')
    $installed = Get-PackageSet
    $launchable = Get-Launchable
    $hard = Get-FamilyHardBlock -Profile $prof

    $targetPkgs = New-Object System.Collections.Generic.List[string]
    foreach ($p in $installed.Keys) {
        if ($third.ContainsKey($p)) { [void]$targetPkgs.Add($p) }
        elseif ($IncludeSystem -and $launchable.ContainsKey($p) -and -not $hard.ContainsKey($p)) { [void]$targetPkgs.Add($p) }
    }
    $names = @{}
    if ($targetPkgs.Count -gt 0 -and (Get-Command -Name 'Get-AppNames' -ErrorAction SilentlyContinue)) {
        try { $names = Get-AppNames -Packages ($targetPkgs.ToArray()) } catch { }
    }

    $raw = Invoke-Sh 'dumpsys usagestats' -AllowFail
    $bestDate = @{}
    $bestTimeStr = @{}
    $bestTotal = @{}
    $bestCount = @{}

    $rx = 'package=(\S+)\s+totalTimeUsed="([^"]+)"\s+lastTimeUsed="([^"]+)"(?:.*?appLaunchCount=(\d+))?'
    foreach ($line in @($raw -split "`r?`n")) {
        if ($line -notmatch 'lastTimeUsed="') { continue }
        $m = [regex]::Match($line, $rx)
        if (-not $m.Success) { continue }
        $pkg = $m.Groups[1].Value
        $tot = $m.Groups[2].Value
        $dtStr = $m.Groups[3].Value
        $cnt = if ($m.Groups[4].Success) { [int]$m.Groups[4].Value } else { 0 }

        $dt = [datetime]::MinValue
        if ($dtStr -and $dtStr -notmatch '^1970-') {
            [void][datetime]::TryParseExact($dtStr, 'yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$dt)
        }
        if (-not $bestDate.ContainsKey($pkg) -or $dt -gt $bestDate[$pkg]) {
            $bestDate[$pkg] = $dt
            $bestTimeStr[$pkg] = $dtStr
            $bestTotal[$pkg] = $tot
        }
        if (-not $bestCount.ContainsKey($pkg) -or $cnt -gt $bestCount[$pkg]) {
            $bestCount[$pkg] = $cnt
        }
    }

    $now = Get-Date
    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($p in $installed.Keys) {
        $isThird = $third.ContainsKey($p)
        if (-not $isThird) {
            if (-not $IncludeSystem) { continue }
            if (-not $launchable.ContainsKey($p)) { continue }
            if ($hard.ContainsKey($p)) { continue }
        }
        $dt = if ($bestDate.ContainsKey($p)) { $bestDate[$p] } else { [datetime]::MinValue }
        $isNever = ($dt.Year -lt 2000)
        $days = if ($isNever) { 9999 } else { [int][Math]::Max(0, [Math]::Floor(($now - $dt).TotalDays)) }
        if ($MinDaysUnused -gt 0 -and $days -lt $MinDaysUnused) { continue }

        $lastTxt = if ($isNever) {
            T 'Никогда не открывалось'
        } elseif ($days -eq 0) {
            (T 'Сегодня (') + $dt.ToString('HH:mm') + ')'
        } else {
            ([string]$days + ' ' + (T 'дн. назад (') + $dt.ToString('yyyy-MM-dd') + ')')
        }
        $title = if ($names.ContainsKey($p) -and $names[$p]) { [string]$names[$p] } else { $p }
        $rows.Add([pscustomobject]@{
            Package      = $p
            Title        = $title
            UserApp      = $isThird
            DaysUnused   = $days
            LastUsedText = $lastTxt
            TotalTime    = $(if ($bestTotal.ContainsKey($p)) { $bestTotal[$p] } else { '00:00' })
            LaunchCount  = $(if ($bestCount.ContainsKey($p)) { $bestCount[$p] } else { 0 })
            ActionHint   = $(if ($isThird) { 'Remove' } else { 'Disable' })
        })
    }

    return @($rows | Sort-Object @{ Expression = 'DaysUnused'; Descending = $true }, @{ Expression = 'LaunchCount'; Descending = $false }, @{ Expression = 'Title'; Descending = $false })
}

function Get-RomFlashFlow {
    param([string]$RomTitle = '', [string]$RomUrl = '')
    $u = Get-MultiVendorUnlockStatus -FastPrompt
    $p = $u.Profile
    $codename = ([string]$p.Device).Trim()
    $unlockBlocked = ($p.Family -in @('vivo / iQOO', 'Honor'))
    $isUnlocked = [bool]$u.IsUnlocked

    $wikiUrl = if ($codename) { 'https://wiki.lineageos.org/devices/' + $codename + '/install' } else { 'https://wiki.lineageos.org/devices/' }
    $flashUrl = if ($RomUrl -and $RomUrl -match '^https?://') { $RomUrl } else { $wikiUrl }

    $unlockSteps = New-Object System.Collections.Generic.List[string]
    if ($isUnlocked) {
        $unlockSteps.Add('Загрузчик уже разблокирован (verifiedbootstate=orange / flash.locked=0) — можно сразу переходить к Этапу 2 (прошивка ROM).')
    } elseif ($unlockBlocked) {
        $unlockSteps.Add('Официальная разблокировка загрузчика для этого бренда ЗАКРЫТА производителем — установка кастомных прошивок и TWRP невозможна.')
        $unlockSteps.Add('Используйте безопасную глобализацию без root: Shizuku + Умная рекламорезка + Чеклист твиков на вкладке «Сервис».')
    } else {
        $unlockSteps.Add('1. Сделайте полный бэкап (Перенос + Быстрый бэкап DCIM) — разблокировка ПОЛНОСТЬЮ сотрёт память телефона.')
        if ($p.Family -eq 'Xiaomi' -or $p.IsXiaomi) {
            $unlockSteps.Add('2. Включите OEM Unlock и привяжите Mi-аккаунт в «Статус Mi Unlock» (через мобильную сеть), затем подайте заявку через Mi Community / HyperOS Bypass.')
            $unlockSteps.Add('3. Скачайте MiUnlockTool на ПК, переведите телефон в Fastboot (громкость вниз + питание) и выполните разблокировку.')
        } elseif ($p.Family -eq 'Samsung') {
            $unlockSteps.Add('2. ВНИМАНИЕ: разблокировка Samsung прожигает Knox e-fuse 0x1 навсегда (отключатся Samsung Pass / Pay / Защищённая папка).')
            $unlockSteps.Add('3. Включите OEM Unlock в параметрах разработчика, зажмите обе клавиши громкости при подключении кабеля (Download Mode) -> длинное нажатие Громкость+.')
        } elseif ($p.Family -eq 'OnePlus' -or $p.IsColorOs) {
            if ($p.IsCn -or $p.Family -in @('OPPO', 'realme')) {
                $unlockSteps.Add('2. Для CN OnePlus / OPPO / realme восстановите 12 служб (Deep Testing), установите DeepTesting.apk и дождитесь одобрения заявки.')
            } else {
                $unlockSteps.Add('2. Включите «Заводская разблокировка (OEM Unlock)» в Параметрах разработчика.')
            }
            $unlockSteps.Add('3. Проверьте индекс ARB (anti-rollback), перезагрузитесь в fastboot (`adb reboot bootloader`) и выполните `fastboot flashing unlock`.')
        } else {
            $unlockSteps.Add('2. Включите «Заводская разблокировка (OEM Unlock)» в Параметрах разработчика.')
            $unlockSteps.Add('3. Переведите телефон в fastboot (`adb reboot bootloader`) и выполните `fastboot flashing unlock` (для Motorola сначала получите код на портале).')
        }
    }

    $flashSteps = New-Object System.Collections.Generic.List[string]
    if ($unlockBlocked) {
        $flashSteps.Add('Недоступно без разблокированного загрузчика.')
    } else {
        $flashSteps.Add('1. Убедитесь, что загрузчик РАЗБЛОКИРОВАН (Этап 1 завершён) и версия стоковой прошивки / Vendor совпадает с требованиями темы ROM (на OnePlus проверьте ARB!).')
        $flashSteps.Add('2. Скачайте архив ROM, совместимые GApps (если ROM без Google-сервисов) и файлы Recovery (`boot.img` / `vendor_boot.img` / `recovery.img`).')
        $flashSteps.Add('3. В режиме fastboot прошейте Recovery по инструкции конкретной темы (`fastboot flash recovery ...` или `fastboot flash boot ...`) и перезагрузитесь в Recovery.')
        $flashSteps.Add('4. В Recovery выполните `Factory Reset -> Format Data / Factory Reset` (обязательно при первом переходе со стока).')
        $flashSteps.Add('5. Выберите `Apply Update -> Apply from ADB` и прошейте архив командой `adb sideload <имя_прошивки>.zip`, затем (при необходимости) GApps и перезагрузитесь.')
    }

    return [pscustomobject]@{
        Unlock        = $u
        RomTitle      = $RomTitle
        UnlockBlocked = $unlockBlocked
        IsUnlocked    = $isUnlocked
        UnlockUrl     = $u.GuideUrl
        FlashUrl      = $flashUrl
        WikiUrl       = $wikiUrl
        UnlockSteps   = $unlockSteps.ToArray()
        FlashSteps    = $flashSteps.ToArray()
    }
}

function Get-VivoAodWhitelistState {
    $candidates = @(
        @{ Namespace = 'secure'; Key = 'allow_notification_applist_v3' }
        @{ Namespace = 'secure'; Key = 'allow_notification_applist' }
        @{ Namespace = 'system'; Key = 'allow_notification_applist' }
    )
    $chosenNs = 'secure'
    $chosenKey = 'allow_notification_applist_v3'
    $raw = ''
    foreach ($cand in $candidates) {
        $val = (Invoke-Sh ('settings get ' + $cand.Namespace + ' ' + $cand.Key) -AllowFail).Trim()
        if ($val -and $val -ne 'null') {
            $chosenNs = $cand.Namespace
            $chosenKey = $cand.Key
            $raw = $val
            break
        }
    }
    $existing = @($raw -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $set = @{}
    foreach ($ep in $existing) { $set[$ep] = $true }
    return [pscustomobject]@{
        Namespace   = $chosenNs
        Key         = $chosenKey
        Existing    = $existing
        ExistingSet = $set
    }
}

function Get-VivoAodCandidatePackages {
    param(
        [ValidateSet('important', 'all')][string]$Mode = 'important',
        $Installed = $null,
        $Disabled = $null,
        $Third = $null
    )
    if (-not $Installed) { $Installed = Get-PackageSet }
    if (-not $Disabled) { $Disabled = Get-PackageSet @('-d') }
    $active = @($Installed.Keys | Where-Object { -not $Disabled.ContainsKey($_) } | Sort-Object)
    if ($Mode -eq 'all') {
        if (-not $Third) { $Third = Get-PackageSet @('-3') }
        $list = New-Object System.Collections.Generic.List[string]
        foreach ($gp in @('com.google.android.gms', 'com.google.android.gsf', 'com.android.vending', 'com.google.android.gm', 'com.google.android.calendar', 'com.google.android.apps.messaging', 'com.google.android.dialer')) {
            if ($Installed.ContainsKey($gp) -and -not $Disabled.ContainsKey($gp) -and -not $list.Contains($gp)) { [void]$list.Add($gp) }
        }
        foreach ($p in @($Third.Keys | Sort-Object)) {
            if ($Installed.ContainsKey($p) -and -not $Disabled.ContainsKey($p) -and -not $list.Contains($p)) { [void]$list.Add($p) }
        }
        return $list.ToArray()
    }

    $matched = New-Object System.Collections.Generic.List[string]
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($gp in @('com.google.android.gm', 'com.google.android.calendar', 'com.google.android.apps.messaging', 'com.google.android.dialer')) {
        if ($Installed.ContainsKey($gp) -and -not $Disabled.ContainsKey($gp) -and $seen.Add($gp)) { [void]$matched.Add($gp) }
    }
    if ((Get-Command -Name 'Get-AppPresetsConfig' -ErrorAction SilentlyContinue) -and (Get-Command -Name 'Resolve-AppPresetGroup' -ErrorAction SilentlyContinue)) {
        $cfg = Get-AppPresetsConfig
        $prioIds = @($cfg.important_priority_groups)
        if ($prioIds.Count -eq 0) { $prioIds = @('messengers', 'ru_banks', 'ru_gov', 'vpn_proxy', 'google_apps', 'fuel_auto') }
        foreach ($gid in $prioIds) {
            $res = Resolve-AppPresetGroup -GroupId ([string]$gid)
            if (-not $res) { continue }
            foreach ($p in $active) {
                if (-not $seen.Contains($p) -and (Test-PackageMatchesPreset -Package $p -Group $res)) {
                    [void]$seen.Add($p)
                    [void]$matched.Add($p)
                }
            }
        }
    } elseif (Get-Command -Name 'Get-ImportantPackagesFromPresets' -ErrorAction SilentlyContinue) {
        foreach ($p in @(Get-ImportantPackagesFromPresets)) {
            if ($Installed.ContainsKey($p) -and -not $Disabled.ContainsKey($p) -and $seen.Add($p)) { [void]$matched.Add($p) }
        }
    }
    return $matched.ToArray()
}

function Invoke-CnPushBoost {
    param(
        [switch]$Apply,
        [switch]$GmsOnly,
        [switch]$ThirdOnly,
        [switch]$NoGms,
        [switch]$NoFreezer,
        [switch]$AodWhitelist,
        [ValidateSet('important', 'all')][string]$AodMode = 'important',
        [switch]$AodOnly
    )
    Ensure-Device
    $prof = Get-DeviceProfile
    $isVivo = ($prof.IsVivo -or $prof.Family -eq 'vivo / iQOO')
    if ($AodOnly -and -not $isVivo) {
        Warn 'Режим -AodOnly предназначен только для vivo / iQOO (OriginOS).'
        return
    }
    $installed = Get-PackageSet
    $disabled = Get-PackageSet @('-d')
    $third = Get-PackageSet @('-3')

    $googlePkgs = @(
        'com.google.android.gms',
        'com.google.android.gsf',
        'com.android.vending',
        'com.google.android.googlequicksearchbox',
        'com.google.android.gm',
        'com.google.android.projection.gearhead'
    )
    $googleSet = @{}
    foreach ($gp in $googlePkgs) { $googleSet[$gp] = $true }

    $includeGms = -not ($NoGms -or ($ThirdOnly -and -not $GmsOnly))
    $includeThird = (-not $GmsOnly) -or $ThirdOnly
    if ($NoGms -and $GmsOnly -and -not $ThirdOnly) {
        $includeGms = $false
        $includeThird = $false
    }

    $targets = New-Object System.Collections.Generic.List[string]
    if ($includeGms) {
        foreach ($p in $googlePkgs) {
            if ($installed.ContainsKey($p) -and -not $disabled.ContainsKey($p) -and -not $targets.Contains($p)) { [void]$targets.Add($p) }
        }
    }
    if ($includeThird) {
        foreach ($p in $third.Keys) {
            if (-not $includeGms -and $googleSet.ContainsKey($p)) { continue }
            if ($installed.ContainsKey($p) -and -not $disabled.ContainsKey($p) -and -not $targets.Contains($p)) { [void]$targets.Add($p) }
        }
    }

    $phantomCur = (Invoke-Sh 'settings get global settings_enable_monitor_phantom_procs' -AllowFail).Trim()
    $freezerCur = (Invoke-Sh 'device_config get activity_manager_native_boot use_freezer' -AllowFail).Trim()

    $aodKey = 'allow_notification_applist_v3'
    $aodNs = 'secure'
    $aodExisting = @()
    $aodTargets = @()
    $aodMissing = @()
    if ($isVivo) {
        $aodState = Get-VivoAodWhitelistState
        $aodNs = $aodState.Namespace
        $aodKey = $aodState.Key
        $aodExisting = $aodState.Existing
        $aodSet = $aodState.ExistingSet
        $aodTargets = @(Get-VivoAodCandidatePackages -Mode $AodMode -Installed $installed -Disabled $disabled -Third $third)
        foreach ($tp in $aodTargets) {
            if (-not $aodSet.ContainsKey($tp)) { $aodMissing += $tp }
        }
    }

    Head ('CN Пуш-буст и анти-заморозка (' + $prof.Model + ')')
    if (-not $prof.IsCn -and $prof.RomFamily -notin @('coloros', 'hyperos', 'miui', 'originos', 'funtouchos')) {
        Say '  Примечание: на Global Pixel/AOSP пуши обычно работают без агрессивного Doze; буст нужен в основном для CN-прошивок ColorOS / HyperOS / OriginOS.'
    }
    if (-not $AodOnly) {
        if ($includeGms -and $includeThird) {
            Say ('  Целевых пакетов (GMS + сторонние в фоне): ' + $targets.Count)
        } elseif ($includeGms) {
            Say ('  Целевых пакетов (только GMS в фоне): ' + $targets.Count)
        } elseif ($includeThird) {
            Say ('  Целевых пакетов (только сторонние -3 в фоне, без GMS): ' + $targets.Count)
        } else {
            Say '  Целевых пакетов: фон пакетов не меняется.'
        }
        if (-not $NoFreezer) {
            Say ('  Дочерние процессы (phantom_procs): ' + $(if ($phantomCur -and $phantomCur -ne 'null') { $phantomCur } else { 'по умолчанию' }) + ' -> 0')
            Say ('  Заморозка кеша (use_freezer):      ' + $(if ($freezerCur -and $freezerCur -ne 'null') { $freezerCur } else { 'по умолчанию' }) + ' -> false')
        } else {
            Say '  Анти-заморозка (phantom_procs / use_freezer): без изменений.'
        }
    }
    if ($isVivo) {
        $aodModeLbl = if ($AodMode -eq 'all') { 'все сторонние' } else { 'важные приложения' }
        Say ('  Белый список AOD (' + $aodNs + '/' + $aodKey + ', режим: ' + $aodModeLbl + '): в списке ' + $aodExisting.Count + ', целевых: ' + $aodTargets.Count + ', отсутствует: ' + $aodMissing.Count)
    }

    $okCount = 0
    if ($Apply) {
        $doPkgBg = (-not $AodOnly) -and ($includeGms -or $includeThird) -and ($targets.Count -gt 0)
        $doFreezer = (-not $AodOnly) -and (-not $NoFreezer)
        $doAodNow = $isVivo -and ($AodWhitelist -or $AodOnly)
        if (-not $doPkgBg -and -not $doFreezer -and -not $doAodNow) {
            Warn 'Не выбран ни один пункт для применения (укажите GMS, сторонние (-3), анти-заморозку или AOD).'
            return
        }
        $snapPkgs = if ($AodOnly) { @($aodTargets) } else { @($targets) }
        $snap = $null
        try { $snap = New-RestorePoint -Reason 'pushboost' -Packages $snapPkgs } catch { Warn ('Точка восстановления не создана: ' + $_.Exception.Message) }
        if ($doPkgBg) {
            $idleMap = @{}
            foreach ($w in @(Get-DeviceIdleWhitelist)) { if ($w) { $idleMap[$w] = $true } }
            $batchAppOps = @{}
            if (Get-Command -Name 'Get-AppOpsModesBatch' -ErrorAction SilentlyContinue) {
                $batchAppOps = Get-AppOpsModesBatch -Packages @($targets) -Ops @('RUN_ANY_IN_BACKGROUND', 'RUN_IN_BACKGROUND', 'WAKE_LOCK')
            }
            foreach ($p in $targets) {
                try {
                    [void](Set-ToolDeviceIdle -Package $p -KnownWhitelist $idleMap)
                    if ($batchAppOps[$p + '|RUN_ANY_IN_BACKGROUND'] -ne 'allow') {
                        [void](Set-ToolAppOps -Package $p -Op 'RUN_ANY_IN_BACKGROUND' -Mode 'allow')
                    }
                    if ($batchAppOps[$p + '|WAKE_LOCK'] -ne 'allow') {
                        [void](Set-ToolAppOps -Package $p -Op 'WAKE_LOCK' -Mode 'allow')
                    }
                    $okCount++
                } catch {
                    Say ('  пропуск ' + $p + ': ' + (Format-AdbError $_.Exception.Message))
                }
            }
            $needRunInBg = @($targets | Where-Object { $batchAppOps[$_ + '|RUN_IN_BACKGROUND'] -ne 'allow' })
            for ($start = 0; $start -lt $needRunInBg.Count; $start += 40) {
                $chunk = @($needRunInBg[$start..([Math]::Min($start + 39, $needRunInBg.Count - 1))])
                if ($chunk.Count -gt 0) {
                    Invoke-Sh ('for p in ' + ($chunk -join ' ') + '; do cmd appops set $p RUN_IN_BACKGROUND allow; done') -AllowFail | Out-Null
                    foreach ($rp in $chunk) {
                        $prevMode = if ($batchAppOps[$rp + '|RUN_IN_BACKGROUND']) { [string]$batchAppOps[$rp + '|RUN_IN_BACKGROUND'] } else { 'default' }
                        Write-Journal 'appops' $rp 'AppOps' 'ok' '' 'RUN_IN_BACKGROUND' $prevMode 'allow'
                    }
                }
            }
        }
        if ($doFreezer) {
            try {
                [void](Set-ToolSetting -Namespace 'global' -Key 'settings_enable_monitor_phantom_procs' -Value '0')
                Ok '  settings_enable_monitor_phantom_procs = 0 [Постоянно]'
            } catch {
                Say '  phantom_procs: прошивка не подтвердила изменение (не критично).'
            }
            Invoke-Sh 'device_config put activity_manager_native_boot use_freezer false' -AllowFail | Out-Null
            $frzAfter = (Invoke-Sh 'device_config get activity_manager_native_boot use_freezer' -AllowFail).Trim()
            if ($frzAfter -eq 'false') { Ok '  use_freezer = false (заморозка кешированных приложений отключена) [Постоянно, проверить после OTA]' }
            else { Say '  use_freezer: отключите «Приостановить работу кешированных приложений» в Параметрах разработчика вручную и перезагрузите.' }
        }
        if ($doAodNow) {
            if ($aodMissing.Count -eq 0) {
                Ok ('  AOD-список (' + $aodKey + '): все целевые приложения уже добавлены.')
            } else {
                $merged = (@($aodExisting) + @($aodMissing) | Where-Object { $_ } | Select-Object -Unique)
                $val = ($merged -join ';') + ';'
                try {
                    [void](Set-ToolSetting -Namespace $aodNs -Key $aodKey -Value $val)
                    Ok ('  AOD-список (' + $aodKey + '): добавлено приложений: ' + $aodMissing.Count + ' [Постоянно]')
                } catch {
                    Warn ('  AOD-список (' + $aodKey + '): ' + $_.Exception.Message)
                }
            }
        }
        if ($doPkgBg) {
            Ok ('Готово: фон и Doze whitelist разрешены для ' + $okCount + ' из ' + $targets.Count + ' приложений [Постоянно].')
        } elseif ($doFreezer) {
            Ok 'Готово: анти-заморозка применена [Постоянно, проверить после OTA].'
        }
        if ($snap) { Say ('Откатить: .\toolkit.ps1 restore -Point ' + $snap.Id) }
    } else {
        $hint = '  Запуск: .\toolkit.ps1 pushboost -Apply [-GmsOnly|-ThirdOnly] [-NoFreezer]'
        if ($isVivo) { $hint += ' [-AodWhitelist] [-AodMode important|all]' }
        Say $hint
    }

    Say ''
    if ($isVivo) {
        Warn 'ВАЖНО для vivo OriginOS (без этого пуши и иконки AOD всё равно могут пропадать):'
        Say '  1. Автозапуск и Связанный запуск: откройте .\toolkit.ps1 autostart (или iManager -> Приложения -> Автозапуск) и включите для нужных программ.'
        Say '  2. Батарея приложения: выберите «Высокое фоновое энергопотребление» / «Разрешить использование в фоновом режиме».'
        Say '  3. Настройки -> Батарея -> Управление энергосбережением: выключите «Оптимизацию режима ожидания во сне» и отключение сети при выключенном экране.'
        Say '  4. Закрепите мессенджеры «замочком» в недавних; если приложения переносились клонированием — переустановите их с нуля для обновления FCM-токенов.'
        Say '  5. Если иконки на AOD пропадут после перезагрузки: Настройки -> Экран и обои -> AOD -> выключите и снова включите «Уведомления на выключенном экране».'
    } else {
        Warn 'ВАЖНО для CN ColorOS 16/17 (без этого пуши всё равно могут пропадать):'
        Say '  1. Клонирование (Clone Phone): если приложения переносились клоном со старого телефона, FCM push-токены часто ломаются — переустановите мессенджеры и банки с нуля!'
        Say '  2. На телефоне: Автозапуск = вкл + Связанный запуск = вкл + «замочек» в недавних (для моделей вроде Find X6 обязательно).'
        Say '  3. Gmail: три полоски -> Настройки -> аккаунт -> «Уведомления о входящих» -> «Уведомлять о каждом сообщении» (вкл).'
        Say '  4. После правок перезагрузите телефон.'
    }
}
