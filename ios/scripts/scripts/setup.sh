#!/bin/bash
set -euo pipefail

export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$PROJECT_DIR"

if ! command -v pod >/dev/null; then
  echo "Установите CocoaPods: brew install cocoapods"
  exit 1
fi

MODEL_PATH="$PROJECT_DIR/sadness-detector/Models/face_landmarker.task"
if [ ! -f "$MODEL_PATH" ]; then
  echo "Скачивание face_landmarker.task..."
  mkdir -p "$(dirname "$MODEL_PATH")"
  curl -fL "https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task" \
    -o "$MODEL_PATH"
fi

# Если Pods уже есть (Podfile.lock) — не обновляем CDN trunk (часто таймаут в РФ/универ-сети)
if [ -d "Pods/MediaPipeTasksVision" ] && [ -f "Podfile.lock" ]; then
  echo "Pods уже установлены — pod install --no-repo-update"
  pod install --no-repo-update
else
  echo "Первая установка — pod install (при таймаутах CDN повторите команду)"
  pod install || {
    echo ""
    echo "CDN CocoaPods недоступен. Попробуйте:"
    echo "  pod install --no-repo-update"
    echo "или VPN / другую сеть, затем снова: pod install"
    exit 1
  }
fi

echo ""
echo "Готово. Откройте sadness-detector.xcworkspace (не .xcodeproj)."
