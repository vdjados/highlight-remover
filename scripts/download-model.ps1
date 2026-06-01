$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$url = "https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task"

$paths = @(
    (Join-Path $Root "ios\highlight-remover\Models\face_landmarker.task"),
    (Join-Path $Root "android\app\src\main\assets\face_landmarker.task")
)

foreach ($path in $paths) {
    $dir = Split-Path $path -Parent
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    if (-not (Test-Path $path)) {
        Write-Host "Скачивание -> $path"
        Invoke-WebRequest -Uri $url -OutFile $path
    } else {
        Write-Host "Уже есть: $path"
    }
}

Write-Host "Модель face_landmarker.task загружена."
