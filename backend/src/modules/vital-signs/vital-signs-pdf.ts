// src/modules/vital-signs/vital-signs-pdf.ts
//
// Génère le rapport PDF des constantes vitales (UC06 du cahier des charges).
// Fichier écrit sous {UPLOAD_DIR}/reports/ et servi via /uploads/reports/.

import PDFDocument from 'pdfkit';
import fs from 'fs';
import path from 'path';

export interface VitalRecord {
  heartRate: number | null;
  temperature: number | null;
  spO2: number | null;
  steps: number | null;
  source: string;
  timestamp: Date;
}

export interface ReportStats {
  heartRate: { avg: number | null; min: number; max: number } | null;
  temperature: { avg: number | null } | null;
  spO2: { avg: number | null } | null;
  totalSteps: number;
}

export interface ReportData {
  patientName: string;
  days: number;
  generatedAt: Date;
  stats: ReportStats | null;
  records: VitalRecord[];
}

const fmt = (v: number | null | undefined, decimals = 0): string => {
  if (v === null || v === undefined) return '--';
  return decimals > 0 ? v.toFixed(decimals) : Math.round(v).toString();
};

const fmtDate = (d: Date): string =>
  new Date(d).toLocaleDateString('fr-FR', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });

export const genererPdfRapportVitaux = (data: ReportData): Promise<string> => {
  return new Promise((resolve, reject) => {
    const uploadRoot = process.env.UPLOAD_DIR || 'uploads';
    const absDir = path.join(process.cwd(), uploadRoot, 'reports');
    fs.mkdirSync(absDir, { recursive: true });

    const ts = Date.now();
    const filename = `rapport_vitaux_${ts}.pdf`;
    const absPath = path.join(absDir, filename);

    const doc = new PDFDocument({ size: 'A4', margin: 50 });
    const stream = fs.createWriteStream(absPath);
    doc.pipe(stream);

    const blue = '#1A73E8';
    const dark = '#202124';
    const grey = '#5F6368';
    const lightGrey = '#9AA0A6';
    const red = '#E53935';
    const orange = '#FB8C00';
    const cyan = '#00ACC1';
    const indigo = '#3949AB';

    // ── En-tête ─────────────────────────────────────────────────────────────
    doc.fontSize(22).fillColor(blue).text('CamerHealth', { align: 'center' });
    doc.fontSize(10).fillColor(grey).text('Suivi des patients à distance — IoT', { align: 'center' });
    doc.moveDown(0.5);
    doc.moveTo(50, doc.y).lineTo(545, doc.y).strokeColor('#E0E0E0').stroke();
    doc.moveDown(0.5);

    doc.fontSize(16).fillColor(dark).text('RAPPORT DE CONSTANTES VITALES', { align: 'center' });
    doc.moveDown(0.5);

    // ── Infos patient / période ──────────────────────────────────────────────
    doc.fontSize(11).fillColor(dark);
    doc.text(`Patient : ${data.patientName}`);
    doc.text(`Période : ${data.days} derniers jours`);
    doc.text(`Généré le : ${fmtDate(data.generatedAt)}`);
    doc.moveDown();

    // ── Résumé statistique ───────────────────────────────────────────────────
    if (data.stats) {
      doc.moveTo(50, doc.y).lineTo(545, doc.y).strokeColor('#E0E0E0').stroke();
      doc.moveDown(0.4);
      doc.fontSize(13).fillColor(blue).text('Résumé statistique');
      doc.moveDown(0.4);

      const s = data.stats;
      const tableY = doc.y;
      const col = [50, 180, 290, 400];

      doc.fontSize(10).fillColor(grey);
      doc.text('Constante', col[0], tableY);
      doc.text('Moyenne', col[1], tableY);
      doc.text('Min', col[2], tableY);
      doc.text('Max', col[3], tableY);
      doc.moveDown(0.2);
      doc.moveTo(50, doc.y).lineTo(545, doc.y).strokeColor('#E0E0E0').stroke();
      doc.moveDown(0.3);

      const row = (label: string, color: string, avg: string, min: string, max: string) => {
        const y = doc.y;
        doc.fontSize(10).fillColor(color).text(label, col[0], y);
        doc.fillColor(dark).text(avg, col[1], y);
        doc.text(min, col[2], y);
        doc.text(max, col[3], y);
        doc.moveDown(0.5);
      };

      if (s.heartRate) {
        row(
          '❤  FC (bpm)',
          red,
          fmt(s.heartRate.avg),
          fmt(s.heartRate.min),
          fmt(s.heartRate.max),
        );
      }
      if (s.temperature) {
        row(
          '🌡  Température (°C)',
          orange,
          fmt(s.temperature.avg, 1),
          '--',
          '--',
        );
      }
      if (s.spO2) {
        row(
          '💨  SpO2 (%)',
          indigo,
          fmt(s.spO2.avg),
          '--',
          '--',
        );
      }
      row(
        '🏃  Pas totaux',
        cyan,
        data.stats.totalSteps.toString(),
        '--',
        '--',
      );

      doc.moveDown(0.5);
    } else {
      doc.fontSize(11).fillColor(grey).text('Aucune donnée disponible pour cette période.');
      doc.moveDown();
    }

    // ── Historique détaillé ──────────────────────────────────────────────────
    if (data.records.length > 0) {
      doc.moveTo(50, doc.y).lineTo(545, doc.y).strokeColor('#E0E0E0').stroke();
      doc.moveDown(0.4);
      doc.fontSize(13).fillColor(blue).text('Historique des mesures');
      doc.moveDown(0.4);

      const hCol = [50, 140, 230, 310, 370, 450];
      doc.fontSize(9).fillColor(grey);
      doc.text('Date', hCol[0], doc.y);
      doc.text('FC (bpm)', hCol[1], doc.y);
      doc.text('Temp (°C)', hCol[2], doc.y);
      doc.text('SpO2 (%)', hCol[3], doc.y);
      doc.text('Pas', hCol[4], doc.y);
      doc.text('Source', hCol[5], doc.y);
      doc.moveDown(0.2);
      doc.moveTo(50, doc.y).lineTo(545, doc.y).strokeColor('#E0E0E0').stroke();
      doc.moveDown(0.2);

      data.records.forEach((r, i) => {
        if (doc.y > doc.page.height - 80) {
          doc.addPage();
          doc.moveDown();
        }
        const y = doc.y;
        doc.fontSize(8).fillColor(i % 2 === 0 ? dark : grey);
        doc.text(fmtDate(r.timestamp), hCol[0], y, { width: 85 });
        doc.text(fmt(r.heartRate), hCol[1], y);
        doc.text(fmt(r.temperature, 1), hCol[2], y);
        doc.text(fmt(r.spO2), hCol[3], y);
        doc.text(r.steps?.toString() ?? '--', hCol[4], y);
        doc.text(r.source, hCol[5], y, { width: 80 });
        doc.moveDown(0.4);
      });
    }

    // ── Pied de page ────────────────────────────────────────────────────────
    doc.fontSize(7).fillColor(lightGrey).text(
      'Document généré automatiquement par CamerHealth. Confidentiel — usage médical uniquement.',
      50,
      doc.page.height - 50,
      { align: 'center', width: doc.page.width - 100 },
    );

    doc.end();
    stream.on('finish', () => resolve(`/uploads/reports/${filename}`));
    stream.on('error', reject);
  });
};
