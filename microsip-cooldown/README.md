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

1. Скопируйте папку `microsip-cooldown` на компьютер (например в `C:\Temp\microsip-cooldown`).
2. **Полностью закройте MicroSIP** (трей → Выход).
3. Правый клик по `INSTALL.bat` → **Запуск от имени администратора**.
4. Запустите MicroSIP снова.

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
