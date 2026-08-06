import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, ManyToOne, JoinColumn,
} from 'typeorm';
import { Organization } from './organization.entity';
import { User } from './user.entity';

@Entity('devices')
export class Device {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column()
  name: string;

  @Column({ unique: true })
  rustdeskId: string;

  @Column({ nullable: true })
  rustdeskPassword: string;

  @Column({ default: 'offline' })
  status: string;

  @Column({ nullable: true })
  hostname: string;

  @Column({ nullable: true })
  os: string;

  @Column({ nullable: true })
  clientVersion: string;

  @Column()
  orgId: string;

  @ManyToOne(() => Organization, (org) => org.devices)
  @JoinColumn({ name: 'orgId' })
  org: Organization;

  @Column({ nullable: true })
  userId: string;

  @ManyToOne(() => User, (user) => user.devices, { nullable: true })
  @JoinColumn({ name: 'userId' })
  user: User;

  @CreateDateColumn()
  lastSeen: Date;

  @CreateDateColumn()
  createdAt: Date;
}