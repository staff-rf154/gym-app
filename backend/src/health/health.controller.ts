import { Controller, Get } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { Public } from '../common/decorators/public.decorator';
import { PrismaReadService } from '../prisma/prisma-read.service';

@ApiTags('system')
@Controller('health')
export class HealthController {
  constructor(private readonly read: PrismaReadService) {}

  @Public()
  @Get()
  @ApiOperation({ summary: 'Проверка работоспособности' })
  check(): {
    status: 'ok';
    database: 'primary';
    replica: { configured: boolean; connected: boolean };
  } {
    return {
      status: 'ok',
      database: 'primary',
      replica: {
        configured: this.read.configured,
        connected: this.read.connected,
      },
    };
  }
}
