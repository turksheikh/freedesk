import {
  Controller, Get, Post, Delete, Param, Body, UseGuards, Req,
} from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { AccessService } from './access.service';
import { RequirePermission } from '../auth/permissions.guard';
import { PERMISSIONS } from '../entities/permission.entity';

@Controller('access')
@UseGuards(AuthGuard('jwt'))
export class AccessController {
  constructor(private access: AccessService) {}

  @Post('grant')
  @RequirePermission(PERMISSIONS.USERS_MANAGE_ACCESS)
  grant(
    @Req() req,
    @Body() body: { userId: string; deviceId: string; permission: 'view' | 'connect' },
  ) {
    return this.access.grantAccess(body.userId, body.deviceId, body.permission, req.user.id, req.user.orgId);
  }

  @Delete('revoke/:userId/:deviceId')
  @RequirePermission(PERMISSIONS.USERS_MANAGE_ACCESS)
  revoke(@Param('userId') userId: string, @Param('deviceId') deviceId: string) {
    return this.access.revokeAccess(userId, deviceId);
  }

  @Get('my-devices')
  getMyDevices(@Req() req) {
    return this.access.getUserAccessibleDevices(req.user.id);
  }

  @Get('device/:deviceId/users')
  @RequirePermission(PERMISSIONS.USERS_MANAGE_ACCESS)
  getDeviceUsers(@Param('deviceId') deviceId: string) {
    return this.access.getDeviceUsers(deviceId);
  }
}