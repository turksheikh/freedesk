import { Controller, Get, Post, Param, Body, UseGuards, Req } from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { UsersService } from './users.service';
import { RequirePermission } from '../auth/permissions.guard';
import { PERMISSIONS } from '../entities/permission.entity';

@Controller('users')
@UseGuards(AuthGuard('jwt'))
export class UsersController {
  constructor(private users: UsersService) {}

  @Get('me')
  getMe(@Req() req) {
    return this.users.findMe(req.user.id);
  }

  @Get()
  @RequirePermission(PERMISSIONS.USERS_VIEW)
  findAll(@Req() req) {
    return this.users.findAll(req.user.orgId);
  }

  @Get('pending')
  @RequirePermission(PERMISSIONS.USERS_VIEW)
  findPending(@Req() req) {
    return this.users.findPending(req.user.orgId);
  }

  @Post()
  @RequirePermission(PERMISSIONS.USERS_CREATE)
  create(@Req() req, @Body() body: { email: string; password: string; roleId: string; type: 'dashboard' | 'employee' }) {
    return this.users.create(req.user.orgId, body);
  }

  @Post(':id/approve')
  @RequirePermission(PERMISSIONS.USERS_CREATE)
  approve(@Req() req, @Param('id') id: string) {
    return this.users.approve(id, req.user.orgId);
  }

  @Post(':id/reject')
  @RequirePermission(PERMISSIONS.USERS_CREATE)
  reject(@Req() req, @Param('id') id: string) {
    return this.users.reject(id, req.user.orgId);
  }

  @Post(':id/deactivate')
  @RequirePermission(PERMISSIONS.USERS_CREATE)
  deactivate(@Req() req, @Param('id') id: string) {
    return this.users.deactivate(id, req.user.orgId);
  }

  @Post(':id/activate')
  @RequirePermission(PERMISSIONS.USERS_CREATE)
  activate(@Req() req, @Param('id') id: string) {
    return this.users.activate(id, req.user.orgId);
  }
}