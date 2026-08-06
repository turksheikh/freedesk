import { Injectable, NotFoundException, ForbiddenException, BadRequestException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { ConnectionRequest } from '../entities/connection-request.entity';
import { DeviceAccess } from '../entities/device-access.entity';
import { Device } from '../entities/device.entity';
import { User } from '../entities/user.entity';
import { SessionsService } from '../sessions/sessions.service';
import { WsGateway } from '../websocket/ws.gateway';

@Injectable()
export class RequestsService {
  constructor(
    @InjectRepository(ConnectionRequest) private requests: Repository<ConnectionRequest>,
    @InjectRepository(DeviceAccess) private access: Repository<DeviceAccess>,
    @InjectRepository(User) private users: Repository<User>,
    @InjectRepository(Device) private devices: Repository<Device>,
    private sessions: SessionsService,
    private ws: WsGateway,
  ) {}

  async send(fromUserId: string, toUserId: string, deviceId: string, orgId: string) {
    const [fromUser, toUser] = await Promise.all([
      this.users.findOne({ where: { id: fromUserId } }),
      this.users.findOne({ where: { id: toUserId } }),
    ]);

    if (!fromUser || fromUser.status !== 'approved') {
      throw new ForbiddenException('Your account is not active');
    }
    if (!toUser || toUser.status !== 'approved') {
      throw new ForbiddenException('Target user is not available');
    }

    const hasAccess = await this.access.count({ where: { userId: fromUserId, deviceId } });
    if (!hasAccess) throw new ForbiddenException('You do not have permission to access this device');

    const pending = await this.requests.findOne({
      where: { fromUserId, toUserId, deviceId, status: 'pending' },
    });
    if (pending) throw new BadRequestException('A pending request already exists');

    const req = await this.requests.save(
      this.requests.create({ fromUserId, toUserId, deviceId, orgId, status: 'pending' }),
    );

    const device = await this.devices.findOne({ where: { id: deviceId }, select: { id: true, name: true } });

    this.ws.sendToUser(toUserId, 'connection_request', {
      id: req.id,
      fromUserId,
      fromUserEmail: fromUser.email,
      deviceId,
      deviceName: device?.name ?? 'Unknown',
    });

    return req;
  }

  async respond(requestId: string, userId: string, action: 'accept' | 'reject') {
    const req = await this.requests.findOne({
      where: { id: requestId, toUserId: userId, status: 'pending' },
      relations: { device: true },
    });
    if (!req) throw new NotFoundException('Request not found or already handled');

    req.status = action === 'accept' ? 'accepted' : 'rejected';
    await this.requests.save(req);

    if (action === 'accept') {
      const session = await this.sessions.startSession(
        req.fromUserId, req.deviceId, req.orgId,
        req.id,
      );

      this.ws.sendToUser(req.fromUserId, 'request_accepted', {
        requestId: req.id,
        sessionId: session.id,
        deviceId: req.deviceId,
        rustdeskId: req.device.rustdeskId,
      });
      return { sessionId: session.id, rustdeskId: req.device.rustdeskId, status: req.status };
    } else {
      this.ws.sendToUser(req.fromUserId, 'request_rejected', {
        requestId: req.id,
        rejectedBy: userId,
      });
      return req;
    }
  }

  async cancel(requestId: string, userId: string) {
    const req = await this.requests.findOne({
      where: { id: requestId, fromUserId: userId, status: 'pending' },
    });
    if (!req) throw new NotFoundException('Request not found');

    req.status = 'cancelled';
    await this.requests.save(req);

    this.ws.sendToUser(req.toUserId, 'request_cancelled', { requestId: req.id });
    return req;
  }

  async getPendingForUser(userId: string) {
    return this.requests.find({
      where: { toUserId: userId, status: 'pending' },
      relations: { fromUser: true, device: true },
      order: { createdAt: 'DESC' },
    });
  }

  async getSentByUser(userId: string) {
    return this.requests.find({
      where: { fromUserId: userId },
      relations: { toUser: true, device: true },
      order: { createdAt: 'DESC' },
      take: 20,
    });
  }

  async getAccessibleDevices(userId: string) {
    const accesses = await this.access.find({
      where: { userId },
      relations: { device: { user: true } },
    });
    return accesses.map(a => ({
      id: a.device.id,
      name: a.device.name,
      rustdeskId: a.device.rustdeskId,
      status: a.device.status,
      os: a.device.os,
      hostname: a.device.hostname,
      lastSeen: a.device.lastSeen,
      accessPermission: a.permission,
      ownerEmail: a.device?.user?.email,
    }));
  }
}