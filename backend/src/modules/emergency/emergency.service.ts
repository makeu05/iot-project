// src/modules/emergency/emergency.service.ts
//
// Urgence / SOS + géolocalisation (Module 11).
// Le patient déclenche un SOS (avec position si disponible). Le médecin référent
// est notifié en temps réel (Socket.io) et voit l'urgence dans sa liste.

import prisma from '../../config/database';
import { emitToUser } from '../../socket/socket';

export interface SosDto {
  latitude?: number | null;
  longitude?: number | null;
  message?: string;
  type?: 'SOS' | 'CRITICAL';
}

export interface ContactDto {
  name: string;
  phone: string;
  relation?: string;
}

export class EmergencyService {
  /** Le patient déclenche une urgence (UC32). */
  async triggerSos(patientUserId: string, dto: SosDto) {
    const patient = await prisma.patient.findFirst({
      where: { userId: patientUserId },
      include: {
        assignedDoctor: { select: { userId: true } },
        emergencyContacts: true,
      },
    });
    if (!patient) throw new Error('Patient introuvable');

    const alert = await prisma.emergencyAlert.create({
      data: {
        patientId: patient.id,
        type: dto.type === 'CRITICAL' ? 'CRITICAL' : 'SOS',
        latitude: dto.latitude ?? null,
        longitude: dto.longitude ?? null,
        message: dto.message ?? null,
      },
    });

    const payload = {
      ...alert,
      patientName: `${patient.firstName} ${patient.lastName}`.trim(),
    };

    // Notification prioritaire au médecin référent (temps réel).
    if (patient.assignedDoctor?.userId) {
      emitToUser(patient.assignedDoctor.userId, 'emergency_alert', payload);
    }
    // Le patient reçoit aussi l'accusé (utile pour le multi-appareils).
    emitToUser(patientUserId, 'emergency_ack', payload);

    // NB : la notification SMS/push des contacts d'urgence se fera quand ces
    // canaux seront en place (FCM / passerelle SMS). On renvoie leur nombre.
    return { alert, contacts: patient.emergencyContacts };
  }

  /** Historique des urgences du patient connecté. */
  async myAlerts(patientUserId: string) {
    const patient = await prisma.patient.findFirst({ where: { userId: patientUserId } });
    if (!patient) throw new Error('Patient introuvable');
    return prisma.emergencyAlert.findMany({
      where: { patientId: patient.id },
      orderBy: { createdAt: 'desc' },
    });
  }

  /** Urgences des patients suivis par le médecin (ouvertes en premier). */
  async forDoctor(doctorUserId: string) {
    const doctor = await prisma.doctor.findFirst({ where: { userId: doctorUserId } });
    if (!doctor) throw new Error('Médecin introuvable');
    return prisma.emergencyAlert.findMany({
      where: { patient: { assignedDoctorId: doctor.id } },
      orderBy: [{ status: 'asc' }, { createdAt: 'desc' }],
      include: {
        patient: { select: { firstName: true, lastName: true, phone: true } },
      },
    });
  }

  async resolve(id: string) {
    return prisma.emergencyAlert.update({
      where: { id },
      data: { status: 'RESOLVED', resolvedAt: new Date() },
    });
  }

  // ── Contacts d'urgence ────────────────────────────────────────────────────

  async listContacts(patientUserId: string) {
    const patient = await prisma.patient.findFirst({ where: { userId: patientUserId } });
    if (!patient) throw new Error('Patient introuvable');
    return prisma.emergencyContact.findMany({
      where: { patientId: patient.id },
      orderBy: { createdAt: 'desc' },
    });
  }

  async addContact(patientUserId: string, dto: ContactDto) {
    const patient = await prisma.patient.findFirst({ where: { userId: patientUserId } });
    if (!patient) throw new Error('Patient introuvable');
    if (!dto.name || !dto.phone) throw new Error('Nom et téléphone requis');
    return prisma.emergencyContact.create({
      data: {
        patientId: patient.id,
        name: dto.name,
        phone: dto.phone,
        relation: dto.relation ?? null,
      },
    });
  }

  async deleteContact(patientUserId: string, contactId: string) {
    const patient = await prisma.patient.findFirst({ where: { userId: patientUserId } });
    if (!patient) throw new Error('Patient introuvable');
    await prisma.emergencyContact.deleteMany({
      where: { id: contactId, patientId: patient.id },
    });
    return { deleted: true };
  }
}
