# Standalone installer — run in PowerShell as Administrator on Windows.

$ErrorActionPreference = 'Stop'

$targetDir = 'C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown'
$msipExe   = 'C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.exe'
$msipDir   = 'C:\Users\Administrator\AppData\Local\MicroSIP'
$iniPath   = Join-Path $msipDir 'MicroSIP.ini'
$roamingIni = 'C:\Users\Administrator\AppData\Roaming\MicroSIP\MicroSIP.ini'

New-Item -ItemType Directory -Path $targetDir -Force | Out-Null

@'
@echo off
set "DIR=C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown"
set "LOCK=%DIR%\cooldown.lock"
set "LOG=%DIR%\log.txt"

echo %date% %time% - call ended >> "%LOG%"
echo locked > "%LOCK%"

start "" powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%DIR%\show-cooldown.ps1"
'@ | Set-Content -Path (Join-Path $targetDir 'on-call-end.cmd') -Encoding ASCII

@'
@echo off
set "DIR=C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown"
set "LOCK=%DIR%\cooldown.lock"
set "LOG=%DIR%\log.txt"
set "MSIP=C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.exe"

if exist "%LOCK%" (
    echo %date% %time% - outgoing blocked >> "%LOG%"
    if exist "%MSIP%" (
        "%MSIP%" /hangupall
    )
)
'@ | Set-Content -Path (Join-Path $targetDir 'on-outgoing-call.cmd') -Encoding ASCII

@'
$ErrorActionPreference = 'Stop'

$seconds  = 45
$dir      = 'C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown'
$lockFile = Join-Path $dir 'cooldown.lock'
$logFile  = Join-Path $dir 'log.txt'

function Write-Log($msg) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - $msg" | Out-File -FilePath $logFile -Append -Encoding utf8
}

try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    $form = New-Object System.Windows.Forms.Form
    $form.TopMost = $true
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.Size = New-Object System.Drawing.Size(440, 170)
    $form.Text = 'Пауза после звонка'
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.ControlBox = $false
    $form.BackColor = [System.Drawing.Color]::FromArgb(45, 45, 48)

    $label = New-Object System.Windows.Forms.Label
    $label.Dock = 'Fill'
    $label.TextAlign = 'MiddleCenter'
    $label.ForeColor = [System.Drawing.Color]::White
    $label.Font = New-Object System.Drawing.Font('Segoe UI', 16)
    $form.Controls.Add($label)

    Write-Log 'cooldown window opened'
    $form.Add_Shown({ $form.Activate() })
    $form.Show()

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $seconds) {
        $left = [math]::Ceiling($seconds - $sw.Elapsed.TotalSeconds)
        $label.Text = "Подождите $left сек`r`nНабор номера заблокирован"
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 200
    }

    $form.Close()
    Write-Log 'cooldown finished'
}
catch {
    Write-Log "cooldown error: $_"
    Start-Process mshta.exe -ArgumentList 'about:<html><head><meta charset=utf-8><script>var s=45;function t(){document.body.innerHTML="<h2 style=font-family:Segoe UI;text-align:center;margin-top:60px>Подождите "+s+" сек<br>Набор заблокирован</h2>";if(s--<=0)close();else setTimeout(t,1000);}t();</script></head><body></body></html>' -Wait
}
finally {
    if (Test-Path $lockFile) { Remove-Item $lockFile -Force }
}
'@ | Set-Content -Path (Join-Path $targetDir 'show-cooldown.ps1') -Encoding UTF8

@'
$ErrorActionPreference = 'Stop'

$iniPath  = 'C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.ini'
$targetDir = 'C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown'
$endCmd   = Join-Path $targetDir 'on-call-end.cmd'
$outCmd   = Join-Path $targetDir 'on-outgoing-call.cmd'
$logFile  = Join-Path $targetDir 'log.txt'

function Write-Log($msg) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - $msg" | Out-File -FilePath $logFile -Append -Encoding utf8
}

function Set-IniValue([string]$text, [string]$key, [string]$value) {
    $pattern = "(?m)^$key=.*$"
    $line = "$key=`"$value`""
    if ($text -match $pattern) { return [regex]::Replace($text, $pattern, $line) }
    return $text.TrimEnd() + "`r`n$line`r`n"
}

if (-not (Test-Path $iniPath)) {
    Write-Log "patch-ini: ini not found"
    exit 1
}

$bytes = [System.IO.File]::ReadAllBytes($iniPath)
if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
    $content = [System.Text.Encoding]::Unicode.GetString($bytes, 2, $bytes.Length - 2)
} else {
    $content = [System.IO.File]::ReadAllText($iniPath, [System.Text.Encoding]::UTF8)
}

$content = Set-IniValue $content 'cmdCallEnd' $endCmd
$content = Set-IniValue $content 'cmdOutgoingCall' $outCmd

$encoding = New-Object System.Text.UnicodeEncoding $false, $true
[System.IO.File]::WriteAllText($iniPath, $content, $encoding)
Write-Log 'patch-ini: applied before MicroSIP start'
'@ | Set-Content -Path (Join-Path $targetDir 'patch-ini.ps1') -Encoding UTF8

@'
@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown\patch-ini.ps1"
start "" "C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.exe" %*
'@ | Set-Content -Path (Join-Path $targetDir 'Start-MicroSIP.cmd') -Encoding ASCII

Copy-Item (Join-Path $targetDir 'Start-MicroSIP.cmd') (Join-Path $msipDir 'Start-MicroSIP.cmd') -Force

@'
@echo off
echo %date% %time% - TEST OK >> "C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown\log.txt"
start "" powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown\show-cooldown.ps1"
'@ | Set-Content -Path (Join-Path $targetDir 'TEST.cmd') -Encoding ASCII

# Patch ini now (UTF-16)
& (Join-Path $targetDir 'patch-ini.ps1')

# Create desktop shortcut
$desktop = [Environment]::GetFolderPath('Desktop')
$wsh = New-Object -ComObject WScript.Shell
$lnk = $wsh.CreateShortcut((Join-Path $desktop 'MicroSIP (с паузой).lnk'))
$lnk.TargetPath = Join-Path $targetDir 'Start-MicroSIP.cmd'
$lnk.WorkingDirectory = $msipDir
$lnk.IconLocation = "$msipExe,0"
$lnk.Save()

"$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - deploy OK" | Out-File (Join-Path $targetDir 'log.txt') -Encoding utf8

Write-Host ''
Write-Host '=== DONE ===' -ForegroundColor Green
Write-Host ''
Write-Host 'MicroSIP resets ini on exit — use the LAUNCHER, not MicroSIP.exe directly:' -ForegroundColor Yellow
Write-Host "  $targetDir\Start-MicroSIP.cmd"
Write-Host '  or desktop shortcut: MicroSIP (с паузой)'
Write-Host ''
Write-Host 'Test window:  TEST.cmd'
Write-Host 'Log file:     log.txt'
