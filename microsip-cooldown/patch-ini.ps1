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
    Write-Log "patch-ini: ini not found: $iniPath"
    exit 1
}

# MicroSIP uses UTF-16 LE with BOM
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

Write-Log 'patch-ini: cmdCallEnd and cmdOutgoingCall applied'
