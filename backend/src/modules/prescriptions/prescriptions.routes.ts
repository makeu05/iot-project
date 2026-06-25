// src/modules/prescriptions/prescriptions.routes.ts

import { Router } from 'express';
import {
  createPrescription,
  getMyPrescriptions,
  getPatientPrescriptions,
  getPrescription,
} from './prescriptions.controller';
import { authenticate, requireRole } from '../../middleware/auth.middleware';

const router = Router();

router.use(authenticate);

// Médecin : créer une ordonnance (UC16)
router.post('/', requireRole('DOCTOR'), createPrescription);

// Patient : ses propres ordonnances (UC08)
router.get('/me', requireRole('PATIENT'), getMyPrescriptions);

// Médecin / admin : ordonnances d'un patient donné
router.get(
  '/patient/:patientId',
  requireRole('DOCTOR', 'ADMIN', 'SUPER_ADMIN'),
  getPatientPrescriptions
);

// Détail d'une ordonnance (contrôle d'accès dans le contrôleur)
router.get('/:id', getPrescription);

export default router;

/* ------------------------------------------------------------------
   À AJOUTER DANS src/app.ts :

   import prescriptionsRoutes from './modules/prescriptions/prescriptions.routes';
   ...
   app.use('/api/prescriptions', prescriptionsRoutes);
-------------------------------------------------------------------*/