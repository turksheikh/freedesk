import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, ManyToOne, JoinColumn, Index,
} from 'typeorm';
import { User } from './user.entity';
import { Device } from './device.entity';

@Entity('device_access')
@Index(['userId', 'deviceId'], { unique: true })
export class DeviceAccess {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column()
  userId: string;

  @ManyToOne(() => User)
  @JoinColumn({ name: 'userId' })
  user: User;

  @Column()
  deviceId: string;

  @ManyToOne(() => Device)
  @JoinColumn({ name: 'deviceId' })
  device: Device;

  @Column({ type: 'enum', enum: ['view', 'connect'], default: 'connect' })
  permission: 'view' | 'connect';

  @Column()
  grantedBy: string;

  @CreateDateColumn()
  createdAt: Date;
}