// src/modules/medication/medication.service.ts
//
// Observance médicamenteuse (Module 8). Suivi quotidien des prises à partir des
// items d'ordonnance encore dans leur fenêtre de traitement, et calcul d'un
// taux d'observance pour le médecin.

import prisma from '../../config/database';

type IntakeStatus = 'TAKEN' | 'SKIPPED';

const DEFAULT_DURATION_DAYS = 30;
const DAY_MS = 24 * 60 * 60 * 1000;

function todayStr(): string {
  return new Date().toISOString().slice(0, 10); // "YYYY-MM-DD"
}

export class MedicationService {
  private async patientFromUser(userId: string) {
    const patient = await prisma.patient.findFirst({ where: { userId } });
    if (!patient) throw new Error('Patient introuvable');
    return patient;
  }

  /** Items d'ordonnance encore actifs (dans la fenêtre createdAt → +durée). */
  private async activeItems(patientId: string) {
    const prescriptions = await prisma.prescription.findMany({
      where: { patientId },
      include: { items: true },
      orderBy: { createdAt: 'desc' },
    });
    const now = Date.now();
    const result: { item: any; start: number; duration: number }[] = [];
    for (const p of prescriptions) {
      const start = new Date(p.createdAt).getTime();
      const duration = p.durationDays ?? DEFAULT_DURATION_DAYS;
      if (now <= start + duration * DAY_MS) {
        for (const item of p.items) result.push({ item, start, duration });
      }
    }
    return result;
  }

  /** Médicaments du jour pour le patient connecté + statut de prise du jour. */
  async today(userId: string) {
    const patient = await this.patientFromUser(userId);
    const items = await this.activeItems(patient.id);
    const ids = items.map((x) => x.item.id);

    const intakes = ids.length
      ? await prisma.medicationIntake.findMany({
          where: { prescriptionItemId: { in: ids }, scheduledDate: todayStr() },
        })
      : [];
    const byItem = new Map<string, string>(
      intakes.map((i: any) => [i.prescriptionItemId, i.status])
    );

    return items.map((x) => ({
      prescriptionItemId: x.item.id,
      medication: x.item.medication,
      dosage: x.item.dosage,
      frequency: x.item.frequency,
      instructions: x.item.instructions,
      status: byItem.get(x.item.id) ?? null, // null = pas encore renseigné aujourd'hui
    }));
  }

  /** Enregistre (ou met à jour) la prise du jour pour un médicament. */
  async logIntake(userId: string, prescriptionItemId: string, status: IntakeStatus) {
    const patient = await this.patientFromUser(userId);
    const item = await prisma.prescriptionItem.findUnique({
      where: { id: prescriptionItemId },
      include: { prescription: true },
    });
    if (!item || item.prescription.patientId !== patient.id) {
      throw new Error('Médicament introuvable');
    }
    const date = todayStr();
    const takenAt = status === 'TAKEN' ? new Date() : null;
    return prisma.medicationIntake.upsert({
      where: {
        prescriptionItemId_scheduledDate: { prescriptionItemId, scheduledDate: date },
      },
      update: { status, takenAt },
      create: { patientId: patient.id, prescriptionItemId, scheduledDate: date, status, takenAt },
    });
  }

  /** Taux d'observance d'un patient (doses prises / doses attendues). */
  async adherenceForPatient(patientId: string) {
    const prescriptions = await prisma.prescription.findMany({
      where: { patientId },
      include: { items: true },
    });
    const now = Date.now();
    let expected = 0;
    for (const p of prescriptions) {
      const start = new Date(p.createdAt).getTime();
      const duration = p.durationDays ?? DEFAULT_DURATION_DAYS;
      const end = start + duration * DAY_MS;
      const elapsed = Math.min(
        Math.floor((Math.min(now, end) - start) / DAY_MS) + 1,
        duration
      );
      if (elapsed > 0) expected += elapsed * p.items.length;
    }
    const taken = await prisma.medicationIntake.count({
      where: { patientId, status: 'TAKEN' },
    });
    const rate = expected > 0 ? Math.round((taken / expected) * 100) : null;
    return { adherence: rate, expectedDoses: expected, takenDoses: taken };
  }

  async adherenceForPatientUser(userId: string) {
    const patient = await this.patientFromUser(userId);
    return this.adherenceForPatient(patient.id);
  }
}
