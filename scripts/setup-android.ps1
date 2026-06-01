# Скачивание модели MediaPipe и подготовка Android-проекта (Windows)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$AssetsDir = Join-Path $Root "android\app\src\main\assets"
$ModelPath = Join-Path $AssetsDir "face_landmarker.task"

New-Item -ItemType Directory -Force -Path $AssetsDir | Out-Null

if (-not (Test-Path $ModelPath)) {
    Write-Host "Скачивание face_landmarker.task..."
    $url = "https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task"
    Invoke-WebRequest -Uri $url -OutFile $ModelPath
} else {
    Write-Host "Модель уже есть: $ModelPath"
}

Write-Host ""
Write-Host "Готово. Откройте папку android в Android Studio и выполните Sync + Run на устройстве."
