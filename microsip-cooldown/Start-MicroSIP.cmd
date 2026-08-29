@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown\patch-ini.ps1"
start "" "C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.exe" %*
