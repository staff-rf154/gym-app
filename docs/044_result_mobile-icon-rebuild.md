# 044 — Результат: замена иконки mobile и пересборка

Дата: 2026-11-18
Статус: выполнено

## Что сделано

- `img/7986005.png` (512×512, RGBA) отмасштабирован в launcher-иконки:
  - legacy `ic_launcher.png` 48/72/96/144/192 px во всех `mipmap-*`;
  - adaptive `ic_launcher_foreground.png` и `ic_launcher_background.png`
    (108/162/216/324/432 px), `mipmap-anydpi-v26/ic_launcher.xml`.
- Фон adaptive-иконки — вертикальный градиент из исходника (горизонтально
  постоянный), без искажений и белых полос; foreground — исходник в полный
  размер, белый логотип попадает в safe zone.
- Установлен `python3-pil` для ресайза PNG.
- `flutter clean`, `flutter pub get`, `flutter analyze`, `flutter test`,
  release APK и AAB с `API_URL=https://demogym.staff-rf.ru:3000`.
- Версия не менялась: `1.0.11+13`.

## Артефакты

- `mobile/build/app/outputs/flutter-apk/app-release.apk` — 60 539 262 B,
  SHA-256 `499ef6302f280a0ef71fd2af5e093a22b2ab39a66b0824e14d0a8e0cef484f41`.
- `mobile/build/app/outputs/bundle/release/app-release.aab` — 58 244 247 B,
  SHA-256 `c9b1efd0ace2c0e17367626688e22ba89302a8fa8da74360a22070e5197a7dd5`.

## Проверки

- Версия: `versionCode=13`, `versionName=1.0.11`, `targetSdk=36`.
- В APK: ресурсы `@mipmap/ic_launcher` заменены; пиксельное сравнение
  сгенерированных PNG с файлами в APK — расхождение `0.0`.
- `mipmap-anydpi-v26/BW.xml` — `adaptive-icon` с background/foreground.
- Подпись APK и AAB: `upload`, SHA-256
  `92:7B:3E:90:86:80:C9:76:93:F9:97:42:9D:72:45:79:E2:BE:26:92:B4:2C:48:62:1E:34:65:F7:92:17:5E:0A`.
- В `libapp.so` присутствует `https://demogym.staff-rf.ru:3000`.

## Изменённые файлы

- `mobile/android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`
- `mobile/android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher_foreground.png`
- `mobile/android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher_background.png`
- `mobile/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`
- `docs/044_task_mobile-icon-rebuild.md`
- `docs/044_plan_mobile-icon-rebuild.md`
- `docs/044_tests_mobile-icon-rebuild.md`
- `docs/044_result_mobile-icon-rebuild.md`
- `docs/readme.md`

Код приложения и `pubspec.yaml` не изменялись.

## Отклонения от плана

- При генерации adaptive-фона первая версия использовала центральную колонку
  исходника, из-за чего белые детали логотипа дали горизонтальные полосы.
  Фон перегенерирован по цвету у края круга; foreground увеличен до полного
  canvas, чтобы градиент совпадал без видимого шва.

## Ссылки

- Тесты: `docs/044_tests_mobile-icon-rebuild.md`
- Изменения функционала: `docs/readme.md`
- Предыдущая сборка: `docs/043_result_mobile-csv-export-rebuild.md`
