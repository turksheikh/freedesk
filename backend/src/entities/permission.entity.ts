import { Entity, PrimaryColumn, Column, CreateDateColumn } from 'typeorm';

@Entity('permissions')
export class Permission {
  @PrimaryColumn()
  key: string;

  @Column()
  name: string;

  @Column({ nullable: true })
  description: string;

  @Column()
  category: string;

  @CreateDateColumn()
  createdAt: Date;
}

export const PERMISSIONS = {
  DASHBOARD_ACCESS: 'dashboard.access',
  DEVICES_VIEW: 'devices.view',
  DEVICES_CREATE: 'devices.create',
  DEVICES_DELETE: 'devices.delete',
  DEVICES_CONNECT: 'devices.connect',
  DEVICES_STATUS: 'devices.status',
  REQUESTS_SEND: 'requests.send',
  REQUESTS_RESPOND: 'requests.respond',
  SESSIONS_VIEW: 'sessions.view',
  SESSIONS_HISTORY: 'sessions.history',
  USERS_VIEW: 'users.view',
  USERS_CREATE: 'users.create',
  USERS_DELETE: 'users.delete',
  USERS_MANAGE_ACCESS: 'users.manage_access',
  ROLES_MANAGE: 'roles.manage',
  ORG_MANAGE: 'organization.manage',
} as const;

export type PermissionKey = (typeof PERMISSIONS)[keyof typeof PERMISSIONS];