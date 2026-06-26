// src/modules/emergency/emergency.routes.ts

import { Router } from 'express';
import {
  triggerSos,
  getMyAlerts,
  getDoctorAlerts,
  resolveAlert,
  listContacts,
  addContact,
  deleteContact,
} from './emergency.controller';
import { authenticate, requireRole } from '../../middleware/auth.middleware';

const router = Router();

router.use(authenticate);

// Contacts d'urgence du patient (placé avant les routes paramétrées)
router.get('/contacts', requireRole('PATIENT'), listContacts);
router.post('/contacts', requireRole('PATIENT'), addContact);
router.delete('/contacts/:id', requireRole('PATIENT'), deleteContact);

// SOS patient (UC32)
router.post('/sos', requireRole('PATIENT'), triggerSos);
router.get('/me', requireRole('PATIENT'), getMyAlerts);

// Côté médecin : urgences des patients suivis (UC33)
router.get('/', requireRole('DOCTOR', 'ADMIN', 'SUPER_ADMIN'), getDoctorAlerts);
router.patch('/:id/resolve', requireRole('DOCTOR', 'ADMIN', 'SUPER_ADMIN'), resolveAlert);

export default router;
