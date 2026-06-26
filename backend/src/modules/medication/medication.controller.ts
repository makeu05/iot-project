// src/modules/medication/medication.controller.ts

import { Request, Response } from 'express';
import { MedicationService } from './medication.service';
import { sendSuccess, sendError } from '../../utils/response';

const service = new MedicationService();

export const getToday = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.today(req.user!.userId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const postIntake = async (req: Request, res: Response): Promise<void> => {
  try {
    const { prescriptionItemId, status } = req.body as {
      prescriptionItemId: string;
      status: 'TAKEN' | 'SKIPPED';
    };
    if (!prescriptionItemId || !status) {
      return void sendError(res, 'prescriptionItemId et status requis', 400);
    }
    const data = await service.logIntake(req.user!.userId, prescriptionItemId, status);
    sendSuccess(res, data, 'Prise enregistrée');
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const getMyAdherence = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.adherenceForPatientUser(req.user!.userId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const getPatientAdherence = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.adherenceForPatient(req.params.patientId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};
