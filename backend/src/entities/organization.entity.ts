import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, OneToMany,
} from 'typeorm';
import { User } from './user.entity';
import { Device } from './device.entity';
import { Role } from './role.entity';

@Entity('organizations')
export class Organization {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column()
  name: string;

  @OneToMany(() => User, (user) => user.org)
  users: User[];

  @OneToMany(() => Device, (device) => device.org)
  devices: Device[];

  @OneToMany(() => Role, (role) => role.org)
  roles: Role[];

  @CreateDateColumn()
  createdAt: Date;
}