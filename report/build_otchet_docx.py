#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Сборка отчёта ДЗ ТММ в формате .docx (по структуре образца Полякова).
Запуск:
  pip install python-docx
  python generate_diagrams.py   # сначала рисунки
  python build_otchet_docx.py
"""

from __future__ import annotations

import shutil
from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.shared import Cm, Pt

REPORT_DIR = Path(__file__).resolve().parent
FIGURES = REPORT_DIR / "figures"
TEMPLATE = REPORT_DIR.parent.parent / "Поляков ИУ5-62Б ДЗ ТММ 26.docx"
OUT = REPORT_DIR.parent.parent / "ДЗ ТММ Highlight Remover.docx"

# ——— заполните перед сдачей ———
STUDENT = "________________"  # Фамилия И.О.
GROUP = "ИУ5-__Б"
CHECKER = "к.т.н., доц., Г.И. Афанасьев"


def delete_paragraph(paragraph) -> None:
    element = paragraph._element
    element.getparent().remove(element)
    paragraph._p = paragraph._element = None


def set_run_font(run, size=14, bold=False):
    run.font.name = "Times New Roman"
    run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    run.font.size = Pt(size)
    run.bold = bold


def add_para(doc, text, style="Normal", align=None, bold=False, size=14):
    p = doc.add_paragraph(style=style)
    if align is not None:
        p.alignment = align
    if text:
        r = p.add_run(text)
        set_run_font(r, size=size, bold=bold)
    return p


def add_heading(doc, text, level=1):
    style = "Heading 1" if level == 1 else "Heading 2"
    return add_para(doc, text, style=style, bold=True)


def add_bullet(doc, text):
    p = doc.add_paragraph(style="List Paragraph")
    r = p.add_run(text)
    set_run_font(r)
    return p


def add_figure(doc, image_path: Path, caption: str, width_cm: float = 15.0):
    if image_path.is_file():
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = p.add_run()
        run.add_picture(str(image_path), width=Cm(width_cm))
    else:
        add_para(
            doc,
            f"[Нет файла: {image_path.name}. Запустите: python generate_diagrams.py]",
            align=WD_ALIGN_PARAGRAPH.CENTER,
        )
    cap = add_para(doc, caption, align=WD_ALIGN_PARAGRAPH.CENTER, size=12)
    cap.paragraph_format.space_after = Pt(12)
    return cap


def add_screenshot_placeholder(doc, caption: str, note: str):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run(f"« {note} »")
    set_run_font(r, size=12)
    r.italic = True
    add_para(doc, caption, align=WD_ALIGN_PARAGRAPH.CENTER, size=12)


def add_table_3col(doc, headers, rows):
    table = doc.add_table(rows=1 + len(rows), cols=3)
    for style_name in ("Table Grid", "Normal Table", "Table Normal"):
        try:
            table.style = style_name
            break
        except KeyError:
            continue
    hdr = table.rows[0].cells
    for i, h in enumerate(headers):
        hdr[i].text = h
        for p in hdr[i].paragraphs:
            for r in p.runs:
                set_run_font(r, bold=True)
    for ri, row in enumerate(rows):
        cells = table.rows[ri + 1].cells
        for ci, val in enumerate(row):
            cells[ci].text = str(val)
            for p in cells[ci].paragraphs:
                for r in p.runs:
                    set_run_font(r)
    doc.add_paragraph()
    return table


def build_content(doc: Document) -> None:
    # —— СОДЕРЖАНИЕ ——
    add_heading(doc, "СОДЕРЖАНИЕ")
    toc = [
        "1. Задание\t3",
        "2. Введение\t4",
        "3. Конструкторская часть\t5",
        "3.1. Интернет-ссылки на прототипы\t5",
        "3.2. Функциональная модульная схема\t6",
        "3.3. Схема общего алгоритма\t7",
        "3.4. Описание алгоритмов ключевых модулей\t8",
        "3.5. Ключевые скриншоты\t10",
        "3.6. Нюансы реализации и ограничения алгоритма\t12",
        "3.7. Системные требования и инструкция по запуску\t14",
        "4. Исследовательская часть\t15",
        "5. Заключение\t17",
        "6. Библиографический список\t18",
    ]
    for line in toc:
        add_para(doc, line)

    # —— 1. ЗАДАНИЕ ——
    add_heading(doc, "1. ЗАДАНИЕ")
    add_para(
        doc,
        "Вариант: обнаружение и удаление засветов (световых зайчиков) на голове человека "
        "в кадрах видеопотока с видеокамеры в реальном масштабе времени.",
    )
    add_para(
        doc,
        "Платформы: Android (основная), iOS (прототип). Языки: Kotlin, Swift. "
        "Средства разработки: Android Studio, Xcode. "
        "Библиотеки: CameraX, MediaPipe Face Landmarker, OpenCV (inpaint, HSV), AVFoundation.",
    )

    # —— 2. ВВЕДЕНИЕ ——
    add_heading(doc, "2. ВВЕДЕНИЕ")
    add_para(
        doc,
        "При съёмке человека в помещении и на улице на коже лица, лбу и волосах часто "
        "возникают засветы — локальные переэкспонированные области («световые зайчики»), "
        "вызванные направленным источником света (лампа, окно, вспышка). Такие артефакты "
        "ухудшают качество видеопотока в приложениях видеосвязи, AR-фильтрах и системах "
        "биометрии [1].",
    )
    add_para(
        doc,
        "Современные мобильные SDK позволяют локализовать лицо на устройстве без передачи "
        "кадров на сервер. MediaPipe Face Landmarker предоставляет 468 ключевых точек лица "
        "в режиме live stream; OpenCV реализует классические методы сегментации по цвету "
        "и восстановления изображения inpaint [2, 3].",
    )
    add_para(
        doc,
        "В данной работе реализовано мобильное приложение Highlight Remover, которое "
        "захватывает видеопоток с фронтальной камеры, строит маску области лица и головы, "
        "обнаруживает пиксели-засветы по яркости и насыщенности в пространстве HSV и "
        "ослабляет их алгоритмом Telea inpaint со смешиванием с исходным кадром. "
        "Пользователь может включать и отключать обработку, просматривать контур области "
        "и статистику (число пикселей блика, доля площади лица).",
    )

    # —— 3. КОНСТРУКТОРСКАЯ ЧАСТЬ ——
    add_heading(doc, "3. КОНСТРУКТОРСКАЯ ЧАСТЬ")

    add_heading(doc, "3.1. Интернет-ссылки на прототипы", level=2)
    links = [
        "Google MediaPipe Face Landmarker — https://ai.google.dev/edge/mediapipe/solutions/vision/face_landmarker — "
        "детекция лица и landmarks на устройстве;",
        "OpenCV Photo.inpaint — https://docs.opencv.org/4.x/d7/d8b/group__photo__inherit.html — "
        "восстановление областей методом Telea;",
        "CameraX — https://developer.android.com/training/camerax — захват видео на Android;",
        "Apple AVFoundation — https://developer.apple.com/av-foundation/ — захват видео на iOS;",
        "Репозиторий-образец курса (другой вариант, MediaPipe) — каталог dz/dz.",
    ]
    for item in links:
        add_para(doc, item)
    add_para(
        doc,
        "Подход: комбинация нейросетевой локализации лица (MediaPipe) и классических "
        "методов CV (пороги HSV, морфология, inpaint TELEA) с мягким смешиванием результата "
        "для сохранения естественного вида кожи.",
    )
    add_para(doc, "Ссылка на проект: каталог highlight-remover/ в составе репозитория дипломного задания.")

    add_heading(doc, "3.2. Функциональная модульная схема", level=2)
    add_para(doc, "Приложение состоит из следующих модулей:")
    add_table_3col(
        doc,
        ("Модуль", "Класс / компонент", "Назначение"),
        [
            ("UI-слой", "MainActivity", "камера, кнопки, статус, ImageView"),
            ("Захват видео", "CameraX ImageAnalysis", "кадры 480×640, KEEP_ONLY_LATEST"),
            ("Детекция лица", "FaceLandmarkerHelper", "MediaPipe, 468 landmarks, live stream"),
            ("Область головы", "HeadRegionBuilder", "полигон лица + темя, исключение глаз"),
            ("Детекция бликов", "HighlightDetector", "HSV + яркость, OpenCV"),
            ("Удаление бликов", "HighlightInpainter", "inpaint TELEA, blend 0.52"),
            ("Пайплайн", "FrameProcessor", "масштаб, ROI, пропуск кадров"),
            ("Отладка", "HeadOverlayDrawer", "жёлтый контур области"),
        ],
    )
    add_figure(doc, FIGURES / "fig1_functional.png", "Рис. 1 — Функциональная схема приложения")

    add_heading(doc, "3.3. Схема общего алгоритма", level=2)
    steps = [
        "Запрос разрешения CAMERA; инициализация OpenCV и MediaPipe.",
        "Запуск CameraX ImageAnalysis (480×640, стратегия KEEP_ONLY_LATEST).",
        "Для каждого кадра: поворот и отзеркаливание (селфи).",
        "Каждый 3-й кадр — MediaPipe detectAsync; сохранение landmarks.",
        "Если лицо найдено и включено удаление: HeadRegionBuilder → HighlightDetector → HighlightInpainter в ROI.",
        "Смешивание результата inpaint с оригиналом (52% / 48%); вывод в ImageView и обновление статуса.",
        "Опционально: отрисовка контура области (правая кнопка).",
    ]
    for i, s in enumerate(steps, 1):
        add_para(doc, f"{i}. {s}")
    add_figure(doc, FIGURES / "fig2_algorithm.png", "Рис. 2 — Алгоритм обработки одного кадра")
    add_figure(doc, FIGURES / "fig3_highlight_principle.png", "Рис. 3 — Принцип: блик → маска → результат")

    add_heading(doc, "3.4. Описание алгоритмов ключевых модулей", level=2)

    add_para(doc, "3.4.1. Модуль MainActivity (видеопайплайн)", bold=True)
    add_para(
        doc,
        "Класс MainActivity координирует CameraX, FaceLandmarkerHelper и FrameProcessor. "
        "ImageAnalysis работает в фоновом потоке; для повышения FPS MediaPipe вызывается "
        "примерно на каждом 3-м кадре, inpaint — на каждом 2-м. Левая кнопка включает "
        "удаление засветов, правая — показ контура области лица.",
    )

    add_para(doc, "3.4.2. Модуль FaceLandmarkerHelper", bold=True)
    add_para(
        doc,
        "Загружается модель face_landmarker.task из assets. Режим LIVE_STREAM, numFaces = 1. "
        "Колбэк onResults передаёт landmarks в FrameProcessor для построения маски и исключения глаз.",
    )

    add_para(doc, "3.4.3. Модули HeadRegionBuilder, HighlightDetector, HighlightInpainter", bold=True)
    add_para(
        doc,
        "HeadRegionBuilder строит полигон по индексам face oval MediaPipe с расширением вверх "
        "(темя) и формирует круговую маску исключения глаз. HighlightDetector внутри маски лица "
        "выделяет пиксели с V > 208, S < 82 в HSV, применяет морфологическое закрытие. "
        "HighlightInpainter выполняет cv::inpaint (Telea, радиус 4.5) в ROI и addWeighted "
        "с коэффициентом 0.52 для компромисса между удалением блика и естественностью кожи.",
    )

    add_para(doc, "3.4.4. iOS-версия", bold=True)
    add_para(
        doc,
        "Аналогичная логика на Swift: CameraSessionManager, FaceLandmarkerService, "
        "FrameProcessor, HighlightInpainter. Сборка — Xcode, pod install, модель в Models/.",
    )

    add_figure(doc, FIGURES / "fig4_platforms.png", "Рис. 4 — Платформы Android и iOS")

    add_heading(doc, "3.5. Ключевые скриншоты", level=2)
    add_para(
        doc,
        "Ниже — макет интерфейса (fig5). Замените на реальные фотографии с телефона "
        "перед сдачей (Вставка → Рисунки → из файла).",
    )
    add_figure(doc, FIGURES / "fig5_ui_mockup.png", "Рис. 5 — Главный экран (макет; заменить скриншотом)", width_cm=8)

    add_screenshot_placeholder(
        doc,
        "Рис. 6 — Удаление засветов ВКЛ (виден блик на лбу/щеке)",
        "ВСТАВИТЬ СКРИНШОТ С ТЕЛЕФОНА",
    )
    add_screenshot_placeholder(
        doc,
        "Рис. 7 — Удаление засветов ВЫКЛ (исходный кадр)",
        "ВСТАВИТЬ СКРИНШОТ С ТЕЛЕФОНА",
    )
    add_screenshot_placeholder(
        doc,
        "Рис. 8 — Включён контур области лица (правая кнопка)",
        "ВСТАВИТЬ СКРИНШОТ С ТЕЛЕФОНА",
    )
    add_screenshot_placeholder(
        doc,
        "Рис. 9 — Статус «Засветы: N px (~X% лица)»",
        "ВСТАВИТЬ СКРИНШОТ С ТЕЛЕФОНА",
    )

    add_heading(doc, "3.6. Нюансы реализации и ограничения алгоритма", level=2)
    add_para(doc, "3.6.1. Используемые библиотеки", bold=True)
    add_bullet(doc, "androidx.camera:camera-* 1.3.4 — захват видео;")
    add_bullet(doc, "com.google.mediapipe:tasks-vision:0.10.14 — Face Landmarker;")
    add_bullet(doc, "org.opencv:opencv:4.9.0 — inpaint, морфология, HSV.")
    add_para(
        doc,
        "Производительность (ориентир): разрешение до 480 px по длинной стороне; "
        "8–15 FPS на среднем смартфоне (Redmi Note 8 Pro и аналоги).",
    )

    add_para(doc, "3.6.2. Ограничения", bold=True)
    add_bullet(doc, "При слабом освещении блики не детектируются;")
    add_bullet(doc, "Сильный блик восстанавливается частично (ограничение inpaint);")
    add_bullet(doc, "OpenCV на CPU без GPU-ускорения на части устройств даёт задержки;")
    add_bullet(doc, "Сборка iOS требует Mac.")

    add_heading(doc, "3.7. Системные требования и инструкция по запуску", level=2)
    add_para(doc, "Системные требования:")
    add_bullet(doc, "Android 7.0 (API 24) и выше; iOS 15.0+; фронтальная камера ≥ VGA;")
    add_bullet(doc, "Android Studio; модель face_landmarker.task в assets (~3.6 МБ);")
    add_bullet(doc, "Рекомендуется ≥ 2 ГБ свободной RAM на устройстве.")
    add_para(doc, "Инструкция по сборке Android:")
    steps_build = [
        "Открыть highlight-remover/android в Android Studio.",
        "Выполнить scripts/download-model.ps1 для загрузки face_landmarker.task.",
        "Gradle Sync → Run на устройстве.",
        "При пути с кириллицей в каталоге проекта: android.overridePathCheck=true в gradle.properties.",
    ]
    for s in steps_build:
        add_bullet(doc, s)
    add_para(doc, "Сборка iOS: см. highlight-remover/ios/README.md (Mac, pod install).")

    # —— 4. ИССЛЕДОВАТЕЛЬСКАЯ ЧАСТЬ ——
    add_heading(doc, "4. ИССЛЕДОВАТЕЛЬСКАЯ ЧАСТЬ")
    add_para(
        doc,
        "Исследование проводилось на смартфоне _________________ при направленном "
        "искусственном свете на лоб и щеку. Сравнивались режимы обработки вкл / выкл "
        "и отображение контура области.",
    )
    add_para(doc, "Таблица 1. Качественные результаты")
    add_table_3col(
        doc,
        ("Условие", "Без обработки", "С обработкой"),
        [
            ("Блик на лбу", "яркое пятно", "заметно приглушён"),
            ("Блик на щеке", "бликует", "ослаблен"),
            ("Глаза", "норма", "без смещения (маска исключения)"),
            ("Обычный свет", "без изменений", "почти без изменений"),
        ],
    )
    add_para(doc, "Таблица 2. Количественные показатели (заполнить по устройству)")
    add_table_3col(
        doc,
        ("Показатель", "Значение", "Примечание"),
        [
            ("Разрешение камеры", "480×640", ""),
            ("Средний FPS с обработкой", "___", "измерить на устройстве"),
            ("Пикселей блика (типично)", "___ px", ""),
            ("% площади лица с бликом", "___ %", "строка статуса в приложении"),
            ("Время обработки 1 кадра", "___ мс", ""),
        ],
    )
    add_screenshot_placeholder(
        doc,
        "Рис. 10 — Сравнение «до / после» удаления засвета",
        "ВСТАВИТЬ ПАРУ СКРИНШОТОВ",
    )
    add_para(
        doc,
        "При изменении угла источника света заметность блика и доля обработанных пикселей "
        "меняются; рекомендуется приложить 2–3 фото под разными углами освещения.",
    )

    # —— 5. ЗАКЛЮЧЕНИЕ ——
    add_heading(doc, "5. ЗАКЛЮЧЕНИЕ")
    conclusion = [
        "В ходе выполнения домашнего задания разработано мобильное приложение Highlight Remover "
        "для Android (и прототип для iOS), реализующее вариант: обнаружение и удаление засветов "
        "на голове/лице человека в видеопотоке в реальном времени.",
        "Достигнуто: захват видео (CameraX / AVFoundation); детекция лица MediaPipe Face Landmarker; "
        "построение маски области и детекция бликов OpenCV (HSV); восстановление inpaint TELEA "
        "со смешиванием; UI с переключением режимов и статистикой.",
        "Направления улучшения: GPU-делегат MediaPipe; ускорение OpenCV через JNI; "
        "лёгкая нейросеть end-to-end highlight removal; адаптивная настройка порогов под освещение.",
    ]
    for c in conclusion:
        add_para(doc, c)

    # —— 6. БИБЛИОГРАФИЯ ——
    add_heading(doc, "6. БИБЛИОГРАФИЧЕСКИЙ СПИСОК")
    refs = [
        "Bradski G., Kaehler A. Learning OpenCV 4. Computer Vision with the OpenCV Library. O'Reilly, 2020.",
        "Telea A. An Image Inpainting Technique Based on the Fast Marching Method // Journal of Graphics Tools. 2004.",
        "Google. MediaPipe Face Landmarker. URL: https://ai.google.dev/edge/mediapipe/solutions/vision/face_landmarker (дата обращения: __.__.2026).",
        "OpenCV Documentation: Photo Module, inpaint. URL: https://docs.opencv.org/4.x/d7/d8b/group__photo__inherit.html",
        "Android Developers. CameraX Overview. URL: https://developer.android.com/training/camerax",
        "Lienhart R. et al. MediaPipe: A Framework for Building Perception Pipelines // arXiv, 2019.",
        "Apple Inc. AVFoundation Programming Guide. URL: https://developer.apple.com/av-foundation/",
    ]
    for i, ref in enumerate(refs, 1):
        add_para(doc, f"{i}. {ref}")


def update_title_page(doc: Document) -> None:
    replacements = {
        "«Распознавание, идентификация и отслеживание людей в видеопотоке с видеокамеры с учетом возможного наличия медицинской маски на лице в реальном масштабе времени»": (
            "«Обнаружение и удаление засветов (световых зайчиков) на голове человека "
            "в кадрах видеопотока с видеокамеры в реальном масштабе времени»"
        ),
        "Студент группы ИУ5-62Б Л.С. Поляков": f"Студент группы {GROUP} {STUDENT}",
    }
    for para in doc.paragraphs[:35]:
        t = para.text
        for old, new in replacements.items():
            if old in t:
                para.clear()
                r = para.add_run(new)
                set_run_font(r)


def clear_body_from_content(doc: Document) -> None:
    start_idx = None
    for i, para in enumerate(doc.paragraphs):
        if para.text.strip() == "СОДЕРЖАНИЕ" and para.style.name == "Heading 1":
            start_idx = i
            break
    if start_idx is None:
        for i, para in enumerate(doc.paragraphs):
            if para.text.strip().startswith("1. ЗАДАНИЕ"):
                start_idx = i
                break
    if start_idx is None:
        start_idx = 35
    for para in list(doc.paragraphs[start_idx:]):
        delete_paragraph(para)
    for table in list(doc.tables):
        table._element.getparent().remove(table._element)


def main():
    if TEMPLATE.is_file():
        shutil.copy2(TEMPLATE, OUT)
        doc = Document(str(OUT))
        update_title_page(doc)
        clear_body_from_content(doc)
    else:
        doc = Document()
        add_para(doc, "Факультет «Информатика и системы управления»", align=WD_ALIGN_PARAGRAPH.CENTER)
        add_para(doc, "Кафедра «Системы обработки информации и управления»", align=WD_ALIGN_PARAGRAPH.CENTER)
        doc.add_paragraph()
        add_para(doc, "Отчет по ДЗ", align=WD_ALIGN_PARAGRAPH.CENTER, bold=True)
        add_para(
            doc,
            "«Обнаружение и удаление засветов (световых зайчиков) на голове человека "
            "в кадрах видеопотока с видеокамеры в реальном масштабе времени»",
            align=WD_ALIGN_PARAGRAPH.CENTER,
        )
        add_para(doc, "по дисциплине «Технология мультимедиа»", align=WD_ALIGN_PARAGRAPH.CENTER)
        doc.add_paragraph()
        add_para(doc, "Выполнил:")
        add_para(doc, f"Студент группы {GROUP} {STUDENT}")
        add_para(doc, "подпись, дата")
        doc.add_paragraph()
        add_para(doc, "Проверил:")
        add_para(doc, CHECKER)
        add_para(doc, "подпись, дата")
        doc.add_paragraph()
        add_para(doc, "2026 г.", align=WD_ALIGN_PARAGRAPH.CENTER)

    build_content(doc)
    doc.save(str(OUT))
    print("Готово:", OUT)


if __name__ == "__main__":
    main()
