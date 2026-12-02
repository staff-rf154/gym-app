import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import request from 'supertest';
import { AppModule } from '../app.module';
import { PrismaService } from '../prisma/prisma.service';

const API_PREFIX = '/api/v1';

describe('Chats removal (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;

  beforeAll(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(
      new ValidationPipe({ whitelist: true, transform: true }),
    );
    await app.init();

    prisma = app.get(PrismaService);
  });

  afterAll(async () => {
    await app.close();
  });

  it('drops the Chat and Message tables', async () => {
    const rows = await prisma.$queryRaw<Array<{ tablename: string }>>`
      SELECT tablename
      FROM pg_tables
      WHERE schemaname = 'public' AND tablename IN ('Chat', 'Message')
    `;

    expect(rows).toHaveLength(0);
  });

  it('keeps only SYSTEM, WORKOUT and NUTRITION notification types', async () => {
    const rows = await prisma.$queryRaw<Array<{ enumlabel: string }>>`
      SELECT e.enumlabel
      FROM pg_enum e
      JOIN pg_type t ON t.oid = e.enumtypid
      WHERE t.typname = 'NotificationType'
      ORDER BY e.enumsortorder
    `;

    expect(rows.map((row) => row.enumlabel)).toEqual([
      'SYSTEM',
      'WORKOUT',
      'NUTRITION',
    ]);
  });

  it('no longer exposes chat endpoints', async () => {
    await request(app.getHttpServer()).get(`${API_PREFIX}/chats`).expect(404);
    await request(app.getHttpServer())
      .post(`${API_PREFIX}/chats`)
      .expect(404);
  });

  it('still exposes the notifications endpoint', async () => {
    await request(app.getHttpServer())
      .get(`${API_PREFIX}/notifications`)
      .expect(401);
  });

  it('reports replica state without failing when it is not configured', async () => {
    const response = await request(app.getHttpServer())
      .get(`${API_PREFIX}/health`)
      .expect(200);

    expect(response.body.status).toBe('ok');
    expect(response.body.database).toBe('primary');
    expect(typeof response.body.replica.configured).toBe('boolean');
    expect(typeof response.body.replica.connected).toBe('boolean');
  });
});
