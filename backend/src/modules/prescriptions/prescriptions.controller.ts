// src/modules/prescriptions/prescriptions.controller.ts

import { Request, Response } from 'express';
import { PrescriptionsService } from './prescriptions.service';
import { sendSuccess, sendError } from '../../utils/response';

const service = new PrescriptionsService();

export const createPrescription = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.create(req.user!.userId, req.body);
    sendSuccess(res, data, 'Ordonnance créée', 201);
  } catch (error) {
    sendError(res, (error as Error).message);
  }
};

export const getMyPrescriptions = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.getForPatientUser(req.user!.userId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const getPatientPrescriptions = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.getForPatientId(req.params.patientId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const getPrescription = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.getById(req.params.id);
    if (!data) {
      sendError(res, 'Ordonnance introuvable', 404);
      return;
    }
    // Contrôle d'accès : patient propriétaire, médecin/admin uniquement
    const user = req.user!;
    const estProprietaire = data.patient?.userId === user.userId;
    const estStaff = ['DOCTOR', 'ADMIN', 'SUPER_ADMIN'].includes(user.role);
    if (!estProprietaire && !estStaff) {
      sendError(res, 'Accès non autorisé', 403);
      return;
    }
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};