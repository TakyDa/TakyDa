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
