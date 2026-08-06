import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { DeviceAccess } from '../entities/device-access.entity';
import { Device } from '../entities/device.entity';

@Injectable()
export class AccessService {
  constructor(
    @InjectRepository(DeviceAccess) private access: Repository<DeviceAccess>,
    @InjectRepository(Device) private devices: Repository<Device>,
  ) {}

  async grantAccess(userId: string, deviceId: string, permission: 'view' | 'connect', grantedBy: string, orgId: string) {
    const device = await this.devices.findOne({ where: { id: deviceId, orgId } });
    if (!device) throw new NotFoundException('Device not found');

    const existing = await this.access.findOne({ where: { userId, deviceId } });
    if (existing) {
      existing.permission = permission;
      return this.access.save(existing);
    }

    return this.access.save(this.access.create({ userId, deviceId, permission, grantedBy }));
  }

  async revokeAccess(userId: string, deviceId: string) {
    await this.access.delete({ userId, deviceId });
  }

  async getUserAccessibleDevices(userId: string) {
    const accesses = await this.access.find({
      where: { userId },
      relations: { device: true },
    });
    return accesses.map(a => ({ ...a.device, accessPermission: a.permission }));
  }

  async getDeviceUsers(deviceId: string) {
    return this.access.find({
      where: { deviceId },
      relations: { user: true },
      select: { user: { id: true, email: true } },
    });
  }

  async canAccess(userId: string, deviceId: string): Promise<boolean> {
    const count = await this.access.count({ where: { userId, deviceId } });
    return count > 0;
  }
}