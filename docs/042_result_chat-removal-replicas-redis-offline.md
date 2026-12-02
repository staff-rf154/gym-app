# 042 — Результат: удаление чатов, read-replica, роли Redis, офлайн mobile

Дата: 2026-11-17.
Статус: **выполнено** (кроме проверки реального офлайн-режима на Android-устройстве
— см. «Ограничения и отклонения»).

## Что сделано

### 1. Чаты удалены полностью

- Backend: удалён `src/chats/` (модуль, контроллер, сервис, WS-шлюз `/chat`,
  события, DTO и 3 e2e); убраны `ChatsModule`, `IoAdapter` и WS-зависимости
  (`@nestjs/websockets`, `@nestjs/platform-socket.io`, `socket.io`,
  `socket.io-client`).
- БД: удалены модели `Chat`, `Message`, enum `ChatType` и связи в
  `User`/`Client`/`Trainer`. Миграция `20261117120000_remove_chats` удаляет
  данные чатов и уведомления `MESSAGE`/`CHAT` с получателями, пересоздаёт
  `NotificationType` (`SYSTEM`, `WORKOUT`, `NUTRITION`).
- Mobile: удалён `lib/features/chats/`, зависимость `socket_io_client`, входы
  в чаты из списка клиентов, карточки клиента, домашнего экрана клиента и
  фильтров уведомлений; обновлён smoke-тест.
- Web-admin: удалена страница `Chats`, маршрут, пункты меню и быстрых действий,
  прокси `/socket.io/` в nginx.
- Уведомления и их получатели работают без чатов.

### 2. PostgreSQL read-replica и кэш агрегатов

- `docker-compose.yml`: сервис `postgres-replica` (streaming replication,
  `127.0.0.1:5433`, том `pgreplica`, healthcheck).
- `postgres-config`: `init-replica.sh`, `wal_level=replica`,
  `max_wal_senders`, `wal_keep_size`, `hot_standby`, правило `pg_hba` для
  роли `replicator`.
- `PrismaReadService`: отдельный клиент реплики; при недоступности повторяет
  запрос на primary (connection-ошибки Prisma/сети).
- На реплику переведены отчёты, PDF и дашборд; кэш отчётов сохранён,
  добавлен кэш дашборда на 30 с. Инвалидация отчётов/дашборда дополнена
  изменениями веса.
- `/health` отдаёт `replica.configured/connected`.

### 3. Redis по ролям

- `RedisService` — cache (DB 0), `SyncQueueService` — queue (DB 1),
  `RedisThrottlerStorage` — throttler (DB 2).
- Поддержаны `REDIS_CACHE_URL`/`REDIS_QUEUE_URL`/`REDIS_THROTTLER_URL`
  (приоритет) и `REDIS_CACHE_DB`/`REDIS_QUEUE_DB`/`REDIS_THROTTLER_DB`.
- Ключи очереди и throttler изолированы; префикс ключей мемоизирован, чтобы
  все роли в процессе использовали один `REDIS_KEY_PREFIX`.

### 4. Офлайн-режим mobile

- `sqflite`-хранилище: кэш GET-ответов (до 7 дней) и очередь отложенных
  изменений.
- `OfflineInterceptor`: кэширование GET, постановка мутаций в очередь при
  отсутствии сети, очистка кэша после успешных изменений.
- `OfflineSyncService` + WorkManager (периодическая задача 15 минут,
  constraint «есть сеть») и синхронизация при появлении сети/старте.
- Очередь применяется к результатам тренировки (клиент/тренер), весу и
  отметке уведомлений прочитанными.
- UI: баннер офлайна, счётчик отложенных изменений, кнопка «Повторить».
- Очередь и кэш очищаются при выходе из аккаунта.

## Изменённые файлы

### Backend

