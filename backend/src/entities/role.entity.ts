import {
  Entity, PrimaryGeneratedColumn, Column,
  CreateDateColumn, ManyToMany, JoinTable, OneToMany,
  ManyToOne, JoinColumn,
} from 'typeorm';
import { Permission } from './permission.entity';
import { User } from './user.entity';
import { Organization } from './organization.entity';

@Entity('roles')
export class Role {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column()
  name: string;

  @Column({ nullable: true })
  description: string;

  @Column()
  orgId: string;

  @ManyToOne(() => Organization, (org) => org.roles)
  @JoinColumn({ name: 'orgId' })
  org: Organization;

  @ManyToMany(() => Permission)
  @JoinTable({
    name: 'role_permissions',
    joinColumn: { name: 'roleId', referencedColumnName: 'id' },
    inverseJoinColumn: { name: 'permissionKey', referencedColumnName: 'key' },
  })
  permissions: Permission[];

  @OneToMany(() => User, (user) => user.role)
  users: User[];

  @CreateDateColumn()
  createdAt: Date;
}