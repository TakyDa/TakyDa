#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'

$targetDir = 'C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown'
$iniPath   = 'C:\Users\Administrator\AppData\Roaming\MicroSIP\MicroSIP.ini'
$msipExe   = 'C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.exe'
$scriptDir = $PSScriptRoot

Write-Host '=== MicroSIP Cooldown Installer ===' -ForegroundColor Cyan

if (-not (Test-Path $msipExe)) {
    Write-Warning "MicroSIP not found: $msipExe"
}

New-Item -ItemType Directory -Path $targetDir -Force | Out-Null

$files = @(
    'on-call-end.cmd',
    'on-outgoing-call.cmd',
    'show-cooldown.ps1'
)

foreach ($name in $files) {
    $src = Join-Path $scriptDir $name
    $dst = Join-Path $targetDir $name
    if (-not (Test-Path $src)) {
        throw "Missing file: $src"
    }
    Copy-Item -Path $src -Destination $dst -Force
    Write-Host "  copied $name"
}

if (-not (Test-Path $iniPath)) {
    throw "MicroSIP.ini not found: $iniPath"
}

$backup = "$iniPath.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Copy-Item $iniPath $backup -Force
Write-Host "  backup: $backup"

$content = Get-Content $iniPath -Raw -Encoding UTF8
$endCmd  = Join-Path $targetDir 'on-call-end.cmd'
$outCmd  = Join-Path $targetDir 'on-outgoing-call.cmd'

function Set-IniValue([string]$text, [string]$key, [string]$value) {
    $pattern = "(?m)^$key=.*$"
    $line = "$key=`"$value`""
    if ($text -match $pattern) {
        return [regex]::Replace($text, $pattern, $line)
    }
    return $text.TrimEnd() + "`r`n$line`r`n"
}

$content = Set-IniValue $content 'cmdCallEnd' $endCmd
$content = Set-IniValue $content 'cmdOutgoingCall' $outCmd

[System.IO.File]::WriteAllText($iniPath, $content, [System.Text.UTF8Encoding]::new($false))
Write-Host '  updated MicroSIP.ini' -ForegroundColor Green

Write-Host ''
Write-Host 'Done. Close MicroSIP completely and start it again.' -ForegroundColor Yellow
Write-Host "Scripts: $targetDir"
Write-Host "Log:     $targetDir\log.txt"
Write-Host ''
Write-Host 'Test: double-click on-call-end.cmd — countdown window should appear.'
