import {
  Controller, Get, Post, Param, Body, UseGuards, Req,
} from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';
import { RequestsService } from './requests.service';

@Controller('requests')
@UseGuards(AuthGuard('jwt'))
export class RequestsController {
  constructor(private requests: RequestsService) {}

  @Get('accessible')
  getAccessibleDevices(@Req() req) {
    return this.requests.getAccessibleDevices(req.user.id);
  }

  @Post('send')
  send(@Req() req, @Body() body: { toUserId: string; deviceId: string }) {
    return this.requests.send(req.user.id, body.toUserId, body.deviceId, req.user.orgId);
  }

  @Post(':id/accept')
  accept(@Req() req, @Param('id') id: string) {
    return this.requests.respond(id, req.user.id, 'accept');
  }

  @Post(':id/reject')
  reject(@Req() req, @Param('id') id: string) {
    return this.requests.respond(id, req.user.id, 'reject');
  }

  @Post(':id/cancel')
  cancel(@Req() req, @Param('id') id: string) {
    return this.requests.cancel(id, req.user.id);
  }

  @Get('incoming')
  getIncoming(@Req() req) {
    return this.requests.getPendingForUser(req.user.id);
  }

  @Get('sent')
  getSent(@Req() req) {
    return this.requests.getSentByUser(req.user.id);
  }
}