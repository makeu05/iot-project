// src/modules/recommendations/recommendations.routes.ts

import { Router } from 'express';
import {
  createRecommendation,
  getMyRecommendations,
  getPatientRecommendations,
  markRecommendationRead,
} from './recommendations.controller';
import { authenticate, requireRole } from '../../middleware/auth.middleware';

const router = Router();

router.use(authenticate);

router.post('/', requireRole('DOCTOR'), createRecommendation);
router.get('/me', requireRole('PATIENT'), getMyRecommendations);
router.get(
  '/patient/:patientId',
  requireRole('DOCTOR', 'ADMIN', 'SUPER_ADMIN'),
  getPatientRecommendations
);
router.patch('/:id/read', requireRole('PATIENT'), markRecommendationRead);

export default router;