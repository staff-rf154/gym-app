# 044 — Тесты: замена иконки mobile и пересборка

Дата: 2026-11-18
Среда: Flutter 3.47.9 (stable), JDK 17, Android build-tools 36.0.0,
python3-pil (установлен в рамках задания).

## Команды и результаты

| № | Команда | Результат | Время |
| --- | --- | --- | --- |
| 1 | `python3 /tmp/mk_icons.py` / `mk_icons2.py` | сгенерированы 5 legacy, 5 foreground, 5 background PNG | < 1 с |
| 2 | `flutter clean && flutter pub get` | зависимости восстановлены | ~10 с |
| 3 | `flutter analyze` | `No issues found!` | 2.9 с |
| 4 | `flutter test` | 30 passed, 0 failed | ~9 с |
| 5 | `flutter build apk --release --dart-define=API_URL=https://demogym.staff-rf.ru:3000` | APK 60.5 MB | 36.5 с (после первой сборки) |
| 6 | `flutter build appbundle --release --dart-define=API_URL=https://demogym.staff-rf.ru:3000` | AAB 58.2 MB | 9.6 с |
| 7 | `aapt2 dump badging app-release.apk` | `versionCode=13`, `versionName=1.0.11`, `targetSdk=36` | < 1 с |
| 8 | `aapt2 dump xmltree --file res/BW.xml` | `adaptive-icon` → background + foreground | < 1 с |
| 9 | пиксельное сравнение иконок в APK с файлами `res/` | расхождение `0.0` для legacy 48/192, foreground/background 432 | < 1 с |
| 10 | `strings lib/arm64-v8a/libapp.so` | присутствует `https://demogym.staff-rf.ru:3000` | < 1 с |
| 11 | `apksigner verify --print-certs` | SHA-256 `92:7B:3E:...:5E:0A` (`upload`) | < 1 с |
| 12 | `keytool -printcert -jarfile app-release.aab` | тот же сертификат `92:7B:3E:...:5E:0A` | < 1 с |
| 13 | `jarsigner -verify app-release.aab` | `jar verified.` | < 1 с |

## Иконки

- Легаси: `mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher.png` — 48/72/96/144/192 px.
- Adaptive: `mipmap-*/ic_launcher_foreground.png` (108/162/216/324/432 px,
  исходник в полный размер), `mipmap-*/ic_launcher_background.png`
  (вертикальный градиент исходника без логотипа),
  `mipmap-anydpi-v26/ic_launcher.xml`.
- Логотип (белые пиксели, bbox 108–403 × 133–378) укладывается в safe zone
  adaptive-иконки (66dp), под маской не обрезается.

## Артефакты

| Файл | Размер | SHA-256 |
| --- | --- | --- |
| `mobile/build/app/outputs/flutter-apk/app-release.apk` | 60 539 262 B (57.7 MiB) | `499ef6302f280a0ef71fd2af5e093a22b2ab39a66b0824e14d0a8e0cef484f41` |
| `mobile/build/app/outputs/bundle/release/app-release.aab` | 58 244 247 B (55.5 MiB) | `c9b1efd0ace2c0e17367626688e22ba89302a8fa8da74360a22070e5197a7dd5` |

## Предупреждения

- Запуск Flutter от root — предупреждение окружения, сборку не блокирует.
- `jarsigner` предупреждает о подписанных entry в `JarFile`, exit 0.

## Итог

- passed: 30 mobile tests + analyze + APK/AAB + проверки иконки и подписи
- failed: 0
- skipped: 0
