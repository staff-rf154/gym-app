# 042 — План: удаление чатов, read-replicas, роли Redis, офлайн mobile

## Цель

Убрать чаты, не затронув уведомления, и повысить отказоустойчивость:
чтение отчётов с реплики PostgreSQL, раздельные Redis-подключения,
офлайн-работа мобильного приложения с фоновой синхронизацией.

## Шаги

### 1. Backend: удаление чатов

- [x] Удалить `backend/src/chats/` (модуль, контроллер, сервис, WS-шлюз,
      события, DTO, e2e).
- [x] Убрать `ChatsModule`, `IoAdapter`, WS-зависимости из `app.module.ts`,
      `main.ts`, `package.json`.
- [x] Убрать очистку чатов из `clients.service.ts` и `demo.service.ts`.
- [x] Удалить `Chat`, `Message`, `ChatType` и связи из `schema.prisma`.
- [x] Миграция: drop `Message`/`Chat`/`ChatType`, удалить уведомления
      `MESSAGE`/`CHAT`, пересоздать `NotificationType` без них.
- [x] Обновить `docs/er.md`, `docs/api.md`.

### 2. Web-admin: удаление чатов

- [x] Удалить страницу `src/pages/Chats/`, маршрут, пункт меню,
      быстрые действия, пункт «Чаты» в навигации.
- [x] Проверить сборку `npm run build`.

### 3. Mobile: удаление чатов

- [x] Удалить `lib/features/chats/` и зависимость `socket_io_client`.
- [x] Убрать входы в чаты из экранов клиента, тренера и уведомлений.
- [x] Обновить smoke-тесты.

### 4. PostgreSQL read-replica

- [x] Добавить `postgres-replica` в `docker-compose.yml` и параметры
      репликации в `postgresql.conf`/`pg_hba.conf`; скрипт инициализации.
- [x] Добавить `PrismaReadService` (отдельный клиент, fallback на primary).
- [x] Перевести чтение отчётов, PDF и дашборда на реплику.
- [x] Добавить кэш агрегатов дашборда; проверить инвалидацию отчётов.
- [x] Расширить `/health` статусом реплики.

### 5. Redis по ролям

- [x] Разделить подключения: cache (DB 0), queue (DB 1), throttler (DB 2).
- [x] Поддержать `REDIS_CACHE_URL`, `REDIS_QUEUE_URL`,
      `REDIS_THROTTLER_URL` (иначе `REDIS_URL` + номер БД).
- [x] Перевести `RedisService`, `SyncQueueService`,
      `RedisThrottlerStorage` на свои подключения.
- [x] Обновить `.env.example` и docker-compose.

### 6. Mobile offline

- [x] Добавить локальное хранилище (`sqflite` + `path`) и сетевой монитор
      (`connectivity_plus`).
- [x] Dio-перехватчик: кэш GET, очередь изменений при отсутствии сети.
- [x] Фоновая синхронизация (`workmanager`) с дренажом очереди и
      обновлением кэша.
- [x] UI: баннер офлайна и счётчик отложенных изменений.
- [x] Применить к ключевым операциям: результаты/старт/финиш тренировки,
      вес, питание, шаблоны.

### 7. Документация, тесты, проверки

- [x] e2e: отсутствие `/chats`, уведомления без чатов, чтение отчётов
      при недоступной реплике, раздельные Redis-ключи.
- [x] `backend`: build + e2e; `web-admin`: build + lint;
      `mobile`: `flutter analyze` + `flutter test`.
- [x] `docs/042_tests_*.md`, `docs/042_result_*.md`, `docs/readme.md`.

## Риски и решения

- **Удаление enum-значений**: PostgreSQL не удаляет значения enum —
  пересоздаём тип; уведомления `MESSAGE`/`CHAT` удаляем (чатов больше нет).
- **Реплика недоступна**: `PrismaReadService` повторяет запрос на primary.
- **Отставание реплики**: агрегаты отчётов кэшируются на 60 секунд,
  после изменений кэш инвалидируется.
- **Офлайн-очередь**: повторные изменения идемпотентны по `PUT`/`PATCH`;
  для `POST` храним клиентский idempotency-ключ.
- **Фоновая синхронизация**: WorkManager на Android; при отсутствии
  разрешений используется синхронизация при старте/возврате в приложение.
