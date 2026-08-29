# Standalone installer — run in PowerShell as Administrator on Windows.
# Patches ALL MicroSIP.ini locations (portable + installed).

$ErrorActionPreference = 'Stop'

$targetDir = 'C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown'
$msipExe   = 'C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.exe'
$iniPaths  = @(
    'C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.ini',   # portable (main)
    'C:\Users\Administrator\AppData\Roaming\MicroSIP\MicroSIP.ini'  # installed
)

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
@echo off
echo %date% %time% - TEST OK >> "C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown\log.txt"
start "" powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown\show-cooldown.ps1"
'@ | Set-Content -Path (Join-Path $targetDir 'TEST.cmd') -Encoding ASCII

$endCmd = Join-Path $targetDir 'on-call-end.cmd'
$outCmd = Join-Path $targetDir 'on-outgoing-call.cmd'

function Set-IniValue([string]$text, [string]$key, [string]$value) {
    $pattern = "(?m)^$key=.*$"
    $line = "$key=`"$value`""
    if ($text -match $pattern) { return [regex]::Replace($text, $pattern, $line) }
    return $text.TrimEnd() + "`r`n$line`r`n"
}

$patched = 0
foreach ($iniPath in $iniPaths) {
    if (-not (Test-Path $iniPath)) {
        Write-Host "SKIP (not found): $iniPath" -ForegroundColor DarkYellow
        continue
    }
    $backup = "$iniPath.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item $iniPath $backup -Force
    $content = Get-Content $iniPath -Raw -Encoding UTF8
    $content = Set-IniValue $content 'cmdCallEnd' $endCmd
    $content = Set-IniValue $content 'cmdOutgoingCall' $outCmd
    [System.IO.File]::WriteAllText($iniPath, $content, [System.Text.UTF8Encoding]::new($false))
    Write-Host "PATCHED: $iniPath" -ForegroundColor Green
    Write-Host "  backup: $backup"
    $patched++
}

if ($patched -eq 0) {
    throw 'No MicroSIP.ini found! Check paths.'
}

# Write startup log
"$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - deploy OK, patched $patched ini file(s)" | Out-File "$targetDir\log.txt" -Encoding utf8

Write-Host ''
Write-Host '=== DONE ===' -ForegroundColor Cyan
Write-Host "1. Close MicroSIP completely (tray -> Exit)"
Write-Host "2. Run TEST: $targetDir\TEST.cmd"
Write-Host "   -> window must appear + line in log.txt"
Write-Host "3. Start MicroSIP again"
Write-Host ''
Write-Host "IMPORTANT: portable MicroSIP uses ini next to exe:" -ForegroundColor Yellow
Write-Host "  C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.ini"
