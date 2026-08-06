import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Device } from '../entities/device.entity';
import { CreateDeviceDto } from './devices.dto';

@Injectable()
export class DevicesService {
  constructor(
    @InjectRepository(Device) private devices: Repository<Device>,
  ) {}

  async create(orgId: string, dto: CreateDeviceDto) {
    return this.devices.save(this.devices.create({ ...dto, orgId }));
  }

  async registerDevice(userId: string, orgId: string, data: { rustdeskId: string; hostname?: string; os?: string; clientVersion?: string }) {
    const existing = await this.devices.findOne({
      where: { rustdeskId: data.rustdeskId, orgId },
    });
    if (existing) {
      Object.assign(existing, {
        hostname: data.hostname ?? existing.hostname,
        os: data.os ?? existing.os,
        clientVersion: data.clientVersion ?? existing.clientVersion,
        status: 'online',
        lastSeen: new Date(),
        userId: existing.userId ?? userId,
      });
      return this.devices.save(existing);
    }

    const name = data.hostname || data.os || `Device ${data.rustdeskId.slice(-6)}`;
    return this.devices.save(this.devices.create({
      name, rustdeskId: data.rustdeskId, rustdeskPassword: '',
      hostname: data.hostname, os: data.os, clientVersion: data.clientVersion,
      orgId, userId, status: 'online',
    }));
  }

  async findAll(orgId: string) {
    return this.devices.find({ where: { orgId }, order: { createdAt: 'DESC' } });
  }

  async findUserDevices(userId: string) {
    return this.devices.find({ where: { userId }, order: { lastSeen: 'DESC' } });
  }

  async updateStatus(rustdeskId: string, orgId: string, status: string) {
    const device = await this.devices.findOne({ where: { rustdeskId, orgId } });
    if (!device) throw new NotFoundException('Device not found');
    device.status = status;
    device.lastSeen = new Date();
    return this.devices.save(device);
  }

  async delete(id: string, orgId: string) {
    const result = await this.devices.delete({ id, orgId });
    if (result.affected === 0) throw new NotFoundException('Device not found');
    return { deleted: true };
  }
}