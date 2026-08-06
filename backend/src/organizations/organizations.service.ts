import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Organization } from '../entities/organization.entity';

@Injectable()
export class OrganizationsService {
  constructor(
    @InjectRepository(Organization) private orgs: Repository<Organization>,
  ) {}

  async getOne(id: string) {
    return this.orgs.findOne({
      where: { id },
      relations: { users: true, devices: true },
    });
  }
}