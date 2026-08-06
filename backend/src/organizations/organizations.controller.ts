import { Controller, Get, UseGuards, Req } from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { OrganizationsService } from './organizations.service';

@Controller('organizations')
@UseGuards(AuthGuard('jwt'))
export class OrganizationsController {
  constructor(private orgs: OrganizationsService) {}

  @Get('me')
  getMe(@Req() req) {
    return this.orgs.getOne(req.user.orgId);
  }
}