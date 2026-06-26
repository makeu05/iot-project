// src/modules/ai/ai.routes.ts

import { Router } from 'express';
import {
  getPatientSummary,
  getDraftRecommendation,
  postAssistant,
  postExplain,
} from './ai.controller';
import { authenticate, requireRole } from '../../middleware/auth.middleware';

const router = Router();

router.use(authenticate);

// Côté médecin
router.get('/doctor/patient-summary/:patientId', requireRole('DOCTOR'), getPatientSummary);
router.post('/doctor/draft-recommendation', requireRole('DOCTOR'), getDraftRecommendation);

// Côté patient
router.post('/patient/assistant', requireRole('PATIENT'), postAssistant);
router.post('/patient/explain', requireRole('PATIENT'), postExplain);

export default router;
