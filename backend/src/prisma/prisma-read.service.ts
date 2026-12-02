import {
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PrismaClient } from '@prisma/client';
import { PrismaService } from './prisma.service';

const CONNECTION_ERROR_CODES = new Set(['P1001', 'P1002', 'P1008', 'P1017']);

type Callable = (...args: unknown[]) => unknown;

@Injectable()
export class PrismaReadService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(PrismaReadService.name);
  private readonly replica?: PrismaClient;
  private replicaConnected = false;

  readonly client: PrismaClient;

  constructor(
    configService: ConfigService,
    private readonly primary: PrismaService,
  ) {
    const replicaUrl = configService
      .get<string>('DATABASE_REPLICA_URL')
      ?.trim();
    const primaryUrl = configService.get<string>('DATABASE_URL')?.trim();

    if (!replicaUrl || replicaUrl === primaryUrl) {
      this.client = primary;
      return;
    }

    this.replica = new PrismaClient({
      datasources: { db: { url: replicaUrl } },
    });
    this.client = this.createReadProxy(this.replica);
  }

  get configured(): boolean {
    return this.replica !== undefined;
  }

  get connected(): boolean {
    return this.replica ? this.replicaConnected : true;
  }

  async onModuleInit(): Promise<void> {
    if (!this.replica) {
      return;
    }

    try {
      await this.replica.$connect();
      this.replicaConnected = true;
      this.logger.log('PostgreSQL read replica connected');
    } catch {
      this.replicaConnected = false;
      this.logger.warn(
        'PostgreSQL read replica unavailable, reads fall back to primary',
      );
    }
  }

  async onModuleDestroy(): Promise<void> {
    if (this.replica) {
      await this.replica.$disconnect();
    }
  }

  private createReadProxy(replica: PrismaClient): PrismaClient {
    return new Proxy(replica, {
      get: (target, property, receiver) => {
        const value = Reflect.get(target, property, receiver);

        if (typeof property !== 'string') {
          return value;
        }

        if (typeof value === 'function') {
          return (...args: unknown[]) =>
            this.runWithFallback(
              () => (value as Callable).apply(target, args),
              () => {
                const primaryValue = Reflect.get(this.primary, property);
                return (primaryValue as Callable).apply(this.primary, args);
              },
            );
        }

        if (
          !value ||
          typeof value !== 'object' ||
          property.startsWith('$')
        ) {
          return value;
        }

        return new Proxy(value as object, {
          get: (modelTarget, modelProperty) => {
            const modelValue = Reflect.get(modelTarget, modelProperty);

            if (
              typeof modelProperty !== 'string' ||
              typeof modelValue !== 'function'
            ) {
              return modelValue;
            }

            return (...args: unknown[]) =>
              this.runWithFallback(
                () =>
                  (modelValue as Callable).apply(modelTarget, args),
                () => {
                  const primaryModel = Reflect.get(this.primary, property);
                  const primaryMethod = Reflect.get(
                    primaryModel as object,
                    modelProperty,
                  );
                  return (primaryMethod as Callable).apply(
                    primaryModel,
                    args,
                  );
                },
              );
          },
        });
      },
    }) as PrismaClient;
  }

  private async runWithFallback<T>(
    replicaCall: () => T,
    primaryCall: () => T,
  ): Promise<T> {
    try {
      const result = await replicaCall();
      this.replicaConnected = true;
      return result;
    } catch (error) {
      if (!this.isConnectionError(error)) {
        throw error;
      }

      this.replicaConnected = false;
      this.logger.warn(
        `PostgreSQL read replica request failed, using primary: ${
          error instanceof Error ? error.message : String(error)
        }`,
      );

      return primaryCall();
    }
  }

  private isConnectionError(error: unknown): boolean {
    if (!error || typeof error !== 'object') {
      return false;
    }

    const code =
      (error as { errorCode?: string }).errorCode ??
      (error as { code?: string }).code;

    if (code && CONNECTION_ERROR_CODES.has(code)) {
      return true;
    }

    const message = error instanceof Error ? error.message : String(error);

    return /can't reach database server|connection (?:refused|closed|terminated)|ECONNREFUSED|ETIMEDOUT|Connection pool/i.test(
      message,
    );
  }
}
