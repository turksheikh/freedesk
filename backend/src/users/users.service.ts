import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { User } from '../entities/user.entity';
import * as bcrypt from 'bcrypt';
import { RbacService } from '../rbac/rbac.service';

@Injectable()
export class UsersService {
  constructor(
    @InjectRepository(User) private users: Repository<User>,
    private rbac: RbacService,
  ) {}

  async findAll(orgId: string) {
    return this.users.find({
      where: { orgId },
      relations: { role: true },
      select: { id: true, email: true, type: true, status: true, role: { id: true, name: true }, createdAt: true },
      order: { createdAt: 'DESC' },
    });
  }

  async findPending(orgId: string) {
    return this.users.find({
      where: { orgId, status: 'pending', type: 'employee' },
      relations: { role: true },
      order: { createdAt: 'DESC' },
    });
  }

  async create(orgId: string, data: { email: string; password: string; roleId: string; type: 'dashboard' | 'employee' }) {
    const hash = await bcrypt.hash(data.password, 10);
    const user = await this.users.save(this.users.create({
      email: data.email, password: hash, orgId, roleId: data.roleId, type: data.type,
      status: data.type === 'dashboard' ? 'approved' : 'pending',
    }));
    return { id: user.id, email: user.email, type: user.type, status: user.status, roleId: user.roleId, createdAt: user.createdAt };
  }

  async findMe(userId: string) {
    return this.users.findOne({
      where: { id: userId },
      relations: { role: true, org: true },
      select: { id: true, email: true, type: true, status: true, orgId: true, role: { id: true, name: true } },
    });
  }

  async approve(userId: string, orgId: string) {
    const user = await this.users.findOne({ where: { id: userId, orgId, status: 'pending' } });
    if (!user) throw new NotFoundException('Pending user not found');
    user.status = 'approved';
    return this.users.save(user);
  }

  async reject(userId: string, orgId: string) {
    const user = await this.users.findOne({ where: { id: userId, orgId, status: 'pending' } });
    if (!user) throw new NotFoundException('Pending user not found');
    user.status = 'rejected';
    return this.users.save(user);
  }

  async deactivate(userId: string, orgId: string) {
    const user = await this.users.findOne({ where: { id: userId, orgId } });
    if (!user) throw new NotFoundException('User not found');
    user.status = 'deactivated';
    return this.users.save(user);
  }

  async activate(userId: string, orgId: string) {
    const user = await this.users.findOne({ where: { id: userId, orgId, status: 'deactivated' } });
    if (!user) throw new NotFoundException('Deactivated user not found');
    user.status = 'approved';
    return this.users.save(user);
  }
}