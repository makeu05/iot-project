// src/modules/ai/ai.controller.ts

import { Request, Response } from 'express';
import { AiService, ChatTurn } from './ai.service';
import { sendSuccess, sendError } from '../../utils/response';

const service = new AiService();

// --- Médecin ---

export const getPatientSummary = async (req: Request, res: Response): Promise<void> => {
  try {
    const { patientId } = req.params;
    const data = await service.patientSummary(patientId);
    sendSuccess(res, data, 'Synthèse générée');
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const getDraftRecommendation = async (req: Request, res: Response): Promise<void> => {
  try {
    const { patientId, alertId } = req.body as { patientId: string; alertId?: string };
    if (!patientId) return void sendError(res, 'patientId requis', 400);
    const data = await service.draftRecommendation(patientId, alertId);
    sendSuccess(res, data, 'Brouillon généré');
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

// --- Patient ---

export const postAssistant = async (req: Request, res: Response): Promise<void> => {
  try {
    const { message, history } = req.body as { message: string; history?: ChatTurn[] };
    const data = await service.patientAssistant(req.user!.userId, message, history ?? []);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const postExplain = async (req: Request, res: Response): Promise<void> => {
  try {
    const { type, id } = req.body as { type: 'prescription' | 'recommendation'; id: string };
    if (!type || !id) return void sendError(res, 'type et id requis', 400);
    const data = await service.explain(req.user!.userId, type, id);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};
