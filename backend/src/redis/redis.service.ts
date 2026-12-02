import {
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import Redis from 'ioredis';
import { redisKeyPrefix, redisUrlForRole } from './redis-connection';

export const CACHE_TTL = {
  reference: 300,
  reports: 60,
  dashboard: 30,
} as const;

@Injectable()
export class RedisService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(RedisService.name);
  private readonly client: Redis;
  private readonly keyPrefix: string;
  private ready = false;

  constructor(configService: ConfigService) {
    const url = redisUrlForRole(configService, 'cache');

    this.client = new Redis(url, {
      lazyConnect: true,
      maxRetriesPerRequest: 1,
      enableOfflineQueue: false,
      retryStrategy: (times) => (times > 5 ? null : Math.min(times * 200, 2000)),
    });
    this.client.on('error', () => undefined);

    this.keyPrefix = redisKeyPrefix(configService);
  }

  namespaced(key: string): string {
    return `${this.keyPrefix}${key}`;
  }

  async onModuleInit(): Promise<void> {
    try {
      await this.client.connect();
      this.ready = true;
      this.logger.log('Redis connected');
    } catch {
      this.ready = false;
      this.logger.warn('Redis unavailable, cache and Redis throttling disabled');
    }
  }

  async onModuleDestroy(): Promise<void> {
    this.client.disconnect();
  }

  get isReady(): boolean {
    return this.ready && this.client.status === 'ready';
  }

  get connection(): Redis {
    return this.client;
  }

  async get<T>(key: string): Promise<T | null> {
    if (!this.isReady) {
      return null;
    }

    try {
      const value = await this.client.get(this.namespaced(key));
      return value ? (JSON.parse(value) as T) : null;
    } catch {
      return null;
    }
  }

  async set(key: string, value: unknown, ttlSeconds: number): Promise<void> {
    if (!this.isReady) {
      return;
    }

    try {
      await this.client.set(
        this.namespaced(key),
        JSON.stringify(value),
        'EX',
        ttlSeconds,
      );
    } catch {
      return;
    }
  }

  async getOrSet<T>(
    key: string,
    ttlSeconds: number,
    loader: () => Promise<T>,
  ): Promise<T> {
    const cached = await this.get<T>(key);

    if (cached !== null) {
      return cached;
    }

    const value = await loader();
    await this.set(key, value, ttlSeconds);

    return value;
  }

  async delete(key: string): Promise<void> {
    if (!this.isReady) {
      return;
    }

    try {
      await this.client.del(this.namespaced(key));
    } catch {
      return;
    }
  }

  async invalidatePrefix(prefix: string): Promise<void> {
    if (!this.isReady) {
      return;
    }

    try {
      let cursor = '0';
      do {
        const [nextCursor, keys] = await this.client.scan(
          cursor,
          'MATCH',
          `${this.namespaced(prefix)}*`,
          'COUNT',
          100,
        );
        cursor = nextCursor;
        if (keys.length > 0) {
          await this.client.del(...keys);
        }
      } while (cursor !== '0');
    } catch {
      return;
    }
  }
}
