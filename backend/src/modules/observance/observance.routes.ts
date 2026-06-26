import { Router } from 'express';
import { authenticate, requireRole } from '../../middleware/auth.middleware';
import {
  createPlan,
  getPatientPlans,
  getMyPlans,
  logMedication,
  getPlanLogs,
  getObservanceRate,
  getAllPatientsRates,
} from './observance.controller';

const router = Router();
router.use(authenticate);

// Médecin : créer un plan de prise
router.post('/plans', requireRole('DOCTOR'), createPlan);

// Médecin : plans d'un patient
router.get('/plans/patient/:patientId', requireRole('DOCTOR', 'ADMIN', 'SUPER_ADMIN'), getPatientPlans);

// Médecin : taux d'observance de tous ses patients
router.get('/rates/all', requireRole('DOCTOR'), getAllPatientsRates);

// Médecin : taux d'un patient précis
router.get('/rate/patient/:patientId', requireRole('DOCTOR', 'ADMIN', 'SUPER_ADMIN'), getObservanceRate);

// Patient : ses propres plans actifs
router.get('/plans/mine', requireRole('PATIENT'), getMyPlans);

// Patient : enregistrer une prise
router.post('/logs', requireRole('PATIENT'), logMedication);

// Patient/Médecin : logs d'un plan
router.get('/logs/plan/:planId', getPlanLogs);

// Patient : son propre taux d'observance
router.get('/rate/mine', requireRole('PATIENT'), getObservanceRate);

export default router;
