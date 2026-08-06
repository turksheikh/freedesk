import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, ManyToOne, JoinColumn, Index,
} from 'typeorm';
import { User } from './user.entity';

@Entity('user_permission_overrides')
@Index(['userId', 'permissionKey'], { unique: true })
export class UserPermissionOverride {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column()
  userId: string;

  @ManyToOne(() => User, (user) => user.permissionOverrides)
  @JoinColumn({ name: 'userId' })
  user: User;

  @Column()
  permissionKey: string;

  @Column({ type: 'enum', enum: ['grant', 'deny'] })
  action: 'grant' | 'deny';

  @CreateDateColumn()
  createdAt: Date;
}