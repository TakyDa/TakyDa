# Document Scanner & Enhancer (OpenCV & Python)

Утилита для автоматической обработки фотографий документов в идеальный скан для печати с использованием Python и OpenCV.

## Возможности

- **Perspective Transform**: Автоматическое обнаружение контуров документа и перспективное выравнивание листа в строго прямоугольный вид.
- **Shadow Removal & Lighting Normalization**: Оценка фоновой освещенности с помощью сглаживания и деление интенсивности для устранения теней, бликов и градиентов освещения.
- **Adaptive Thresholding (Binarization)**: Адаптивная бинаризация для получения чисто белого фона (255) и четкого контрастного черного текста (0) со сглаживанием шума.
- **Print-Ready Export**: Сохранение результата в `ready_to_print.png` и `scan_for_print.pdf` (с разрешением 300 DPI для печати).

## Установка зависимостей

```bash
pip install opencv-python-headless pillow numpy
```

## Использование

### Базовая обработка:
```bash
python3 scan_document.py /path/to/document_photo.jpg
```

### С дополнительными параметрами:
```bash
python3 scan_document.py /path/to/document_photo.jpg --png ready_to_print.png --pdf scan_for_print.pdf --rotate 0 --c-offset 12
```

Параметры:
- `input_image`: путь к исходной фотографии документа.
- `--png`: путь к выходному PNG файлу (по умолчанию: `ready_to_print.png`).
- `--pdf`: путь к выходному PDF файлу (по умолчанию: `scan_for_print.pdf`).
- `--rotate`: угол поворота при необходимости (`0`, `90`, `180`, `270`).
- `--c-offset`: константа смещения адаптивного порога (по умолчанию: `12`).
