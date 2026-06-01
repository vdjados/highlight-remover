# Highlight Remover — iOS

Приложение для **удаления засветов на голове** в реальном времени (MediaPipe + inpaint).

## Требования

- Mac с **Xcode 15+**
- iPhone с **iOS 15+**
- **CocoaPods** (`brew install cocoapods`)

## Запуск (5 шагов)

### 1. Скопируйте папку `highlight-remover` на Mac

Если проект на Windows — перенесите всю папку `highlight-remover` на Mac (флешка, OneDrive, git).

### 2. Установите зависимости

В **Терминале**:

```bash
cd highlight-remover/ios
chmod +x scripts/setup.sh
./scripts/setup.sh
```

Скрипт:
- скачает `face_landmarker.task` в `highlight-remover/Models/`
- выполнит `pod install`
- создаст `highlight-remover.xcworkspace`

> Если `pod install` падает по таймауту CDN (как в образце `dz/dz`):
> ```bash
> pod install --no-repo-update
> ```
> Или скопируйте папку `Pods` из рабочего образца `dz/dz` и снова запустите `pod install --no-repo-update`.

### 3. Откройте workspace

```bash
open highlight-remover.xcworkspace
```

**Важно:** открывайте `.xcworkspace`, **не** `.xcodeproj`.

### 4. Подпись (Signing)

1. В Xcode выберите target **highlight-remover**
2. **Signing & Capabilities**
3. Включите **Automatically manage signing**
4. Выберите свой **Team** (Apple ID)

### 5. Запуск на iPhone

1. Подключите iPhone по USB
2. Выберите устройство вверху Xcode
3. **Run** ▶ (⌘R)
4. На iPhone: **Настройки → Основные → VPN и управление устройством** — доверьте разработчику, если попросит

## Как пользоваться

- Наведите **фронтальную камеру** на лицо
- Для демонстрации засветов направьте **яркий свет на лоб**
- Кнопка **✨** — вкл/выкл удаление засветов
- Кнопка **👤** — показать жёлтую область головы (маску)

## Если «Не найдена модель face_landmarker.task»

Скачайте вручную:

```bash
mkdir -p highlight-remover/Models
curl -fL "https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task" \
  -o highlight-remover/Models/face_landmarker.task
```

В Xcode: файл должен быть в папке `highlight-remover/Models/` и попадать в target (при синхронизированной группе Xcode 16 — автоматически).

## Структура (как в образце dz/dz)

```
highlight-remover/
├── Camera/          — AVFoundation, превью
├── MediaPipe/       — Face Landmarker live stream
├── Processing/      — детекция и удаление засветов
├── UI/              — оверлей
└── Models/          — face_landmarker.task
```

## Android

Папка `highlight-remover/android/` — не нужна, если сдаёте только iOS.
