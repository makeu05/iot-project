// src/modules/recommendations/recommendations.service.ts

import prisma from '../../config/database';
import { emitToUser } from '../../socket/socket';

export interface CreateRecommendationDto {
  patientId: string;
  alertId?: string;
  message: string;
}

export class RecommendationsService {
  /** Le médecin envoie une recommandation au patient (UC14). */
  async create(doctorUserId: string, dto: CreateRecommendationDto) {
    const doctor = await prisma.doctor.findFirst({ where: { userId: doctorUserId } });
    if (!doctor) throw new Error('Médecin introuvable');

    const patient = await prisma.patient.findUnique({ where: { id: dto.patientId } });
    if (!patient) throw new Error('Patient introuvable');

    if (!dto.message || !dto.message.trim()) {
      throw new Error('Le message de la recommandation est requis');
    }

    const reco = await prisma.recommendation.create({
      data: {
        doctorId: doctor.id,
        patientId: patient.id,
        alertId: dto.alertId,
        message: dto.message.trim(),
      },
      include: {
        doctor: { select: { firstName: true, lastName: true, specialization: true } },
      },
    });

    // Notification temps réel au patient
    emitToUser(patient.userId, 'new_recommendation', reco);

    return reco;
  }

  /** Recommandations du patient connecté. */
  async getForPatientUser(patientUserId: string) {
    const patient = await prisma.patient.findFirst({ where: { userId: patientUserId } });
    if (!patient) throw new Error('Patient introuvable');
    return prisma.recommendation.findMany({
      where: { patientId: patient.id },
      orderBy: { createdAt: 'desc' },
      include: {
        doctor: { select: { firstName: true, lastName: true, specialization: true } },
      },
    });
  }

  /** Recommandations d'un patient donné (vue médecin/admin). */
  async getForPatientId(patientId: string) {
    return prisma.recommendation.findMany({
      where: { patientId },
      orderBy: { createdAt: 'desc' },
      include: { doctor: { select: { firstName: true, lastName: true } } },
    });
  }

  async markAsRead(id: string) {
    return prisma.recommendation.update({ where: { id }, data: { isRead: true } });
  }
}