# 042 — Тесты: удаление чатов, read-replica, роли Redis, офлайн mobile

Дата: 2026-11-17.

## Backend

### Сборка

```bash
cd backend
npm run build
```

Результат: успешно. До исправления `redis-throttler.storage.ts` была ошибка
`TS2367` (сравнение статуса клиента после `await connect()`); проверка внутри
`catch` убрана, повторная сборка прошла.

### E2E (выборочный прогон)

```bash
cd backend
set -a && . ../.env && set +a
export DATABASE_URL="postgresql://gym:${POSTGRES_PASSWORD}@127.0.0.1:5432/gym"
export REDIS_HOST=127.0.0.1 REDIS_PORT=6379 ENABLE_SYNC_QUEUE=false NODE_ENV=test
npx jest --config jest.config.js --runInBand --forceExit \
  src/health/chats-removed.e2e-spec.ts \
  src/redis/redis-roles.e2e-spec.ts \
  src/prisma/prisma-read.e2e-spec.ts \
  src/notifications/notifications.e2e-spec.ts \
  src/redis/redis.e2e-spec.ts
```

Окружение: PostgreSQL `127.0.0.1:5432/gym`, Redis `127.0.0.1:6379`,
`ENABLE_SYNC_QUEUE=false` (иначе фоновый воркер очереди задерживает запросы
и тесты падают по таймауту 5 с).

Результат:

```
Test Suites: 5 passed, 5 total
Tests:       25 passed, 25 total
Time:        9.933 s
```

Что проверено:

- `chats-removed.e2e-spec.ts` (5): в БД нет таблиц `Chat`/`Message`, тип
  `NotificationType` содержит только `SYSTEM`/`WORKOUT`/`NUTRITION`,
  `GET /api/v1/chats` → 404, `/notifications` требует авторизацию,
  `/health` отдаёт статус реплики.
- `redis-roles.e2e-spec.ts` (5): выбор URL по роли, DB 0/1/2, приоритет
  `REDIS_<ROLE>_URL`, сохранение существующего pathname, тестовый префикс.
- `prisma-read.e2e-spec.ts` (1): при недоступной реплике (`127.0.0.1:59999`)
  запрос повторяется на primary (в логе WARN `PrismaReadService ... using primary`).
- `notifications.e2e-spec.ts` (11): уведомления и получатели работают без чатов.
- `redis.e2e-spec.ts` (3): кэш и throttler используют свои подключения.

Ранее в этом же задании проходили `dashboard` и `reports` e2e (чтение через
`PrismaReadService`, кэш дашборда).

### Контейнеры и репликация

```bash
docker compose up -d --build backend
curl -s http://127.0.0.1:8080/api/v1/health
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/api/v1/chats
```

Результат:

```json
{"status":"ok","database":"primary","replica":{"configured":true,"connected":true}}
```

`GET /api/v1/chats` → `404`.

Реплика `gym-app-postgres-replica-1`: healthy, `pg_is_in_recovery() = t`,
streaming WAL, читает данные primary (31 пользователь), порт `127.0.0.1:5433`.
В логах backend: `Redis connected`, `Redis throttler connected`,
`PostgreSQL read replica connected`, предупреждения о fallback throttler нет.

## Web-admin

```bash
cd web-admin
npm run build
npm run lint
```

Результат: сборка успешна (`1636` modules); lint — 4 предупреждения,
все pre-existing в `src/router.tsx`, ошибок нет.

## Mobile

```bash
cd mobile
flutter analyze
flutter test
```

Результат:

- `flutter analyze` — `No issues found!`
- `flutter test` — `+27: All tests passed!`

Покрыто: парсинг целей/периодов, `cacheKeyFor`, `isOfflineError`, календарь,
отметка результата, read-only завершённой тренировки, питание, отчёты,
уведомления, часовой пояс. Тест чата M12 удалён вместе с функционалом.

## Ограничения проверок

- Реальный офлайн на Android-устройстве/эмуляторе не проверялся (нет
  устройства в окружении): проверены анализатор, unit/widget-тесты и сборка.
- Фоновая задача WorkManager и системные ограничения Android проверяются
  только на устройстве.
- Миграция `20261117120000_remove_chats` проверена на dev-БД; на прод-данных
  она удаляет уведомления `MESSAGE`/`CHAT` и их получателей.
