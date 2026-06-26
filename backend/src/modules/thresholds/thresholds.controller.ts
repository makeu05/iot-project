// src/modules/thresholds/thresholds.controller.ts

import { Request, Response } from 'express';
import { ThresholdsService, ThresholdDto } from './thresholds.service';
import { sendSuccess, sendError } from '../../utils/response';

const service = new ThresholdsService();

export const getPatientThresholds = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.getForPatient(req.params.patientId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 404);
  }
};

export const getMyThresholds = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.getForPatientUser(req.user!.userId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 404);
  }
};

export const upsertThresholds = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.upsert(
      req.user!.userId,
      req.params.patientId,
      req.body as ThresholdDto
    );
    sendSuccess(res, data, 'Seuils enregistrés');
  } catch (error) {
    sendError(res, (error as Error).message);
  }
};

export const resetThresholds = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.reset(req.params.patientId);
    sendSuccess(res, data, 'Seuils réinitialisés');
  } catch (error) {
    sendError(res, (error as Error).message);
  }
};
