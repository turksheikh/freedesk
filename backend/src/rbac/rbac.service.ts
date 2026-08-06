import { Injectable, OnModuleInit } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, In } from 'typeorm';
import { Permission, PERMISSIONS } from '../entities/permission.entity';
import { Role } from '../entities/role.entity';
import { User } from '../entities/user.entity';
import { UserPermissionOverride } from '../entities/user-permission-override.entity';

@Injectable()
export class RbacService implements OnModuleInit {
  constructor(
    @InjectRepository(Permission) private perms: Repository<Permission>,
    @InjectRepository(Role) private roles: Repository<Role>,
    @InjectRepository(User) private users: Repository<User>,
    @InjectRepository(UserPermissionOverride) private overrides: Repository<UserPermissionOverride>,
  ) {}

  async onModuleInit() {
    await this.seedPermissions();
  }

  private async seedPermissions() {
    const count = await this.perms.count();
    if (count > 0) return;

    const permissions = [
      { key: PERMISSIONS.DASHBOARD_ACCESS, name: 'Access Web Dashboard', description: 'Can access the admin web dashboard', category: 'admin' },
      { key: PERMISSIONS.DEVICES_VIEW, name: 'View Devices', description: 'See the devices list', category: 'devices' },
      { key: PERMISSIONS.DEVICES_CREATE, name: 'Create Devices', description: 'Add new devices', category: 'devices' },
      { key: PERMISSIONS.DEVICES_DELETE, name: 'Delete Devices', description: 'Remove devices', category: 'devices' },
      { key: PERMISSIONS.DEVICES_CONNECT, name: 'Connect to Devices', description: 'Start remote sessions', category: 'devices' },
      { key: PERMISSIONS.DEVICES_STATUS, name: 'Update Device Status', description: 'Change device online/offline status', category: 'devices' },
      { key: PERMISSIONS.REQUESTS_SEND, name: 'Send Connection Requests', description: 'Request remote connection to other devices', category: 'requests' },
      { key: PERMISSIONS.REQUESTS_RESPOND, name: 'Respond to Requests', description: 'Accept or reject incoming connection requests', category: 'requests' },
      { key: PERMISSIONS.SESSIONS_VIEW, name: 'View Active Sessions', description: 'See currently active sessions', category: 'sessions' },
      { key: PERMISSIONS.SESSIONS_HISTORY, name: 'View Session History', description: 'See past session logs', category: 'sessions' },
      { key: PERMISSIONS.USERS_VIEW, name: 'View Users', description: 'See users list', category: 'users' },
      { key: PERMISSIONS.USERS_CREATE, name: 'Create Users', description: 'Add new users', category: 'users' },
      { key: PERMISSIONS.USERS_DELETE, name: 'Delete Users', description: 'Remove users', category: 'users' },
      { key: PERMISSIONS.USERS_MANAGE_ACCESS, name: 'Manage Device Access', description: 'Assign devices to users', category: 'users' },
      { key: PERMISSIONS.ROLES_MANAGE, name: 'Manage Roles', description: 'Create/edit roles and permissions', category: 'admin' },
      { key: PERMISSIONS.ORG_MANAGE, name: 'Manage Organization', description: 'Edit organization settings', category: 'admin' },
    ];

    await this.perms.save(this.perms.create(permissions));
  }

  async seedDefaultRoles(orgId: string) {
    const existing = await this.roles.count({ where: { orgId } });
    if (existing > 0) return;

    const allPerms = await this.perms.find();

    const defaults = [
      { name: 'Super Admin', description: 'Full system access', keys: allPerms.map(p => p.key) },
      { name: 'Admin', description: 'Full access except role management', keys: allPerms.filter(p => p.key !== PERMISSIONS.ROLES_MANAGE).map(p => p.key) },
      { name: 'Technician', description: 'Device management, sessions, and dashboard access', keys: [PERMISSIONS.DASHBOARD_ACCESS, PERMISSIONS.DEVICES_VIEW, PERMISSIONS.DEVICES_CREATE, PERMISSIONS.DEVICES_DELETE, PERMISSIONS.DEVICES_CONNECT, PERMISSIONS.DEVICES_STATUS, PERMISSIONS.SESSIONS_VIEW, PERMISSIONS.SESSIONS_HISTORY, PERMISSIONS.USERS_VIEW] },
      { name: 'Employee', description: 'Client app only — can send/receive connection requests', keys: [PERMISSIONS.DEVICES_VIEW, PERMISSIONS.REQUESTS_SEND, PERMISSIONS.REQUESTS_RESPOND] },
    ];

    for (const def of defaults) {
      const selectedPerms = allPerms.filter(p => def.keys.includes(p.key));
      const role = this.roles.create({ name: def.name, description: def.description, orgId, permissions: selectedPerms });
      await this.roles.save(role);
    }
  }

  async hasPermission(userId: string, permissionKey: string): Promise<boolean> {
    const override = await this.overrides.findOne({ where: { userId, permissionKey } });
    if (override) return override.action === 'grant';

    const user = await this.users.findOne({
      where: { id: userId },
      relations: { role: { permissions: true } },
    });
    if (!user?.role) return false;

    return user.role.permissions?.some(p => p.key === permissionKey) ?? false;
  }

  async getUserPermissions(userId: string): Promise<string[]> {
    const user = await this.users.findOne({
      where: { id: userId },
      relations: { role: { permissions: true } },
    });
    if (!user || !user.role) return [];

    const basePerms = user.role.permissions?.map(p => p.key) ?? [];
    const overrides = await this.overrides.find({ where: { userId } });

    const denials = new Set(overrides.filter(o => o.action === 'deny').map(o => o.permissionKey));
    const grants = overrides.filter(o => o.action === 'grant').map(o => o.permissionKey);

    return [...basePerms.filter(p => !denials.has(p)), ...grants];
  }

  async findAllPermissions() {
    return this.perms.find({ order: { category: 'ASC', name: 'ASC' } });
  }

  async findAllRoles(orgId: string) {
    return this.roles.find({
      where: { orgId },
      relations: { permissions: true },
      order: { createdAt: 'ASC' },
    });
  }

  async createRole(orgId: string, name: string, description: string, permissionKeys: string[]) {
    const perms = await this.perms.find({ where: { key: In(permissionKeys) } });
    const role = this.roles.create({ name, description, orgId, permissions: perms });
    return this.roles.save(role);
  }

  async updateRolePermissions(roleId: string, orgId: string, permissionKeys: string[]) {
    const role = await this.roles.findOne({
      where: { id: roleId, orgId },
      relations: { permissions: true },
    });
    if (!role) return null;
    role.permissions = await this.perms.find({ where: { key: In(permissionKeys) } });
    return this.roles.save(role);
  }

  async deleteRole(id: string, orgId: string) {
    await this.roles.delete({ id, orgId });
    return { deleted: true };
  }
}