- Удалено: `backend/src/chats/*` (11 файлов).
- Добавлено: `backend/src/prisma/prisma-read.service.ts`,
  `backend/src/redis/redis-connection.ts`,
  `backend/prisma/migrations/20261117120000_remove_chats/migration.sql`,
  e2e `backend/src/health/chats-removed.e2e-spec.ts`,
  `backend/src/prisma/prisma-read.e2e-spec.ts`,
  `backend/src/redis/redis-roles.e2e-spec.ts`.
- Изменено: `app.module.ts`, `main.ts`, `clients/clients.service.ts`,
  `demo/demo.service.ts`, `dashboard/dashboard.service.ts`,
  `reports/reports.service.ts`, `reports/reports-pdf.service.ts`,
  `health/health.controller.ts`, `prisma/prisma.module.ts`,
  `queue/sync-queue.service.ts`, `redis/redis.service.ts`,
  `redis/redis-throttler.storage.ts`, `redis/cache-invalidation.interceptor.ts`,
  `redis/redis.e2e-spec.ts`, `prisma/schema.prisma`, `package.json`,
  `pnpm-lock.yaml`.

### Инфраструктура

- `docker-compose.yml`, `postgres-config/postgresql.conf`,
  `postgres-config/pg_hba.conf`, `postgres-config/init-replica.sh`,
  `.env.example`.

### Mobile

- Удалено: `mobile/lib/features/chats/*` (5 файлов).
- Добавлено: `mobile/lib/core/offline/offline_store.dart`,
  `offline_interceptor.dart`, `offline_sync.dart`, `offline_controller.dart`,
  `offline_providers.dart`, `offline_banner.dart`,
  `mobile/test/offline_test.dart`.
- Изменено: `main.dart`, `app.dart`, `core/api/dio_client.dart`,
  `core/api/api_error.dart`, `features/client/client_home_screen.dart`,
  `client_workouts_api.dart`, `clients/client_card_screen.dart`,
  `clients/clients_screen.dart`, `notifications/notification_api.dart`,
  `notifications/notifications_screen.dart`, `weights/weights_api.dart`,
  `workouts/workouts_api.dart`, `pubspec.yaml`, `pubspec.lock`,
  `test/ui_smoke_test.dart`.

### Web-admin

- Удалено: `web-admin/src/pages/Chats/index.tsx`.
- Изменено: `src/router.tsx`, `src/layouts/MainLayout.tsx`,
  `src/components/QuickActions.tsx`, `nginx.conf`.

### Документация

- Новые: `docs/042_task_*`, `docs/042_plan_*`, `docs/042_tests_*`,
  `docs/042_result_*`.
- Обновлены: `docs/readme.md` (запись 042), `docs/er.md` (модель без чатов),
  `docs/api.md` (удалены `/chats` и DTO чатов).

## Тесты

См. `docs/042_tests_chat-removal-replicas-redis-offline.md`:
backend e2e 25/25 passed, `npm run build` успешно; web-admin build успешно,
lint без ошибок; mobile analyze без замечаний, 27/27 тестов passed;
health подтверждает подключение реплики.

## Ограничения и отклонения

- **Реальный офлайн на Android не проверен**: в окружении нет
  устройства/эмулятора; проверены компиляция, анализатор и тесты. Работу
  WorkManager и поведение сети нужно подтвердить на устройстве.
- **Идемпотентность POST**: запросы старта/финиша тренировки ставятся в
  офлайн-очередь без серверного idempotency-ключа. При потере ответа
  возможен повторный POST; конфликтующие 4xx при синхронизации считаются
  постоянной ошибкой и удаляются из очереди. Для PUT/PATCH повтор безопасен.
- **Кэш GET при выходе**: очищается вместе с очередью, чтобы данные прошлого
  пользователя не показывались новому.
- **E2E требуют `ENABLE_SYNC_QUEUE=false`**: иначе фоновый воркер очереди
  задерживает запросы и тесты падают по таймауту.
- **Миграция необратима для уведомлений**: уведомления `MESSAGE`/`CHAT` и их
  получатели удаляются; откат вернёт схему, но не данные.
- Во время работ по репликации primary перезапускался для применения
  `wal_level=replica`; сервис восстановлен, health OK.
