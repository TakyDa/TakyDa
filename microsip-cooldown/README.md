# MicroSIP Cooldown (45 сек после звонка)

Блокирует исходящий набор на 45 секунд после завершения звонка.

## Пути (уже прописаны в скриптах)

| Что | Путь |
|-----|------|
| Скрипты | `C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown` |
| MicroSIP.ini (portable) | `C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.ini` |
| MicroSIP.ini (installed) | `C:\Users\Administrator\AppData\Roaming\MicroSIP\MicroSIP.ini` |
| MicroSIP.exe | `C:\Users\Administrator\AppData\Local\MicroSIP\MicroSIP.exe` |

## Установка на Windows

1. **Полностью закройте MicroSIP** (трей → Выход).
2. PowerShell **от администратора**, выполните:

```powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/TakyDa/TakyDa/cursor/microsip-cooldown-e62e/microsip-cooldown/Deploy-Standalone.ps1" -OutFile "$env:TEMP\Deploy-Standalone.ps1"; powershell -ExecutionPolicy Bypass -File "$env:TEMP\Deploy-Standalone.ps1"
```

3. **Запускайте MicroSIP только через лаунчер** (не через MicroSIP.exe напрямую):
   - `C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown\Start-MicroSIP.cmd`
   - или ярлык на рабочем столе **MicroSIP (с паузой)**

## Почему сбрасывается ini

MicroSIP при **закрытии** перезаписывает `MicroSIP.ini` из памяти. Ручные правки `cmdCallEnd` теряются. Лаунчер **перед каждым запуском** снова прописывает нужные строки.

## Проверка

1. Двойной клик по `C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown\on-call-end.cmd` — должно появиться окно с отсчётом 45 сек.
2. Сделайте тестовый звонок и завершите его — окно должно появиться автоматически.
3. Лог: `C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown\log.txt`

## Удаление

В `MicroSIP.ini` верните:

```ini
cmdCallEnd=""
cmdOutgoingCall=""
```

Удалите папку `C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown`.
