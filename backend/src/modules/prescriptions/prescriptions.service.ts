// src/modules/prescriptions/prescriptions.service.ts

import crypto from 'crypto';
import prisma from '../../config/database';
import { emitToUser } from '../../socket/socket';
import { genererPdfOrdonnance } from './prescription-pdf';

export interface PrescriptionItemDto {
  medication: string;
  dosage?: string;
  frequency?: string;
  duration?: string;
  instructions?: string;
}

export interface CreatePrescriptionDto {
  patientId: string;
  diagnosis?: string;
  notes?: string;
  durationDays?: number;
  items: PrescriptionItemDto[];
}

export class PrescriptionsService {
  /**
   * Création d'une ordonnance par un médecin :
   * 1. enregistrement + médicaments
   * 2. signature numérique (sceau HMAC-SHA256 du contenu)
   * 3. génération du PDF
   * 4. notification temps réel au patient (socket)
   */
  async create(doctorUserId: string, dto: CreatePrescriptionDto) {
    const doctor = await prisma.doctor.findFirst({ where: { userId: doctorUserId } });
    if (!doctor) throw new Error('Médecin introuvable');

    const patient = await prisma.patient.findUnique({ where: { id: dto.patientId } });
    if (!patient) throw new Error('Patient introuvable');

    if (!dto.items || dto.items.length === 0) {
      throw new Error('Au moins un médicament est requis');
    }

    // 1. Création
    let prescription = await prisma.prescription.create({
      data: {
        doctorId: doctor.id,
        patientId: patient.id,
        diagnosis: dto.diagnosis,
        notes: dto.notes,
        durationDays: dto.durationDays,
        items: {
          create: dto.items.map((i) => ({
            medication: i.medication,
            dosage: i.dosage,
            frequency: i.frequency,
            duration: i.duration,
            instructions: i.instructions,
          })),
        },
      },
      include: { items: true },
    });

    // 2. Signature numérique = sceau d'intégrité du contenu
    const payload = JSON.stringify({
      id: prescription.id,
      doctorId: doctor.id,
      patientId: patient.id,
      items: prescription.items.map((i) => ({
        m: i.medication,
        d: i.dosage,
        f: i.frequency,
        du: i.duration,
      })),
      createdAt: prescription.createdAt,
    });
    const signature = crypto
      .createHmac('sha256', process.env.JWT_SECRET || 'camerhealth-secret')
      .update(payload)
      .digest('hex');

    // 3. PDF
    const pdfUrl = await genererPdfOrdonnance({
      id: prescription.id,
      doctorName: `Dr ${doctor.firstName} ${doctor.lastName}`,
      specialization: doctor.specialization ?? '',
      patientName: `${patient.firstName} ${patient.lastName}`,
      diagnosis: prescription.diagnosis,
      notes: prescription.notes,
      items: prescription.items,
      signature,
      createdAt: prescription.createdAt,
    });

    // MAJ signature + pdfUrl
    prescription = await prisma.prescription.update({
      where: { id: prescription.id },
      data: { signature, pdfUrl },
      include: { items: true },
    });

    // 4. Notification au patient (Module 6 : "notification lors de l'émission")
    emitToUser(patient.userId, 'new_prescription', {
      id: prescription.id,
      doctorName: `Dr ${doctor.firstName} ${doctor.lastName}`,
      createdAt: prescription.createdAt,
    });

    return prescription;
  }

  /** Historique des ordonnances du patient connecté (UC08). */
  async getForPatientUser(patientUserId: string) {
    const patient = await prisma.patient.findFirst({ where: { userId: patientUserId } });
    if (!patient) throw new Error('Patient introuvable');
    return prisma.prescription.findMany({
      where: { patientId: patient.id },
      orderBy: { createdAt: 'desc' },
      include: {
        items: true,
        doctor: { select: { firstName: true, lastName: true, specialization: true } },
      },
    });
  }

  /** Ordonnances d'un patient donné (accès médecin / admin). */
  async getForPatientId(patientId: string) {
    return prisma.prescription.findMany({
      where: { patientId },
      orderBy: { createdAt: 'desc' },
      include: {
        items: true,
        doctor: { select: { firstName: true, lastName: true, specialization: true } },
      },
    });
  }

  async getById(id: string) {
    return prisma.prescription.findUnique({
      where: { id },
      include: {
        items: true,
        doctor: { select: { firstName: true, lastName: true, specialization: true } },
        patient: { select: { firstName: true, lastName: true, userId: true } },
      },
    });
  }
}