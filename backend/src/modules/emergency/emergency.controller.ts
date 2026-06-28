// src/modules/emergency/emergency.controller.ts

import { Request, Response } from 'express';
import { EmergencyService, SosDto, ContactDto } from './emergency.service';
import { sendSuccess, sendError } from '../../utils/response';

const service = new EmergencyService();

export const triggerSos = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.triggerSos(req.user!.userId, req.body as SosDto);
    sendSuccess(res, data, 'Alerte d\u2019urgence envoyée', 201);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const getMyAlerts = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.myAlerts(req.user!.userId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const getDoctorAlerts = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.forDoctor(req.user!.userId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const resolveAlert = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.resolve(req.params.id);
    sendSuccess(res, data, 'Urgence résolue');
  } catch (error) {
    sendError(res, (error as Error).message);
  }
};

export const listContacts = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.listContacts(req.user!.userId);
    sendSuccess(res, data);
  } catch (error) {
    sendError(res, (error as Error).message, 500);
  }
};

export const addContact = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.addContact(req.user!.userId, req.body as ContactDto);
    sendSuccess(res, data, 'Contact ajouté', 201);
  } catch (error) {
    sendError(res, (error as Error).message);
  }
};

export const deleteContact = async (req: Request, res: Response): Promise<void> => {
  try {
    const data = await service.deleteContact(req.user!.userId, req.params.id);
    sendSuccess(res, data, 'Contact supprimé');
  } catch (error) {
    sendError(res, (error as Error).message);
  }
};
