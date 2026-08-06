import { Controller, Get, Post, Patch, Delete, Body, Param, UseGuards, Req } from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { DevicesService } from './devices.service';
import { CreateDeviceDto } from './devices.dto';
import { RequirePermission } from '../auth/permissions.guard';
import { PERMISSIONS } from '../entities/permission.entity';

@Controller('devices')
@UseGuards(AuthGuard('jwt'))
export class DevicesController {
  constructor(private devices: DevicesService) {}

  @Post('register')
  autoRegister(@Req() req, @Body() body: { rustdeskId: string; hostname?: string; os?: string; clientVersion?: string }) {
    return this.devices.registerDevice(req.user.id, req.user.orgId, body);
  }

  @Post()
  @RequirePermission(PERMISSIONS.DEVICES_CREATE)
  create(@Req() req, @Body() dto: CreateDeviceDto) {
    return this.devices.create(req.user.orgId, dto);
  }

  @Get()
  findAll(@Req() req) {
    return this.devices.findAll(req.user.orgId);
  }

  @Get('my')
  findMine(@Req() req) {
    return this.devices.findUserDevices(req.user.id);
  }

  @Patch(':rustdeskId/status')
  @RequirePermission(PERMISSIONS.DEVICES_STATUS)
  updateStatus(@Req() req, @Param('rustdeskId') rustdeskId: string, @Body('status') status: string) {
    return this.devices.updateStatus(rustdeskId, req.user.orgId, status);
  }

  @Delete(':id')
  @RequirePermission(PERMISSIONS.DEVICES_DELETE)
  delete(@Req() req, @Param('id') id: string) {
    return this.devices.delete(id, req.user.orgId);
  }
}