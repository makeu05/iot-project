// src/modules/prescriptions/prescription-pdf.ts
//
// Génère le PDF d'une ordonnance (Module 6 du cahier des charges).
// Le fichier est écrit sous {UPLOAD_DIR}/prescriptions/ et servi via /uploads.
//
// Dépendances : npm install pdfkit && npm install -D @types/pdfkit

import PDFDocument from 'pdfkit';
import fs from 'fs';
import path from 'path';

export interface PdfItem {
  medication: string;
  dosage?: string | null;
  frequency?: string | null;
  duration?: string | null;
  instructions?: string | null;
}

export interface PdfData {
  id: string;
  doctorName: string;
  specialization: string;
  patientName: string;
  diagnosis?: string | null;
  notes?: string | null;
  items: PdfItem[];
  signature: string;
  createdAt: Date;
}

export const genererPdfOrdonnance = (data: PdfData): Promise<string> => {
  return new Promise((resolve, reject) => {
    const uploadRoot = process.env.UPLOAD_DIR || 'uploads';
    const absDir = path.join(process.cwd(), uploadRoot, 'prescriptions');
    fs.mkdirSync(absDir, { recursive: true });

    const filename = `ordonnance_${data.id}.pdf`;
    const absPath = path.join(absDir, filename);

    const doc = new PDFDocument({ size: 'A4', margin: 50 });
    const stream = fs.createWriteStream(absPath);
    doc.pipe(stream);

    // En-tête
    doc.fontSize(20).fillColor('#1A73E8').text('CamerHealth');
    doc.fontSize(10).fillColor('#5F6368').text('Suivi des patients à distance');
    doc.moveDown();
    doc.fontSize(16).fillColor('#202124').text('ORDONNANCE MÉDICALE', { align: 'center' });
    doc.moveDown();

    // Médecin / patient / date
    const dateStr = new Date(data.createdAt).toLocaleDateString('fr-FR', {
      day: '2-digit',
      month: 'long',
      year: 'numeric',
    });
    doc.fontSize(11).fillColor('#202124');
    doc.text(`Médecin : ${data.doctorName}${data.specialization ? ' — ' + data.specialization : ''}`);
    doc.text(`Patient : ${data.patientName}`);
    doc.text(`Date : ${dateStr}`);
    if (data.diagnosis) doc.text(`Diagnostic : ${data.diagnosis}`);
    doc.moveDown();

    // Médicaments
    doc.fontSize(13).fillColor('#1A73E8').text('Prescription');
    doc.moveDown(0.5);
    doc.fontSize(11).fillColor('#202124');
    data.items.forEach((it, i) => {
      doc.font('Helvetica-Bold').text(`${i + 1}. ${it.medication}`);
      doc.font('Helvetica');
      const lignes: string[] = [];
      if (it.dosage) lignes.push(`Posologie : ${it.dosage}`);
      if (it.frequency) lignes.push(`Fréquence : ${it.frequency}`);
      if (it.duration) lignes.push(`Durée : ${it.duration}`);
      if (lignes.length) doc.text('    ' + lignes.join('   |   '));
      if (it.instructions) {
        doc.fillColor('#5F6368').text('    ' + it.instructions);
        doc.fillColor('#202124');
      }
      doc.moveDown(0.4);
    });

    if (data.notes) {
      doc.moveDown(0.5);
      doc.fontSize(11).fillColor('#5F6368').text(`Notes : ${data.notes}`);
      doc.fillColor('#202124');
    }

    // Signature numérique
    doc.moveDown(2);
    doc.fontSize(11).fillColor('#202124').text(data.doctorName, { align: 'right' });
    doc.fontSize(7).fillColor('#5F6368').text('Signature numérique (HMAC-SHA256) :', { align: 'right' });
    doc.fontSize(7).text(data.signature, { align: 'right' });

    // Pied de page
    doc.fontSize(7).fillColor('#9AA0A6').text(
      "Document généré électroniquement par CamerHealth. L'authenticité est garantie par la signature numérique ci-dessus.",
      50,
      doc.page.height - 60,
      { align: 'center', width: doc.page.width - 100 }
    );

    doc.end();
    stream.on('finish', () => resolve(`/uploads/prescriptions/${filename}`));
    stream.on('error', reject);
  });
};