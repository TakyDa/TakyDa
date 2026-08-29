@echo off
set "DIR=C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown"
set "LOCK=%DIR%\cooldown.lock"
set "LOG=%DIR%\log.txt"

echo %date% %time% - call ended >> "%LOG%"
echo locked > "%LOCK%"

start "" powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%DIR%\show-cooldown.ps1"
