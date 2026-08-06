import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { RequestsService } from './requests.service';
import { RequestsController } from './requests.controller';
import { ConnectionRequest } from '../entities/connection-request.entity';
import { DeviceAccess } from '../entities/device-access.entity';
import { User } from '../entities/user.entity';
import { Device } from '../entities/device.entity';
import { SessionsModule } from '../sessions/sessions.module';
import { WsModule } from '../websocket/ws.module';

@Module({
  imports: [
    TypeOrmModule.forFeature([ConnectionRequest, DeviceAccess, User, Device]),
    SessionsModule,
    WsModule,
  ],
  controllers: [RequestsController],
  providers: [RequestsService],
})
export class RequestsModule {}