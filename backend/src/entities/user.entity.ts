import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, ManyToOne, OneToMany, JoinColumn,
} from 'typeorm';
import { Organization } from './organization.entity';
import { Device } from './device.entity';
import { Role } from './role.entity';
import { UserPermissionOverride } from './user-permission-override.entity';

export type UserStatus = 'pending' | 'approved' | 'rejected' | 'deactivated';

@Entity('users')
export class User {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ unique: true })
  email: string;

  @Column()
  password: string;

  @Column()
  orgId: string;

  @Column({ type: 'enum', enum: ['dashboard', 'employee'], default: 'employee' })
  type: 'dashboard' | 'employee';

  @Column({ type: 'enum', enum: ['pending', 'approved', 'rejected', 'deactivated'], default: 'approved' })
  status: UserStatus;

  @Column({ nullable: true })
  roleId: string;

  @ManyToOne(() => Organization, (org) => org.users)
  @JoinColumn({ name: 'orgId' })
  org: Organization;

  @ManyToOne(() => Role, (role) => role.users, { nullable: true })
  @JoinColumn({ name: 'roleId' })
  role: Role;

  @OneToMany(() => Device, (device) => device.user)
  devices: Device[];

  @OneToMany(() => UserPermissionOverride, (override) => override.user)
  permissionOverrides: UserPermissionOverride[];

  @CreateDateColumn()
  createdAt: Date;

  get isActive(): boolean {
    return this.status === 'approved';
  }
}