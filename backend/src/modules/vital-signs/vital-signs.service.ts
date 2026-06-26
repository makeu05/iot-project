import prisma from '../../config/database';
import { checkVitalAnomalies } from '../../utils/vitals';
import { emitToUser } from '../../socket/socket';
import { genererPdfRapportVitaux } from './vital-signs-pdf';

export interface CreateVitalSignDto {
  heartRate?: number;
  temperature?: number;
  spO2?: number;
  steps?: number;
  source?: string;
  deviceId?: string;
  timestamp?: string;
}

export class VitalSignsService {
  async create(patientId: string, dto: CreateVitalSignDto) {
    const patient = await prisma.patient.findUnique({
      where: { id: patientId },
      include: {
        assignedDoctor: { select: { userId: true } },
        threshold: true,
      },
    });
    if (!patient) throw new Error('Patient introuvable');
 
    const vitalSign = await prisma.vitalSign.create({
      data: {
        patientId,
        heartRate: dto.heartRate,
        temperature: dto.temperature,
        spO2: dto.spO2,
        steps: dto.steps,
        source: dto.source || 'manual',
        deviceId: dto.deviceId,
        timestamp: dto.timestamp ? new Date(dto.timestamp) : new Date(),
      },
    });
 
    // Détection d'anomalies + création d'alertes (selon les seuils personnalisés du patient)
    const anomalies = checkVitalAnomalies(
      dto.heartRate,
      dto.temperature,
      dto.spO2,
      patient.threshold ? {
        heartRateMin: patient.threshold?.heartRateMin ?? null,
        heartRateMax: patient.threshold?.heartRateMax ?? null,
        temperatureMax: patient.threshold?.temperatureMax ?? null,
        spO2Min: patient.threshold?.spO2Min ?? null,
      } : null
    );
    for (const anomaly of anomalies) {
      if (anomaly.hasAnomaly && anomaly.type) {
        const alert = await prisma.alert.create({
          data: {
            patientId,
            type: anomaly.type as 'HIGH_TEMPERATURE' | 'LOW_SPO2' | 'ABNORMAL_HEART_RATE' | 'GENERAL',
            message: anomaly.message!,
            severity: anomaly.severity as 'LOW' | 'MEDIUM' | 'HIGH' | 'CRITICAL',
          },
        });
 
        // Notifications temps réel (Module 4 : "notification push au médecin")
        emitToUser(patient.userId, 'new_alert', alert);
        if (patient.assignedDoctor?.userId) {
          emitToUser(patient.assignedDoctor.userId, 'new_alert', alert);
        }
      }
    }
 
    return { vitalSign, anomalies };
  }

  async getHistory(patientId: string, limit = 50, offset = 0) {
    const [data, total] = await Promise.all([
      prisma.vitalSign.findMany({
        where: { patientId },
        orderBy: { timestamp: 'desc' },
        take: limit,
        skip: offset,
      }),
      prisma.vitalSign.count({ where: { patientId } }),
    ]);
    return { data, total, limit, offset };
  }

  async getLatest(patientId: string) {
    return prisma.vitalSign.findFirst({
      where: { patientId },
      orderBy: { timestamp: 'desc' },
    });
  }

  async getStats(patientId: string, days = 7) {
    const since = new Date();
    since.setDate(since.getDate() - days);

    const signs = await prisma.vitalSign.findMany({
      where: { patientId, timestamp: { gte: since } },
      orderBy: { timestamp: 'asc' },
    });

    if (!signs.length) return null;

    const avg = (arr: number[]) => arr.length ? arr.reduce((a, b) => a + b, 0) / arr.length : null;

    const hrValues = signs.map(s => s.heartRate).filter((v): v is number => v !== null);
    const tempValues = signs.map(s => s.temperature).filter((v): v is number => v !== null);
    const spo2Values = signs.map(s => s.spO2).filter((v): v is number => v !== null);

    return {
      heartRate: hrValues.length ? {
        avg: avg(hrValues),
        min: Math.min(...hrValues),
        max: Math.max(...hrValues),
      } : null,
      temperature: tempValues.length ? { avg: avg(tempValues) } : null,
      spO2: spo2Values.length ? { avg: avg(spo2Values) } : null,
      totalSteps: signs.map(s => s.steps ?? 0).reduce((a, b) => a + b, 0),
      records: signs,
    };
  }

  async generateReport(patientId: string, days = 7): Promise<string> {
    const patient = await prisma.patient.findUnique({
      where: { id: patientId },
      include: { user: { select: { email: true } } },
    });
    if (!patient) throw new Error('Patient introuvable');

    const patientName = `${patient.firstName ?? ''} ${patient.lastName ?? ''}`.trim() || patient.user.email;
    const stats = await this.getStats(patientId, days);

    const since = new Date();
    since.setDate(since.getDate() - days);
    const records = await prisma.vitalSign.findMany({
      where: { patientId, timestamp: { gte: since } },
      orderBy: { timestamp: 'desc' },
      take: 50,
    });

    const filePath = await genererPdfRapportVitaux({
      patientName,
      days,
      generatedAt: new Date(),
      stats: stats as any,
      records: records.map(r => ({
        heartRate: r.heartRate,
        temperature: r.temperature,
        spO2: r.spO2,
        steps: r.steps,
        source: r.source,
        timestamp: r.timestamp,
      })),
    });

    return filePath;
  }
}
