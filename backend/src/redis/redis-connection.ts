import { ConfigService } from '@nestjs/config';
import { randomUUID } from 'node:crypto';

export type RedisRole = 'cache' | 'queue' | 'throttler';

const ROLE_DATABASE: Record<RedisRole, number> = {
  cache: 0,
  queue: 1,
  throttler: 2,
};

function appendDatabase(url: string, database: number): string {
  const parsed = new URL(url);

  if (!parsed.pathname || parsed.pathname === '/') {
    parsed.pathname = `/${database}`;
  }

  return parsed.toString();
}

export function redisUrlForRole(
  configService: ConfigService,
  role: RedisRole,
): string {
  const roleUrl = configService
    .get<string>(`REDIS_${role.toUpperCase()}_URL`)
    ?.trim();

  if (roleUrl) {
    return roleUrl;
  }

  const explicitUrl = configService.get<string>('REDIS_URL')?.trim();
  const password = configService.get<string>('REDIS_PASSWORD') ?? '';
  const host = configService.get<string>('REDIS_HOST') ?? '127.0.0.1';
  const port = configService.get<string>('REDIS_PORT') ?? '6379';
  const url =
    explicitUrl ??
    `redis://${password ? `:${encodeURIComponent(password)}@` : ''}${host}:${port}`;

  const configuredDatabase = configService.get<string>(
    `REDIS_${role.toUpperCase()}_DB`,
  );
  const database = configuredDatabase
    ? Number(configuredDatabase)
    : ROLE_DATABASE[role];

  return appendDatabase(url, Number.isFinite(database) ? database : ROLE_DATABASE[role]);
}

let cachedKeyPrefix: string | undefined;

export function redisKeyPrefix(configService: ConfigService): string {
  if (cachedKeyPrefix !== undefined) {
    return cachedKeyPrefix;
  }

  const configuredPrefix = configService
    .get<string>('REDIS_KEY_PREFIX')
    ?.trim();
  const testPrefix =
    process.env.NODE_ENV === 'test'
      ? `test:${process.pid}:${randomUUID().slice(0, 8)}`
      : '';
  const prefix = configuredPrefix || testPrefix;

  cachedKeyPrefix = prefix ? `${prefix}:` : '';
  return cachedKeyPrefix;
}
