import { Request, Response } from 'express';
import prisma from '../../config/database';
import { sendSuccess, sendError } from '../../utils/response';

// ---------- MÉDECIN : créer un plan de prise ----------
export const createPlan = async (req: Request, res: Response): Promise<void> => {
  try {
    const doctor = await prisma.doctor.findUnique({ where: { userId: req.user!.userId } });
    if (!doctor) { sendError(res, 'Médecin introuvable', 404); return; }

    const { patientId, medication, dosage, frequency, scheduledTimes, startDate, endDate, instructions } = req.body;

    const plan = await prisma.medicationPlan.create({
      data: {
        patientId,
        doctorId: doctor.id,
        medication,
        dosage,
        frequency,
        scheduledTimes: scheduledTimes ?? [],
        startDate: new Date(startDate),
        endDate: endDate ? new Date(endDate) : null,
        instructions,
      },
      include: { patient: { select: { firstName: true, lastName: true } } },
    });
    sendSuccess(res, plan, 'Plan de prise créé', 201);
  } catch (e) {
    sendError(res, (e as Error).message);
  }
};

// ---------- MÉDECIN : plans d'un patient ----------
export const getPatientPlans = async (req: Request, res: Response): Promise<void> => {
  try {
    const plans = await prisma.medicationPlan.findMany({
      where: { patientId: req.params.patientId },
      include: { _count: { select: { logs: true } } },
      orderBy: { createdAt: 'desc' },
    });
    sendSuccess(res, plans);
  } catch (e) {
    sendError(res, (e as Error).message, 500);
  }
};

// ---------- PATIENT : ses propres plans ----------
export const getMyPlans = async (req: Request, res: Response): Promise<void> => {
  try {
    const patient = await prisma.patient.findUnique({ where: { userId: req.user!.userId } });
    if (!patient) { sendError(res, 'Patient introuvable', 404); return; }

    const plans = await prisma.medicationPlan.findMany({
      where: { patientId: patient.id, isActive: true },
      include: {
        doctor: { select: { firstName: true, lastName: true } },
        _count: { select: { logs: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
    sendSuccess(res, plans);
  } catch (e) {
    sendError(res, (e as Error).message, 500);
  }
};

// ---------- PATIENT : enregistrer une prise ----------
export const logMedication = async (req: Request, res: Response): Promise<void> => {
  try {
    const patient = await prisma.patient.findUnique({ where: { userId: req.user!.userId } });
    if (!patient) { sendError(res, 'Patient introuvable', 404); return; }

    const { planId, scheduledAt, status, notes } = req.body;

    const plan = await prisma.medicationPlan.findFirst({ where: { id: planId, patientId: patient.id } });
    if (!plan) { sendError(res, 'Plan introuvable', 404); return; }

    const log = await prisma.medicationLog.create({
      data: {
        planId,
        patientId: patient.id,
        scheduledAt: new Date(scheduledAt),
        takenAt: status === 'TAKEN' ? new Date() : null,
        status,
        notes,
      },
    });
    sendSuccess(res, log, 'Prise enregistrée', 201);
  } catch (e) {
    sendError(res, (e as Error).message);
  }
};

// ---------- Logs d'un plan ----------
export const getPlanLogs = async (req: Request, res: Response): Promise<void> => {
  try {
    const logs = await prisma.medicationLog.findMany({
      where: { planId: req.params.planId },
      orderBy: { scheduledAt: 'desc' },
    });
    sendSuccess(res, logs);
  } catch (e) {
    sendError(res, (e as Error).message, 500);
  }
};

// ---------- Taux d'observance d'un patient ----------
export const getObservanceRate = async (req: Request, res: Response): Promise<void> => {
  try {
    let patientId: string;

    if (req.params.patientId) {
      patientId = req.params.patientId;
    } else {
      const patient = await prisma.patient.findUnique({ where: { userId: req.user!.userId } });
      if (!patient) { sendError(res, 'Patient introuvable', 404); return; }
      patientId = patient.id;
    }

    const [total, taken, late] = await Promise.all([
      prisma.medicationLog.count({ where: { patientId } }),
      prisma.medicationLog.count({ where: { patientId, status: 'TAKEN' } }),
      prisma.medicationLog.count({ where: { patientId, status: 'LATE' } }),
    ]);

    const taux = total === 0 ? 0 : Math.round(((taken + late) / total) * 100);

    const plans = await prisma.medicationPlan.findMany({
      where: { patientId, isActive: true },
      select: { id: true, medication: true, frequency: true },
    });

    sendSuccess(res, { taux, total, taken, late, missed: total - taken - late, plans });
  } catch (e) {
    sendError(res, (e as Error).message, 500);
  }
};

// ---------- MÉDECIN : taux de tous ses patients ----------
export const getAllPatientsRates = async (req: Request, res: Response): Promise<void> => {
  try {
    const doctor = await prisma.doctor.findUnique({
      where: { userId: req.user!.userId },
      include: { patients: { select: { id: true, firstName: true, lastName: true } } },
    });
    if (!doctor) { sendError(res, 'Médecin introuvable', 404); return; }

    const rates = await Promise.all(
      doctor.patients.map(async (p) => {
        const total = await prisma.medicationLog.count({ where: { patientId: p.id } });
        const taken = await prisma.medicationLog.count({ where: { patientId: p.id, status: 'TAKEN' } });
        const late  = await prisma.medicationLog.count({ where: { patientId: p.id, status: 'LATE' } });
        const activePlans = await prisma.medicationPlan.count({ where: { patientId: p.id, isActive: true } });
        const taux = total === 0 ? null : Math.round(((taken + late) / total) * 100);
        return { ...p, taux, activePlans };
      })
    );

    sendSuccess(res, rates);
  } catch (e) {
    sendError(res, (e as Error).message, 500);
  }
};
