# 043 — Результат: CSV-экспорт mobile и пересборка 1.0.11

Дата: 2026-11-17.
Статус: **выполнено**.

## Что сделано

- В mobile PDF-экспорт заменён на CSV для отчётов «Вес» и «Упражнения»
  (у клиента и тренера): `PdfExportButton` → `CsvExportButton`, файл
  `pdf_export_button.dart` → `csv_export_button.dart`.
- CSV формируется на устройстве из существующих API отчётов:
  - вес: `Дата;Вес, кг;Жир, %`;
  - упражнения: `Упражнение;Записей;Первый вес, кг;Последний вес, кг`.
- Кодировка UTF-8 с BOM, разделитель `;`, экранирование `;`, кавычек и
  переводов строк; дата `dd.MM.yyyy`, веса — один знак после запятой.
- Файл `report_<вид>_<timestamp>.csv` пишется в temp и открывается через
  `OpenFilex` с MIME `text/csv`; при отсутствии сети используется офлайн-кэш
  GET-ответов.
- Из mobile удалён неиспользуемый `downloadPdf`; backend PDF-эндпоинты не
  менялись и остаются для web-admin.
- Версия mobile поднята до `1.0.11+13`.
- Пересобраны и подписаны APK и AAB с production `API_URL`; сборка включает
  удаление чатов, офлайн-режим и остальные изменения 042.
- README актуализирован: убраны чаты и `/socket.io/`, добавлены CSV, офлайн,
  реплика PostgreSQL и роли Redis, версия 1.0.11.

## Изменённые файлы

- Добавлено: `mobile/lib/features/progress/csv_export_button.dart`,
  `mobile/lib/features/progress/report_csv.dart`,
  `mobile/test/report_csv_test.dart`.
- Удалено: `mobile/lib/features/progress/pdf_export_button.dart`.
- Изменено: `mobile/lib/features/progress/progress_tab.dart`,
  `mobile/lib/features/client/client_reports_tab.dart`,
  `mobile/lib/features/progress/reports_api.dart`, `mobile/pubspec.yaml`,
  `README.md`, `docs/readme.md`.
- Новые документы: `docs/043_task_*`, `docs/043_plan_*`,
  `docs/043_tests_*`, `docs/043_result_*`.

## Артефакты

- `mobile/build/app/outputs/flutter-apk/app-release.apk` — 57.6 MiB
  (60.4 MB), SHA-1 `060ebf5d82948889b9a09ccaaf668fd2b457638c`.
- `mobile/build/app/outputs/bundle/release/app-release.aab` — 55.4 MiB
  (58.1 MB), SHA-1 `d199ba6902875eecd74af385c6ef87def3e5b604`.
- `versionName 1.0.11`, `versionCode 13`, applicationId
  `com.gymapp.gym_trainer`, подпись release-ключом.
- Рядом с APK обновлён `app-release.apk.sha1`.

## Тесты

См. `docs/043_tests_mobile-csv-export-rebuild.md`: analyze без замечаний,
30/30 тестов passed, APK/AAB собраны, версия и подпись проверены.

## Отклонения и ограничения

- CSV для упражнений использует поля сводки (`recordsCount`, первый и
  последний вес), а не построчные данные PDF (дата, план, факт, статус):
  выбран клиентский экспорт без изменений backend. При необходимости
  детального CSV потребуется отдельный эндпоинт.
- Кнопка быстрого экспорта по-прежнему выгружает текущую неделю; остальные
  периоды — через меню «Другой период».
- Открытие файла конкретным табличным приложением и офлайн-экспорт на
  реальном Android-устройстве не проверялись (нет устройства в окружении).
