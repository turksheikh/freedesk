import {
  Controller, Get, Post, Param, Body, UseGuards, Req,
} from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { SessionsService } from './sessions.service';
import { RequirePermission } from '../auth/permissions.guard';
import { PERMISSIONS } from '../entities/permission.entity';

@Controller('sessions')
@UseGuards(AuthGuard('jwt'))
export class SessionsController {
  constructor(private sessions: SessionsService) {}

  @Post(':id/end')
  end(@Req() req, @Param('id') id: string) {
    return this.sessions.endSession(id, req.user.id);
  }

  @Get('active')
  @RequirePermission(PERMISSIONS.SESSIONS_VIEW)
  getActive(@Req() req) {
    return this.sessions.getActiveSessions(req.user.orgId);
  }

  @Get('my-active')
  getMyActive(@Req() req) {
    return this.sessions.getUserActiveSession(req.user.id);
  }

  @Get('history')
  @RequirePermission(PERMISSIONS.SESSIONS_HISTORY)
  getHistory(@Req() req) {
    return this.sessions.getSessionHistory(req.user.orgId);
  }

  @Get('my-history')
  getMyHistory(@Req() req) {
    return this.sessions.getUserSessionHistory(req.user.id);
  }
}