import { ConfigService } from '@nestjs/config';
import { PrismaReadService } from './prisma-read.service';
import { PrismaService } from './prisma.service';

describe('PrismaReadService replica fallback (e2e)', () => {
  let primary: PrismaService;
  let read: PrismaReadService;

  beforeAll(async () => {
    primary = new PrismaService();
    await primary.$connect();

    const replicaUrl = new URL(process.env.DATABASE_URL!);
    replicaUrl.hostname = '127.0.0.1';
    replicaUrl.port = '59999';
    replicaUrl.searchParams.set('connect_timeout', '1');

    const config = {
      get: (key: string) =>
        key === 'DATABASE_REPLICA_URL' ? replicaUrl.toString() : undefined,
    } as ConfigService;

    read = new PrismaReadService(config, primary);
  });

  afterAll(async () => {
    await read.onModuleDestroy();
    await primary.$disconnect();
  });

  it('falls back to the primary when the replica is unreachable', async () => {
    const count = await read.client.user.count();

    expect(read.configured).toBe(true);
    expect(count).toBeGreaterThanOrEqual(0);
  });
});
