// src/modules/thresholds/thresholds.routes.ts

import { Router } from 'express';
import {
  getPatientThresholds,
  getMyThresholds,
  upsertThresholds,
  resetThresholds,
} from './thresholds.controller';
import { authenticate, requireRole } from '../../middleware/auth.middleware';

const router = Router();

router.use(authenticate);

// Patient : consulter ses propres seuils
router.get('/me', requireRole('PATIENT'), getMyThresholds);

// Médecin / admin : consulter les seuils d'un patient
router.get(
  '/patient/:patientId',
  requireRole('DOCTOR', 'ADMIN', 'SUPER_ADMIN'),
  getPatientThresholds
);

// Médecin : définir / modifier / réinitialiser les seuils (UC28)
router.put('/patient/:patientId', requireRole('DOCTOR'), upsertThresholds);
router.delete('/patient/:patientId', requireRole('DOCTOR'), resetThresholds);

export default router;
