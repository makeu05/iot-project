// src/modules/thresholds/thresholds.service.ts
//
// Seuils d'alerte personnalisés par patient (Module 9). Le médecin définit
// des bornes min/max par constante ; la détection d'anomalies les applique
// à la place des valeurs par défaut.

import prisma from '../../config/database';
import { THRESHOLDS } from '../../utils/vitals';

export interface ThresholdDto {
  heartRateMin?: number | null;
  heartRateMax?: number | null;
  temperatureMax?: number | null;
  spO2Min?: number | null;
}

export class ThresholdsService {
  /** Seuils d'un patient (threshold = null s'il utilise les valeurs par défaut). */
  async getForPatient(patientId: string) {
    const patient = await prisma.patient.findUnique({ where: { id: patientId } });
    if (!patient) throw new Error('Patient introuvable');
    const threshold = await prisma.vitalThreshold.findUnique({ where: { patientId } });
    return { threshold, defaults: THRESHOLDS };
  }

  /** Seuils du patient connecté. */
  async getForPatientUser(userId: string) {
    const patient = await prisma.patient.findFirst({ where: { userId } });
    if (!patient) throw new Error('Patient introuvable');
    return this.getForPatient(patient.id);
  }

  /** Le médecin définit / modifie les seuils d'un patient (UC28). */
  async upsert(doctorUserId: string, patientId: string, dto: ThresholdDto) {
    const doctor = await prisma.doctor.findFirst({ where: { userId: doctorUserId } });
    if (!doctor) throw new Error('Médecin introuvable');
    const patient = await prisma.patient.findUnique({ where: { id: patientId } });
    if (!patient) throw new Error('Patient introuvable');

    const data = {
      heartRateMin: dto.heartRateMin ?? null,
      heartRateMax: dto.heartRateMax ?? null,
      temperatureMax: dto.temperatureMax ?? null,
      spO2Min: dto.spO2Min ?? null,
      doctorId: doctor.id,
    };

    return prisma.vitalThreshold.upsert({
      where: { patientId },
      update: data,
      create: { patientId, ...data },
    });
  }

  /** Réinitialise aux valeurs par défaut (supprime la personnalisation). */
  async reset(patientId: string) {
    await prisma.vitalThreshold.deleteMany({ where: { patientId } });
    return { reset: true };
  }
}
