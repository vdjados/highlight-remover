# Highlight Remover — удаление засветов на голове

Мобильное приложение для **обнаружения и удаления световых зайчиков (засветов) на голове** в видеопотоке камеры в реальном времени.

**Стек:** MediaPipe Face Landmarker, OpenCV (Android), обработка пикселей / inpaint (iOS), CameraX / AVFoundation.

## Вариант задания

> Обнаружение и удаление засветов (световых зайчиков) на голове человека в кадрах видеопотока с видеокамеры в реальном масштабе времени.

## Алгоритм

1. **MediaPipe** находит лицо и 468 landmarks.
2. По индексам mesh строится **полигон области головы** (лоб, темя).
3. Внутри маски детектируются засветы: высокая яркость, низкая насыщенность, локальный контраст с окружением.
4. **Удаление:**
   - **Android:** `cv::inpaint` (OpenCV `INPAINT_TELEA`);
   - **iOS:** заполнение по цвету окружающих пикселей (аналог inpaint).

## Структура

```
highlight-remover/
├── ios/                 # Xcode + CocoaPods + MediaPipe
├── android/             # Android Studio + CameraX + MediaPipe + OpenCV
├── scripts/
│   ├── download-model.ps1
│   └── setup-android.ps1
└── README.md
```

## Быстрый старт (Windows)

### 1. Модель MediaPipe

```powershell
cd highlight-remover\scripts
.\download-model.ps1
```

### 2. Android (основная разработка на Windows)

1. Установите [Android Studio](https://developer.android.com/studio).
2. `File → Open` → папка `highlight-remover/android`.
3. Дождитесь Gradle Sync.
4. Подключите телефон (USB debugging) или эмулятор с камерой.
5. **Run** ▶.

Для демонстрации засветов направьте **яркий источник света** (лампа, окно) на лоб/темя.

### 3. iOS (нужен Mac + Xcode)

На Mac в терминале:

```bash
cd highlight-remover/ios
chmod +x scripts/setup.sh
./scripts/setup.sh
open highlight-remover.xcworkspace
```

Запуск на iPhone: выберите устройство → Run.

> Сборка iOS на Windows невозможна; исходники готовы для Mac из курса.

## Управление в приложении

| Кнопка | Действие |
|--------|----------|
| ✨ | Вкл/выкл удаление засветов |
| 👤 | Показать область головы (полигон) / исходный превью (Android) |

## Технологии (для отчёта)

| Платформа | IDE | CV / ML |
|-----------|-----|---------|
| Android | Android Studio | MediaPipe Tasks Vision, OpenCV 4.9, CameraX |
| iOS | Xcode | MediaPipe Tasks Vision, Core Image, AVFoundation |

## Требования

- **Android:** API 24+, камера, ~150 MB для модели в assets.
- **iOS:** iOS 15+, Xcode 15+, CocoaPods.

## Образец

Проект сделан по аналогии с `dz/dz` (sadness-detector): та же архитектура камера → MediaPipe live stream → обработка кадра, но вместо эмоций — **детекция и inpaint засветов на голове**.

## Возможные проблемы

- **Нет лица в кадре** — подойдите ближе, улучшите освещение.
- **Засветы не видны** — нужен направленный блик на лоб (искусственный свет).
- **CocoaPods таймаут** — `pod install --no-repo-update` или VPN.
- **OpenCV на Android** — при первом запуске проверьте лог; Gradle подтягивает `org.opencv:opencv:4.9.0` автоматически.
