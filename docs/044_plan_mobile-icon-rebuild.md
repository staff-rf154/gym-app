# 044 — План: замена иконки mobile и пересборка

## Цель

Собрать release APK/AAB с новой launcher-иконкой из `img/7986005.png`
без изменения версии.

## Шаги

1. [ ] Установить `python3-pil` для ресайза PNG.
2. [ ] Сгенерировать `ic_launcher.png` (48/72/96/144/192) во всех
   `mobile/android/app/src/main/res/mipmap-*`.
3. [ ] Добавить adaptive-иконку `mipmap-anydpi-v26/ic_launcher.xml`
   (background + foreground из того же изображения).
4. [ ] `flutter clean`, `flutter pub get`, `flutter analyze`.
5. [ ] `flutter build apk --release --dart-define=API_URL=https://demogym.staff-rf.ru:3000`.
6. [ ] `flutter build appbundle --release --dart-define=API_URL=https://demogym.staff-rf.ru:3000`.
7. [ ] Проверить версию, иконку в APK, адрес API и подпись.
8. [ ] Зафиксировать `044_tests_*`, `044_result_*` и `docs/readme.md`.

## Критерии готовности

- Во всех mipmap и в adaptive-иконке новое изображение `img/7986005.png`.
- APK и AAB собраны и подписаны release-ключом `upload`.
- Версия `1.0.11+13`, в сборке `https://demogym.staff-rf.ru:3000`.
- Результаты зафиксированы в docs.
