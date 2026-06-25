import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  console.log('Seeding database...');

  const hash = (pw: string) => bcrypt.hash(pw, 12);

  // ── Super Admin ──────────────────────────────────────────────────────────
  const superAdminPw = await hash('superadmin123');
  const superAdmin = await prisma.user.upsert({
    where: { email: 'superadmin@camerhealth.cm' },
    update: {},
    create: {
      email: 'superadmin@camerhealth.cm',
      password: superAdminPw,
      role: 'SUPER_ADMIN',
      isValidated: true,
      admin: { create: { name: 'Super Administrateur' } },
    },
  });
  console.log('✅ Super Admin:', superAdmin.email);

  // ── Médecin validé ───────────────────────────────────────────────────────
  const doctorPw = await hash('doctor123');
  const doctor1 = await prisma.user.upsert({
    where: { email: 'dr.mbetsi@camerhealth.cm' },
    update: {},
    create: {
      email: 'dr.mbetsi@camerhealth.cm',
      password: doctorPw,
      role: 'DOCTOR',
      isValidated: true,
      doctor: {
        create: {
          firstName: 'Lindsey',
          lastName: 'Mbetsi',
          specialization: 'Cardiologue',
          phone: '+237690555001',
          address: 'Yaoundé, Bastos',
          yearsExperience: 8,
          rating: 4.8,
          description: 'Cardiologue expérimenté spécialisé dans la télémédecine.',
        },
      },
    },
  });
  console.log('✅ Doctor:', doctor1.email);

  // ── Médecin en attente ───────────────────────────────────────────────────
  await prisma.user.upsert({
    where: { email: 'dr.pending@camerhealth.cm' },
    update: {},
    create: {
      email: 'dr.pending@camerhealth.cm',
      password: doctorPw,
      role: 'DOCTOR',
      isValidated: false,
      doctor: {
        create: {
          firstName: 'Jean',
          lastName: 'Nkoa',
          specialization: 'Pneumologue',
          phone: '+237690555002',
          yearsExperience: 5,
          rating: 0,
        },
      },
    },
  });
  console.log('⏳ Pending Doctor: dr.pending@camerhealth.cm');

  // ── Patient démo ─────────────────────────────────────────────────────────
  const patientPw = await hash('patient123');
  const patient1 = await prisma.user.upsert({
    where: { email: 'patient.demo@camerhealth.cm' },
    update: {},
    create: {
      email: 'patient.demo@camerhealth.cm',
      password: patientPw,
      role: 'PATIENT',
      isValidated: true,
      patient: {
        create: {
          firstName: 'Marie',
          lastName: 'Fouda',
          phone: '+237670111222',
          address: 'Yaoundé, Melen',
          dateOfBirth: new Date('1990-05-15'),
          gender: 'Femme',
          bloodGroup: 'B+',
          height: 168,
          weight: 62,
        },
      },
    },
  });
  console.log('✅ Patient:', patient1.email);

  // ── Assignation patient → médecin ────────────────────────────────────────
  const doctorRecord = await prisma.doctor.findFirst({ where: { userId: doctor1.id } });
  const patientRecord = await prisma.patient.findFirst({ where: { userId: patient1.id } });
  if (doctorRecord && patientRecord) {
    await prisma.patient.update({
      where: { id: patientRecord.id },
      data: { assignedDoctorId: doctorRecord.id },
    });
    console.log('✅ Patient assigné au médecin');

    // ── Antécédents médicaux ───────────────────────────────────────────────
    const existing = await prisma.medicalHistory.findFirst({ where: { patientId: patientRecord.id } });
    if (!existing) {
      await prisma.medicalHistory.create({
        data: {
          patientId: patientRecord.id,
          allergies: 'Pénicilline, Aspirine',
          chronicDiseases: 'Hypertension artérielle légère',
          medications: 'Amlodipine 5mg/jour',
          surgeries: 'Appendicectomie (2015)',
          familyHistory: 'Diabète (mère), Hypertension (père)',
          notes: 'Patiente suivie pour COVID-19 long. Fatigue persistante.',
        },
      });
      console.log('✅ Antécédents médicaux créés');
    }

    // ── Signes vitaux (30 mesures sur 30 jours) ────────────────────────────
    const vitalCount = await prisma.vitalSign.count({ where: { patientId: patientRecord.id } });
    if (vitalCount === 0) {
      const vitals = [];
      const now = new Date();
      for (let i = 29; i >= 0; i--) {
        const d = new Date(now);
        d.setDate(d.getDate() - i);
        d.setHours(8 + Math.floor(Math.random() * 4), Math.floor(Math.random() * 60));

        // Simuler une légère dégradation vers j-5 (pour déclencher des alertes réalistes)
        const anomalyDay = i <= 5;
        vitals.push({
          patientId: patientRecord.id,
          heartRate: anomalyDay
            ? 95 + Math.round(Math.random() * 30)   // 95–125 (élevé)
            : 65 + Math.round(Math.random() * 20),   // 65–85 (normal)
          temperature: anomalyDay
            ? 37.8 + Math.random() * 0.8             // 37.8–38.6 (fièvre)
            : 36.5 + Math.random() * 0.6,            // 36.5–37.1 (normal)
          spO2: anomalyDay
            ? 92 + Math.random() * 2                 // 92–94 (bas)
            : 96 + Math.random() * 3,                // 96–99 (normal)
          steps: 2000 + Math.round(Math.random() * 6000),
          source: 'watch_simulated',
          timestamp: d,
        });
      }
      await prisma.vitalSign.createMany({ data: vitals });
      console.log('✅ 30 mesures vitales créées');
    }

    // ── Alertes (2 alertes récentes) ──────────────────────────────────────
    const alertCount = await prisma.alert.count({ where: { patientId: patientRecord.id } });
    if (alertCount === 0) {
      const alertDate1 = new Date(); alertDate1.setDate(alertDate1.getDate() - 3);
      const alertDate2 = new Date(); alertDate2.setDate(alertDate2.getDate() - 1);
      await prisma.alert.createMany({
        data: [
          {
            patientId: patientRecord.id,
            type: 'HIGH_TEMPERATURE',
            message: 'Température élevée détectée : 38.4°C (seuil : 38.0°C)',
            severity: 'MEDIUM',
            isRead: false,
            createdAt: alertDate1,
          },
          {
            patientId: patientRecord.id,
            type: 'LOW_SPO2',
            message: 'Saturation en oxygène basse : 92% (seuil minimum : 94%)',
            severity: 'HIGH',
            isRead: false,
            createdAt: alertDate2,
          },
        ],
      });
      console.log('✅ 2 alertes créées');
    }

    // ── Recommandation du médecin ─────────────────────────────────────────
    const recCount = await prisma.recommendation.count({ where: { patientId: patientRecord.id } });
    if (recCount === 0 && doctorRecord) {
      const recDate = new Date(); recDate.setDate(recDate.getDate() - 1);
      await prisma.recommendation.create({
        data: {
          patientId: patientRecord.id,
          doctorId: doctorRecord.id,
          message: 'La SpO2 étant basse, je vous recommande de vous reposer et d\'éviter tout effort physique intense. Hydratez-vous régulièrement. Si la valeur descend sous 90%, consultez en urgence.',
          isRead: false,
          createdAt: recDate,
        },
      });
      console.log('✅ Recommandation créée');
    }

    // ── Ordonnance démo ───────────────────────────────────────────────────
    const prescCount = await prisma.prescription.count({ where: { patientId: patientRecord.id } });
    if (prescCount === 0 && doctorRecord) {
      const crypto = await import('crypto');
      const prescDate = new Date(); prescDate.setDate(prescDate.getDate() - 2);
      const diagText = 'COVID-19 long — fatigue et saturation basse';
      const sig = crypto
        .createHmac('sha256', process.env.JWT_SECRET || 'secret')
        .update(`${doctorRecord.id}:${patientRecord.id}:${prescDate.toISOString()}`)
        .digest('hex');

      const prescription = await prisma.prescription.create({
        data: {
          patientId: patientRecord.id,
          doctorId: doctorRecord.id,
          diagnosis: diagText,
          notes: 'Prendre les médicaments après les repas. Repos recommandé.',
          durationDays: 7,
          signature: sig,
          createdAt: prescDate,
          items: {
            create: [
              {
                medication: 'Paracétamol 1000mg',
                dosage: '1 comprimé',
                frequency: '3 fois par jour',
                duration: '5 jours',
                instructions: 'Espacer de 6h minimum entre deux prises',
              },
              {
                medication: 'Vitamine C 1000mg',
                dosage: '1 comprimé effervescent',
                frequency: '1 fois par jour',
                duration: '30 jours',
                instructions: 'À dissoudre dans un verre d\'eau',
              },
              {
                medication: 'Zinc 15mg',
                dosage: '1 comprimé',
                frequency: '1 fois par jour',
                duration: '30 jours',
                instructions: 'Prendre le matin avec le petit-déjeuner',
              },
            ],
          },
        },
      });
      console.log('✅ Ordonnance démo créée (id:', prescription.id, ')');
    }
  }

  console.log('\n✅ Seed complet !\n');
  console.log('Comptes de test :');
  console.log('  Super Admin : superadmin@camerhealth.cm  /  superadmin123');
  console.log('  Médecin     : dr.mbetsi@camerhealth.cm   /  doctor123');
  console.log('  Patient     : patient.demo@camerhealth.cm /  patient123');
  console.log('  Médecin att.: dr.pending@camerhealth.cm  /  doctor123 (validation requise)');
}

main().catch(console.error).finally(() => prisma.$disconnect());
