import {
  Injectable, ConflictException, UnauthorizedException,
  NotFoundException, ForbiddenException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import * as bcrypt from 'bcrypt';
import { User } from '../entities/user.entity';
import { Organization } from '../entities/organization.entity';
import { RegisterDto, LoginDto, EmployeeRegisterDto } from './auth.dto';
import { RbacService } from '../rbac/rbac.service';

@Injectable()
export class AuthService {
  constructor(
    @InjectRepository(User) private users: Repository<User>,
    @InjectRepository(Organization) private orgs: Repository<Organization>,
    private jwt: JwtService,
    private rbac: RbacService,
  ) {}

  async register(dto: RegisterDto) {
    const existingUser = await this.users.findOne({ where: { email: dto.email } });
    if (existingUser) throw new ConflictException('Email already exists');

    const org = await this.orgs.save(this.orgs.create({ name: dto.company }));
    await this.rbac.seedDefaultRoles(org.id);

    const roles = await this.rbac.findAllRoles(org.id);
    const superAdminRole = roles.find(r => r.name === 'Super Admin');
    const hash = await bcrypt.hash(dto.password, 10);

    const user = await this.users.save(this.users.create({
      email: dto.email, password: hash, orgId: org.id,
      roleId: superAdminRole?.id, type: 'dashboard', status: 'approved',
    }));

    return this._tokenResponse(user);
  }

  async registerEmployee(dto: EmployeeRegisterDto) {
    const existingEmail = await this.users.findOne({ where: { email: dto.email } });
    if (existingEmail) {
      if (existingEmail.status === 'rejected' || existingEmail.status === 'deactivated') {
        throw new ConflictException('This email was previously rejected or deactivated. Contact your administrator.');
      }
      throw new ConflictException('Email already registered');
    }

    const org = await this.orgs.findOne({ where: { name: dto.companyName } });
    if (!org) {
      throw new NotFoundException(
        `Company "${dto.companyName}" not found. Check the name or contact your administrator.`
      );
    }

    await this.rbac.seedDefaultRoles(org.id);
    const roles = await this.rbac.findAllRoles(org.id);
    const employeeRole = roles.find(r => r.name === 'Employee');

    const hash = await bcrypt.hash(dto.password, 10);
    await this.users.save(this.users.create({
      email: dto.email, password: hash, orgId: org.id,
      roleId: employeeRole?.id, type: 'employee', status: 'pending',
    }));

    return { status: 'pending', message: 'Registration submitted. Waiting for admin approval.' };
  }

  async login(dto: LoginDto) {
    const user = await this.users.findOne({ where: { email: dto.email } });
    if (!user) throw new UnauthorizedException('Invalid credentials');

    const valid = await bcrypt.compare(dto.password, user.password);
    if (!valid) throw new UnauthorizedException('Invalid credentials');

    if (user.status === 'pending') {
      throw new ForbiddenException('Your registration is pending admin approval.');
    }
    if (user.status === 'rejected') {
      throw new ForbiddenException('Your registration was rejected by the administrator.');
    }
    if (user.status === 'deactivated') {
      throw new ForbiddenException('Your account has been deactivated. Contact your administrator.');
    }

    return this._tokenResponse(user);
  }

  private _tokenResponse(user: User) {
    return {
      access_token: this.jwt.sign({ sub: user.id, email: user.email, type: user.type }),
      type: user.type,
      email: user.email,
      status: user.status,
    };
  }
}