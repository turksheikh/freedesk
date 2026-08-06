import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Session } from '../entities/session.entity';

@Injectable()
export class SessionsService {
  constructor(
    @InjectRepository(Session) private sessions: Repository<Session>,
  ) {}

  async startSession(userId: string, deviceId: string, orgId: string, requestId?: string): Promise<Session> {
    const session = this.sessions.create({
      userId, deviceId, orgId,
      requestId: requestId ?? undefined,
      status: 'active' as const,
    });
    return this.sessions.save(session);
  }

  async endSession(sessionId: string, userId: string) {
    const session = await this.sessions.findOne({
      where: { id: sessionId, userId, status: 'active' },
    });
    if (!session) return null;

    session.status = 'ended';
    session.endedAt = new Date();
    session.duration = Math.round(
      (session.endedAt.getTime() - session.startedAt.getTime()) / 1000,
    );
    return this.sessions.save(session);
  }

  async getActiveSessions(orgId: string) {
    return this.sessions.find({
      where: { orgId, status: 'active' },
      relations: { user: true, device: true },
      order: { startedAt: 'DESC' },
    });
  }

  async getUserActiveSession(userId: string) {
    return this.sessions.findOne({
      where: { userId, status: 'active' },
      relations: { device: true },
    });
  }

  async getSessionHistory(orgId: string, limit = 50) {
    return this.sessions.find({
      where: { orgId },
      relations: { user: true, device: true },
      order: { startedAt: 'DESC' },
      take: limit,
    });
  }

  async getUserSessionHistory(userId: string, limit = 50) {
    return this.sessions.find({
      where: { userId },
      relations: { device: true },
      order: { startedAt: 'DESC' },
      take: limit,
    });
  }
}