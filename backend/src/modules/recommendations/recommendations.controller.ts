// src/modules/recommendations/recommendations.controller.ts

import { Request, Response } from 'express';
import { RecommendationsService } from './recommendations.service';
import { sendSuccess, sendError } from '../../utils/response';

const service = new RecommendationsService();

export const createRecommendation = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.create(req.user!.userId, req.body);
    sendSuccess(res, data, 'Recommandation envoyée', 201);
  } catch (error) {
    sendError(res, (error as Error).message);
  }
};

export const getMyRecommendations = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.getForPatientUser(req.user!.userId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const getPatientRecommendations = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.getForPatientId(req.params.patientId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const markRecommendationRead = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.markAsRead(req.params.id);
    sendSuccess(res, data, 'Recommandation marquée comme lue');
  } catch (error) {
    sendError(res, (error as Error).message);
  }
};