# 043 — Тесты: CSV-экспорт mobile и пересборка 1.0.11

Дата: 2026-11-17.

## Анализатор и тесты

```bash
cd mobile
flutter analyze
flutter test
```

Результат:

- `flutter analyze` — `No issues found!`
- `flutter test` — `+30: All tests passed!` (включая 3 новых теста CSV)
- После добавления MIME-типа `text/csv` повторно:
  - `flutter analyze` — без замечаний;
  - `flutter test test/report_csv_test.dart` — 3/3 passed.

Проверки CSV:

- BOM в начале файла;
- заголовки `Дата;Вес, кг;Жир, %` и
  `Упражнение;Записей;Первый вес, кг;Последний вес, кг`;
- разделитель `;`, формат даты `dd.MM.yyyy`, числа с одним знаком;
- экранирование `;`, кавычек и переводов строк;
- пустой отчёт содержит только заголовки.

## Сборка

```bash
cd mobile
flutter build apk --release \
  --dart-define=API_URL=https://demogym.staff-rf.ru:3000
flutter build appbundle --release \
  --dart-define=API_URL=https://demogym.staff-rf.ru:3000
```

Результат:

```
✓ Built build/app/outputs/flutter-apk/app-release.apk (60.4MB)
✓ Built build/app/outputs/bundle/release/app-release.aab (58.1MB)
```

Проверка APK:

```bash
aapt dump badging build/app/outputs/flutter-apk/app-release.apk | head -1
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

```
package: name='com.gymapp.gym_trainer' versionCode='13' versionName='1.0.11'
Signer #1 certificate DN: CN=a.ivanov, OU=IT, O=staff-rf, L=nso, ST=nsk, C=rf
Signer #1 certificate SHA-256 digest: 927b3e908680c97693f997429d724579e2be2692b42c48621e3465f792175e0a
```

Контрольные суммы:

```
SHA-1  APK 060ebf5d82948889b9a09ccaaf668fd2b457638c
SHA-1  AAB d199ba6902875eecd74af385c6ef87def3e5b604
SHA-256 APK 03d416da732a3d9f5c9ee3db01abbd7529405d121dd06a440a8dc3550efdbedc
SHA-256 AAB f33c61621782aa24457dc79361d1230637519eca3ab4c7bcb2b15ae14dfe2908
```

Предупреждение Gradle о Kotlin Gradle Plugin у `firebase_core` и
`workmanager_android` — не ошибка, сборка завершена успешно.

## Ограничения

- Открытие CSV конкретным приложением-таблицей проверено только через
  MIME-тип `text/csv`; на устройстве выбор приложения зависит от
  установленных программ.
- Реальный офлайн-экспорт на Android-устройстве не проверялся: логика
  использует тот же офлайн-кэш GET, что и экраны отчётов.
