#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Генерация рисунков для отчёта ДЗ ТММ (Highlight Remover).
Запуск:
  pip install matplotlib
  python generate_diagrams.py

Файлы сохраняются в папку report/figures/
"""

from pathlib import Path
import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

OUT = Path(__file__).resolve().parent / "figures"
OUT.mkdir(parents=True, exist_ok=True)

plt.rcParams["font.family"] = "DejaVu Sans"
plt.rcParams["font.size"] = 10


def box(ax, x, y, w, h, text, fc="#E3F2FD", ec="#1565C0", fontsize=9):
    p = FancyBboxPatch(
        (x, y), w, h,
        boxstyle="round,pad=0.02,rounding_size=0.08",
        facecolor=fc, edgecolor=ec, linewidth=1.5,
    )
    ax.add_patch(p)
    ax.text(x + w / 2, y + h / 2, text, ha="center", va="center", fontsize=fontsize, wrap=True)


def arrow(ax, x1, y1, x2, y2):
    ax.add_patch(FancyArrowPatch(
        (x1, y1), (x2, y2),
        arrowstyle="-|>", mutation_scale=12, color="#424242", linewidth=1.2,
    ))


def fig1_functional():
    """Рис. 1 — Функциональная схема (аналог п. 3.2 образца)."""
    fig, ax = plt.subplots(figsize=(12, 7))
    ax.set_xlim(0, 12)
    ax.set_ylim(0, 7)
    ax.axis("off")
    ax.set_title("Рис. 1 — Функциональная схема приложения Highlight Remover", fontsize=12, pad=12)

    box(ax, 4.5, 6.0, 3, 0.7, "Пользователь / камера", "#FFF9C4", "#F9A825")
    box(ax, 0.3, 4.5, 2.4, 1.0, "MainActivity\n(CameraX, UI)", "#E8F5E9", "#2E7D32")
    box(ax, 3.2, 4.5, 2.6, 1.0, "FaceLandmarkerHelper\n(MediaPipe)", "#F3E5F5", "#6A1B9A")
    box(ax, 6.5, 4.5, 2.5, 1.0, "HeadRegionBuilder\n(маска лица)", "#FFF3E0", "#E65100")
    box(ax, 9.5, 4.5, 2.2, 1.0, "HighlightDetector\n(OpenCV)", "#FFEBEE", "#C62828")
    box(ax, 3.0, 2.5, 3.0, 1.0, "FrameProcessor\n(масштаб, ROI)", "#E0F7FA", "#00695C")
    box(ax, 6.8, 2.5, 2.8, 1.0, "HighlightInpainter\n(OpenCV TELEA)", "#FCE4EC", "#AD1457")
    box(ax, 3.5, 0.8, 3.5, 1.0, "ImageView — кадр\n+ статус + кнопки", "#ECEFF1", "#37474F")
    box(ax, 9.0, 0.8, 2.5, 0.9, "HeadOverlayDrawer\n(контур области)", "#FFF8E1", "#FF8F00")

    arrow(ax, 6, 6.0, 1.5, 5.5)
    arrow(ax, 6, 6.0, 4.5, 5.5)
    arrow(ax, 6, 6.0, 7.7, 5.5)
    arrow(ax, 7.7, 4.5, 10.6, 4.5)
    arrow(ax, 4.5, 4.5, 4.5, 3.5)
    arrow(ax, 10.6, 4.5, 8.2, 3.5)
    arrow(ax, 4.5, 2.5, 5.2, 1.8)
    arrow(ax, 8.2, 2.5, 5.2, 1.8)
    arrow(ax, 10.2, 0.8, 6.2, 1.8)

    fig.tight_layout()
    fig.savefig(OUT / "fig1_functional.png", dpi=200, bbox_inches="tight")
    plt.close(fig)
    print("OK:", OUT / "fig1_functional.png")


def fig2_algorithm():
    """Рис. 2 — Блок-схема алгоритма обработки кадра."""
    fig, ax = plt.subplots(figsize=(9, 11))
    ax.set_xlim(0, 9)
    ax.set_ylim(0, 11)
    ax.axis("off")
    ax.set_title("Рис. 2 — Алгоритм обработки видеокадра", fontsize=12, pad=10)

    steps = [
        (4.2, 10.0, "Старт / кадр с CameraX"),
        (3.2, 8.8, "Поворот + зеркало\n(фронтальная камера)"),
        (2.8, 7.5, "MediaPipe Face Landmarker\n(live stream, 468 точек)"),
        (2.5, 6.1, "Лицо найдено?"),
        (2.2, 4.7, "Построение маски лица\n(face oval + темя)"),
        (2.0, 3.3, "Детекция засветов\n(HSV + яркость)"),
        (1.8, 1.9, "Исключить область глаз"),
        (1.5, 0.5, "Inpaint TELEA + смешивание 52%\n→ вывод на экран"),
    ]
    w, h = 4.6, 0.85
    for i, (x, y, t) in enumerate(steps):
        fc = "#FFCDD2" if "?" in t else "#E3F2FD"
        box(ax, x, y, w, h, t, fc, "#1565C0", 8)

    for i in range(len(steps) - 1):
        arrow(ax, 4.5, steps[i][1], 4.5, steps[i + 1][1] + h)

    # ветка «нет»
    box(ax, 0.3, 5.5, 1.8, 0.7, "Нет", "#FFF9C4", "#F57F17")
    arrow(ax, 3.2, 6.4, 2.1, 5.9)
    box(ax, 0.1, 4.0, 2.2, 0.8, "Показать\nисходный кадр", "#E8F5E9", "#388E3C")
    arrow(ax, 2.1, 5.5, 1.2, 4.8)

    fig.tight_layout()
    fig.savefig(OUT / "fig2_algorithm.png", dpi=200, bbox_inches="tight")
    plt.close(fig)
    print("OK:", OUT / "fig2_algorithm.png")


def fig3_highlight_detection():
    """Рис. 3 — Схема детекции засвета внутри маски лица."""
    fig, axes = plt.subplots(1, 3, figsize=(12, 4))
    titles = [
        "Исходный фрагмент\n(лоб / щека)",
        "Маска лица +\nблик (белый)",
        "После inpaint\n+ blend 52%",
    ]
    for ax, title in zip(axes, titles):
        ax.set_xlim(0, 10)
        ax.set_ylim(0, 10)
        ax.set_aspect("equal")
        ax.axis("off")
        ax.set_title(title, fontsize=10)

        # лицо-овал
        face = mpatches.Ellipse((5, 5), 7, 9, fill=False, ec="#1565C0", lw=2)
        ax.add_patch(face)
        if ax == axes[0]:
            ax.add_patch(mpatches.Circle((4, 6.5), 0.9, fc="#FFECB3", ec="none"))  # блик
            ax.text(5, 2, "кожа", ha="center", fontsize=8, color="#5D4037")
        if ax == axes[1]:
            ax.add_patch(mpatches.Circle((4, 6.5), 0.9, fc="#FF1744", ec="#B71C1C", lw=2, alpha=0.7))
            ax.text(4, 6.5, "mask", ha="center", fontsize=7, color="white")
        if ax == axes[2]:
            ax.add_patch(mpatches.Circle((4, 6.5), 0.9, fc="#D7CCC8", ec="none", alpha=0.9))

    fig.suptitle("Рис. 3 — Принцип удаления засвета (схематично)", fontsize=12, y=1.02)
    fig.tight_layout()
    fig.savefig(OUT / "fig3_highlight_principle.png", dpi=200, bbox_inches="tight")
    plt.close(fig)
    print("OK:", OUT / "fig3_highlight_principle.png")


def fig4_architecture():
    """Рис. 4 — Платформы Android / iOS."""
    fig, ax = plt.subplots(figsize=(11, 5))
    ax.set_xlim(0, 11)
    ax.set_ylim(0, 5)
    ax.axis("off")
    ax.set_title("Рис. 4 — Реализация на Android и iOS", fontsize=12)

    box(ax, 0.5, 2.8, 4.5, 1.8, "Android\nKotlin · CameraX\nMediaPipe Tasks · OpenCV", "#E8F5E9", "#2E7D32", 10)
    box(ax, 6, 2.8, 4.5, 1.8, "iOS\nSwift · AVFoundation\nMediaPipe Tasks · CoreImage", "#E3F2FD", "#1565C0", 10)
    box(ax, 2.5, 0.5, 6, 1.5, "Общий алгоритм:\nlandmarks → маска лица → детекция блика → inpaint", "#FFF9C4", "#F9A825", 10)

    arrow(ax, 3, 2.8, 5, 2.0)
    arrow(ax, 8, 2.8, 6, 2.0)

    fig.tight_layout()
    fig.savefig(OUT / "fig4_platforms.png", dpi=200, bbox_inches="tight")
    plt.close(fig)
    print("OK:", OUT / "fig4_platforms.png")


def fig5_ui_mockup():
    """Рис. 5 — Макет экрана (вставьте вместо него скриншот с телефона)."""
    fig, ax = plt.subplots(figsize=(4, 7))
    ax.set_xlim(0, 4)
    ax.set_ylim(0, 7)
    ax.axis("off")
    ax.set_title("Рис. 5 — Экран приложения\n(замените скриншотом)", fontsize=10)

    phone = FancyBboxPatch((0.3, 0.2), 3.4, 6.6, boxstyle="round,pad=0.02", fc="#212121", ec="#9E9E9E", lw=2)
    ax.add_patch(phone)
    screen = FancyBboxPatch((0.5, 0.5), 3.0, 5.8, boxstyle="round,pad=0.01", fc="#37474F", ec="none")
    ax.add_patch(screen)
    ax.text(2, 6.0, "Highlight Remover", ha="center", color="white", fontsize=9)
    ax.text(2, 5.5, "Засветы: N px (~X% лица)", ha="center", color="#B0BEC5", fontsize=7)
    ax.add_patch(mpatches.Ellipse((2, 3.5), 1.6, 2.2, fc="#90A4AE", ec="white", lw=1))
    ax.text(0.9, 0.9, "ON", color="white", fontsize=8)
    ax.text(2.8, 0.9, "ROI", color="white", fontsize=8)

    fig.savefig(OUT / "fig5_ui_mockup.png", dpi=150, bbox_inches="tight")
    plt.close(fig)
    print("OK:", OUT / "fig5_ui_mockup.png (заглушка — лучше вставить фото с телефона)")


if __name__ == "__main__":
    fig1_functional()
    fig2_algorithm()
    fig3_highlight_detection()
    fig4_architecture()
    fig5_ui_mockup()
    print("\nГотово. Вставьте PNG из папки figures/ в Word.")
