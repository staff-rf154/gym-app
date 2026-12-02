import {
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  ThrottlerStorage,
  ThrottlerStorageService,
} from '@nestjs/throttler';
import { ThrottlerStorageRecord } from '@nestjs/throttler/dist/throttler-storage-record.interface';
import Redis from 'ioredis';
import { redisKeyPrefix, redisUrlForRole } from './redis-connection';

@Injectable()
export class RedisThrottlerStorage
  implements ThrottlerStorage, OnModuleInit, OnModuleDestroy
{
  private readonly logger = new Logger(RedisThrottlerStorage.name);
  private readonly fallback = new ThrottlerStorageService();
  private readonly client: Redis;
  private readonly keyPrefix: string;

  constructor(configService: ConfigService) {
    this.client = new Redis(redisUrlForRole(configService, 'throttler'), {
      lazyConnect: true,
      maxRetriesPerRequest: 1,
      enableOfflineQueue: false,
      retryStrategy: (times) => (times > 5 ? null : Math.min(times * 200, 2000)),
    });
    this.client.on('error', () => undefined);
    this.keyPrefix = redisKeyPrefix(configService);
  }

  async onModuleInit(): Promise<void> {
    if (this.client.status === 'ready') {
      return;
    }

    try {
      await this.client.connect();
      this.logger.log('Redis throttler connected');
    } catch {
      this.logger.warn(
        'Redis throttler unavailable, using in-memory throttling',
      );
    }
  }

  onModuleDestroy(): void {
    this.client.disconnect();
  }

  async increment(
    key: string,
    ttl: number,
    limit: number,
    blockDuration: number,
    throttlerName: string,
  ): Promise<ThrottlerStorageRecord> {
    if (!this.isReady) {
      return this.fallback.increment(
        key,
        ttl,
        limit,
        blockDuration,
        throttlerName,
      );
    }

    try {
      const hitsKey = `${this.keyPrefix}throttle:${throttlerName}:${key}`;
      const blockKey = `${hitsKey}:block`;
      const blockTtl = await this.client.pttl(blockKey);

      if (blockTtl > 0) {
        const timeToExpire = Math.max(1, Math.ceil(blockTtl / 1000));
        return {
          totalHits: limit + 1,
          timeToExpire,
          isBlocked: true,
          timeToBlockExpire: timeToExpire,
        };
      }

      const totalHits = await this.client.incr(hitsKey);
      if (totalHits === 1) {
        await this.client.pexpire(hitsKey, ttl);
      }

      const pttl = await this.client.pttl(hitsKey);
      const timeToExpire = Math.max(1, Math.ceil(pttl / 1000));
      const isBlocked = totalHits > limit;

      if (isBlocked && blockDuration > 0) {
        await this.client.set(blockKey, '1', 'PX', blockDuration);
        return {
          totalHits,
          timeToExpire,
          isBlocked: true,
          timeToBlockExpire: Math.ceil(blockDuration / 1000),
        };
      }

      return {
        totalHits,
        timeToExpire,
        isBlocked,
        timeToBlockExpire: 0,
      };
    } catch {
      return this.fallback.increment(
        key,
        ttl,
        limit,
        blockDuration,
        throttlerName,
      );
    }
  }

  private get isReady(): boolean {
    return this.client.status === 'ready';
  }
}
