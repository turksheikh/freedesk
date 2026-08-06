import {
  Controller, Get, Post, Put, Delete, Param, Body, UseGuards, Req,
} from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { RbacService } from './rbac.service';
import { RequirePermission } from '../auth/permissions.guard';
import { PERMISSIONS } from '../entities/permission.entity';

@Controller('rbac')
@UseGuards(AuthGuard('jwt'))
export class RbacController {
  constructor(private rbac: RbacService) {}

  @Get('permissions')
  @RequirePermission(PERMISSIONS.ROLES_MANAGE)
  getPermissions() {
    return this.rbac.findAllPermissions();
  }

  @Get('roles')
  @RequirePermission(PERMISSIONS.ROLES_MANAGE)
  getRoles(@Req() req) {
    return this.rbac.findAllRoles(req.user.orgId);
  }

  @Post('roles')
  @RequirePermission(PERMISSIONS.ROLES_MANAGE)
  createRole(@Req() req, @Body() body: { name: string; description: string; permissions: string[] }) {
    return this.rbac.createRole(req.user.orgId, body.name, body.description, body.permissions);
  }

  @Put('roles/:id/permissions')
  @RequirePermission(PERMISSIONS.ROLES_MANAGE)
  updateRolePermissions(
    @Req() req,
    @Param('id') id: string,
    @Body() body: { permissions: string[] },
  ) {
    return this.rbac.updateRolePermissions(id, req.user.orgId, body.permissions);
  }

  @Delete('roles/:id')
  @RequirePermission(PERMISSIONS.ROLES_MANAGE)
  deleteRole(@Req() req, @Param('id') id: string) {
    return this.rbac.deleteRole(id, req.user.orgId);
  }
}