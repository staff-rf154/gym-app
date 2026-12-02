import { ConfigService } from '@nestjs/config';
import {
  redisKeyPrefix,
  redisUrlForRole,
} from './redis-connection';

const config = (values: Record<string, string | undefined>): ConfigService =>
  ({
    get: (key: string) => values[key],
  }) as ConfigService;

describe('Redis role separation', () => {
  it('prefers a role-specific URL', () => {
    const service = config({
      REDIS_CACHE_URL: 'redis://cache-host:6379/0',
      REDIS_URL: 'redis://shared-host:6379/0',
    });

    expect(redisUrlForRole(service, 'cache')).toBe(
      'redis://cache-host:6379/0',
    );
  });

  it('uses separate databases for cache, queue and throttler', () => {
    const service = config({
      REDIS_URL: 'redis://:secret@redis:6379',
    });

    expect(redisUrlForRole(service, 'cache')).toBe(
      'redis://:secret@redis:6379/0',
    );
    expect(redisUrlForRole(service, 'queue')).toBe(
      'redis://:secret@redis:6379/1',
    );
    expect(redisUrlForRole(service, 'throttler')).toBe(
      'redis://:secret@redis:6379/2',
    );
  });

  it('honours an explicit role database override', () => {
    const service = config({
      REDIS_URL: 'redis://redis:6379',
      REDIS_QUEUE_DB: '7',
    });

    expect(redisUrlForRole(service, 'queue')).toBe(
      'redis://redis:6379/7',
    );
  });

  it('does not overwrite a database already present in the URL', () => {
    const service = config({
      REDIS_URL: 'redis://redis:6379/5',
    });

    expect(redisUrlForRole(service, 'throttler')).toBe(
      'redis://redis:6379/5',
    );
  });

  it('adds a test prefix so parallel runs do not clash', () => {
    const service = config({});

    expect(redisKeyPrefix(service)).toMatch(
      new RegExp(`^test:${process.pid}:[0-9a-f]{8}:$`),
    );
  });
});
