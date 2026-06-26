// src/modules/medication/medication.routes.ts

import { Router } from 'express';
import {
  getToday,
  postIntake,
  getMyAdherence,
  getPatientAdherence,
} from './medication.controller';
import { authenticate, requireRole } from '../../middleware/auth.middleware';

const router = Router();

router.use(authenticate);

// Patient : suivi quotidien
router.get('/today', requireRole('PATIENT'), getToday);
router.post('/intake', requireRole('PATIENT'), postIntake);
router.get('/adherence/me', requireRole('PATIENT'), getMyAdherence);

// Médecin / admin : observance d'un patient
router.get(
  '/adherence/:patientId',
  requireRole('DOCTOR', 'ADMIN', 'SUPER_ADMIN'),
  getPatientAdherence
);

export default router;
