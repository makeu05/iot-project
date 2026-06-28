import prisma from '../../config/database';
import { stripUser } from '../../utils/strip-password';

export class DoctorsService {
  async getProfile(userId: string) {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      include: {
        doctor: {
          include: {
            patients: { include: { user: true } },
          },
        },
      },
    });
    if (!user || !user.doctor) throw new Error('Médecin introuvable');
    const { password: _pw, ...safeUser } = user;
    const safePatients = safeUser.doctor!.patients.map(p => ({
      ...p,
      user: stripUser(p.user),
    }));
    return { ...safeUser, doctor: { ...safeUser.doctor!, patients: safePatients } };
  }

  async updateProfile(
    userId: string,
    data: {
      firstName?: string;
      lastName?: string;
      specialization?: string;
      phone?: string;
      address?: string;
      yearsExperience?: number;
      description?: string;
      photoUrl?: string;
    }
  ) {
    const doctor = await prisma.doctor.findFirst({ where: { userId } });
    if (!doctor) throw new Error('Médecin introuvable');
    return prisma.doctor.update({ where: { id: doctor.id }, data });
  }

  async listDoctors(specialization?: string) {
    const doctors = await prisma.doctor.findMany({
      where: {
        user: { isValidated: true },
        ...(specialization
          ? { specialization: { contains: specialization, mode: 'insensitive' } }
          : {}),
      },
      include: { user: true },
      orderBy: { rating: 'desc' },
    });
    return doctors.map(d => ({ ...d, user: stripUser(d.user) }));
  }

  async getDoctorById(doctorId: string) {
    const doctor = await prisma.doctor.findUnique({
      where: { id: doctorId },
      include: {
        user: true,
        patients: { include: { user: true } },
      },
    });
    if (!doctor) throw new Error('Médecin introuvable');
    return {
      ...doctor,
      user: stripUser(doctor.user),
      patients: doctor.patients.map(p => ({ ...p, user: stripUser(p.user) })),
    };
  }

  async getMyPatients(userId: string) {
    const doctor = await prisma.doctor.findFirst({ where: { userId } });
    if (!doctor) throw new Error('Médecin introuvable');

    const patients = await prisma.patient.findMany({
      where: { assignedDoctorId: doctor.id },
      include: {
        user: true,
        vitalSigns: { orderBy: { timestamp: 'desc' }, take: 1 },
        alerts: { where: { isRead: false }, orderBy: { createdAt: 'desc' } },
      },
    });
    return patients.map(p => ({ ...p, user: stripUser(p.user) }));
  }

  async getDashboard(userId: string) {
    const doctor = await prisma.doctor.findFirst({ where: { userId } });
    if (!doctor) throw new Error('Médecin introuvable');

    const since24h = new Date(Date.now() - 24 * 60 * 60 * 1000);
    const since7d  = new Date(Date.now() - 7  * 24 * 60 * 60 * 1000);

    const [patients, rdvEnAttente, alertesCritiques, mesures24h] = await Promise.all([
      prisma.patient.findMany({
        where: { assignedDoctorId: doctor.id },
        include: {
          user: { select: { email: true } },
          vitalSigns: { orderBy: { timestamp: 'desc' }, take: 1 },
          alerts: {
            where: { isRead: false },
            orderBy: { createdAt: 'desc' },
            select: { severity: true, type: true, createdAt: true },
          },
        },
      }),
      prisma.appointment.count({
        where: { doctorId: doctor.id, status: 'PENDING' },
      }),
      prisma.alert.count({
        where: {
          patient: { assignedDoctorId: doctor.id },
          isRead: false,
          severity: { in: ['CRITICAL', 'HIGH'] },
        },
      }),
      prisma.vitalSign.count({
        where: {
          patient: { assignedDoctorId: doctor.id },
          timestamp: { gte: since24h },
        },
      }),
    ]);

    // Calcul du niveau de risque par patient
    const severityScore = (s: string) =>
      ({ CRITICAL: 4, HIGH: 3, MEDIUM: 2, LOW: 1 }[s] ?? 0);

    const patientsAvecRisque = patients.map(p => {
      const maxSeverity = p.alerts.reduce(
        (max, a) => Math.max(max, severityScore(a.severity)),
        0
      );
      const niveauRisque =
        maxSeverity >= 4 ? 'CRITIQUE' :
        maxSeverity >= 3 ? 'ELEVE' :
        maxSeverity >= 1 ? 'MODERE' : 'NORMAL';

      const derniereMesure = p.vitalSigns[0] ?? null;
      const measuredRecently = derniereMesure
        ? new Date(derniereMesure.timestamp) >= since7d
        : false;

      return {
        id: p.id,
        firstName: p.firstName,
        lastName: p.lastName,
        photoUrl: p.photoUrl,
        niveauRisque,
        alertesNonLues: p.alerts.length,
        derniereMesure: derniereMesure
          ? { heartRate: derniereMesure.heartRate, spO2: derniereMesure.spO2, temperature: derniereMesure.temperature, timestamp: derniereMesure.timestamp }
          : null,
        measuredRecently,
      };
    });

    // Tri : CRITIQUE > ELEVE > MODERE > NORMAL
    const ordre = { CRITIQUE: 4, ELEVE: 3, MODERE: 2, NORMAL: 1 };
    patientsAvecRisque.sort(
      (a, b) => (ordre[b.niveauRisque as keyof typeof ordre] ?? 0) -
                (ordre[a.niveauRisque as keyof typeof ordre] ?? 0)
    );

    return {
      stats: {
        totalPatients: patients.length,
        alertesCritiques,
        rdvEnAttente,
        mesures24h,
      },
      patients: patientsAvecRisque,
    };
  }
}
