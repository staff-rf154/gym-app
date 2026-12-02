# 043 — План: CSV-экспорт в mobile и пересборка

## Цель

Заменить PDF-экспорт в мобильном приложении на CSV, который открывается как
таблица, и пересобрать APK/AAB с учётом удаления чатов, офлайн-режима и
последних изменений.

## Шаги

- [x] Переименовать `pdf_export_button.dart` → `csv_export_button.dart`,
      класс → `CsvExportButton`; иконка/подписи CSV.
- [x] Добавить построение CSV для веса и упражнений: BOM, `;`, экранирование,
      даты и числа; файл `.csv` в temp + `OpenFilex`.
- [x] Удалить `downloadPdf` из `reports_api.dart`; обновить импорты и подписи
      в `progress_tab.dart` и `client_reports_tab.dart`.
- [x] Добавить unit-тесты CSV (заголовки, BOM, экранирование, пустые значения).
- [x] Поднять версию в `pubspec.yaml` до `1.0.11+13`.
- [x] `flutter analyze`, `flutter test`.
- [x] Собрать `flutter build apk --release` и
      `flutter build appbundle --release` с production `API_URL`.
- [x] Обновить `docs/readme.md`, `README.md`, `docs/043_tests_*.md`,
      `docs/043_result_*.md`.

## Критерии готовности

- CSV открывается таблицей, данные совпадают с отчётом.
- Офлайн: экспорт использует кэшированные GET-данные, при их отсутствии
  показывает ошибку.
- Сборки APK/AAB успешны, версия `1.0.11 (13)`.
