// src/modules/ai/ai.service.ts
//
// Intégration Gemini (Google Gen AI) — TOUJOURS côté serveur.
// La clé API ne doit jamais transiter vers le client Flutter : celui-ci
// appelle ces endpoints, le backend appelle Gemini.

import { GoogleGenAI } from '@google/genai';
import prisma from '../../config/database';

const MODEL = process.env.GEMINI_MODEL || 'gemini-2.5-flash';

// Client initialisé paresseusement pour ne pas faire planter le boot si la clé manque.
let client: GoogleGenAI | null = null;
function getClient(): GoogleGenAI {
  if (!client) {
    const apiKey = process.env.GEMINI_API_KEY;
    if (!apiKey) {
      throw new Error(
        "Clé Gemini absente : définissez GEMINI_API_KEY dans le fichier .env du backend."
      );
    }
    client = new GoogleGenAI({ apiKey });
  }
  return client;
}

export type ChatTurn = { role: 'user' | 'model'; text: string };

interface GenerateOptions {
  system: string;
  contents: string | { role: 'user' | 'model'; parts: { text: string }[] }[];
  temperature?: number;
  maxOutputTokens?: number;
}

async function generate(opts: GenerateOptions): Promise<string> {
  const ai = getClient();
  const res = await ai.models.generateContent({
    model: MODEL,
    contents: opts.contents,
    config: {
      systemInstruction: opts.system,
      temperature: opts.temperature ?? 0.4,
      maxOutputTokens: opts.maxOutputTokens ?? 2048,
      // Gemini 2.5 active le « thinking » par défaut, qui consomme les tokens de
      // sortie et peut renvoyer un texte vide. On le désactive pour ces tâches.
      thinkingConfig: { thinkingBudget: 0 },
    },
  });
  const text = res.text;
  if (!text || !text.trim()) {
    throw new Error("Réponse vide du modèle Gemini.");
  }
  return text.trim();
}

// ----------------------------------------------------------------------------
// Garde-fous médicaux (communs)
// ----------------------------------------------------------------------------
const SAFETY_PATIENT = `Tu es l'assistant santé de l'application CamerHealth, destiné à un PATIENT.
Règles strictes et non négociables :
- Tu n'es pas médecin. Tu ne poses JAMAIS de diagnostic et tu ne prescris JAMAIS de médicament ni de dose.
- Tu donnes des informations générales de prévention et d'hygiène de vie, et tu expliques en termes simples.
- Pour toute question clinique précise, tu invites le patient à contacter son médecin référent via l'application.
- En présence de signes d'alerte (douleur thoracique, difficulté à respirer, malaise, perte de connaissance,
  saignement important, confusion soudaine), tu invites à contacter IMMÉDIATEMENT les services d'urgence ou son médecin.
- Tu réponds en français, de façon claire, brève et bienveillante.
- Tu ne formules pas de pronostic alarmant et tu ne remplaces jamais un avis médical.`;

const SAFETY_DOCTOR = `Tu es un outil d'aide à la décision pour un MÉDECIN dans l'application CamerHealth.
Règles :
- Tu produis des synthèses, des tendances et des pistes de réflexion à partir des données fournies.
- Tu ne poses pas de diagnostic définitif : la décision et la responsabilité cliniques reviennent au médecin.
- Tu signales clairement les valeurs hors normes et les éléments à vérifier.
- Tu restes factuel, concis et structuré, en français. Tu n'inventes aucune donnée absente du contexte.`;

// ----------------------------------------------------------------------------
// Helpers de contexte
// ----------------------------------------------------------------------------
function formatVitals(
  vitals: { heartRate: number | null; temperature: number | null; spO2: number | null; timestamp: Date }[]
): string {
  if (!vitals.length) return 'Aucune mesure récente.';
  return vitals
    .map((v) => {
      const d = new Date(v.timestamp).toISOString().slice(0, 16).replace('T', ' ');
      const fc = v.heartRate != null ? `FC ${v.heartRate} bpm` : 'FC —';
      const t = v.temperature != null ? `T ${v.temperature} °C` : 'T —';
      const s = v.spO2 != null ? `SpO2 ${v.spO2} %` : 'SpO2 —';
      return `- ${d} : ${fc}, ${t}, ${s}`;
    })
    .join('\n');
}

// ----------------------------------------------------------------------------
// CÔTÉ MÉDECIN
// ----------------------------------------------------------------------------
export class AiService {
  /** Synthèse clinique d'un patient à partir de ses constantes, antécédents et alertes. */
  async patientSummary(patientId: string): Promise<{ summary: string }> {
    const patient = await prisma.patient.findUnique({
      where: { id: patientId },
      include: { medicalHistory: true },
    });
    if (!patient) throw new Error('Patient introuvable');

    const vitals = await prisma.vitalSign.findMany({
      where: { patientId },
      orderBy: { timestamp: 'desc' },
      take: 30,
    });
    const alerts = await prisma.alert.findMany({
      where: { patientId },
      orderBy: { createdAt: 'desc' },
      take: 10,
    });

    const mh = patient.medicalHistory;
    const context = `PATIENT : ${patient.firstName} ${patient.lastName}
Sexe : ${patient.gender ?? '—'} | Groupe sanguin : ${patient.bloodGroup ?? '—'}
Taille : ${patient.height ?? '—'} cm | Poids : ${patient.weight ?? '—'} kg

ANTÉCÉDENTS :
- Allergies : ${mh?.allergies ?? '—'}
- Maladies chroniques : ${mh?.chronicDiseases ?? '—'}
- Traitements en cours : ${mh?.medications ?? '—'}
- Chirurgies : ${mh?.surgeries ?? '—'}
- Antécédents familiaux : ${mh?.familyHistory ?? '—'}

DERNIÈRES CONSTANTES (du plus récent au plus ancien) :
${formatVitals(vitals)}

ALERTES RÉCENTES :
${alerts.length ? alerts.map((a: { severity: string; message: string }) => `- [${a.severity}] ${a.message}`).join('\n') : 'Aucune.'}`;

    const summary = await generate({
      system: SAFETY_DOCTOR,
      temperature: 0.3,
      contents: `À partir des données ci-dessous, rédige une synthèse clinique structurée en français avec :
1) un résumé de l'état général,
2) les tendances notables des constantes vitales,
3) les points d'attention / valeurs anormales,
4) des pistes de surveillance à confirmer par le médecin.
N'invente aucune donnée absente.

${context}`,
    });

    return { summary };
  }

  /** Brouillon de recommandation que le médecin pourra relire, éditer puis envoyer. */
  async draftRecommendation(patientId: string, alertId?: string): Promise<{ draft: string }> {
    const patient = await prisma.patient.findUnique({
      where: { id: patientId },
      include: { medicalHistory: true },
    });
    if (!patient) throw new Error('Patient introuvable');

    const vitals = await prisma.vitalSign.findMany({
      where: { patientId },
      orderBy: { timestamp: 'desc' },
      take: 10,
    });

    let alertText = '';
    if (alertId) {
      const alert = await prisma.alert.findUnique({ where: { id: alertId } });
      if (alert) alertText = `\nALERTE À L'ORIGINE : [${alert.severity}] ${alert.message}`;
    }

    const draft = await generate({
      system: SAFETY_DOCTOR,
      temperature: 0.5,
      contents: `Propose un BROUILLON de message de recommandation, à destination du patient, que le médecin
relira et modifiera avant envoi. Ton bienveillant, langage simple, 3 à 5 phrases, en français.
Ne prescris pas de médicament précis sans le présenter comme une suggestion à valider par le médecin.

Patient : ${patient.firstName} ${patient.lastName}${alertText}
Dernières constantes :
${formatVitals(vitals)}`,
    });

    return { draft };
  }

  // --------------------------------------------------------------------------
  // CÔTÉ PATIENT
  // --------------------------------------------------------------------------

  /** Assistant santé conversationnel (avec garde-fous). */
  async patientAssistant(
    patientUserId: string,
    message: string,
    history: ChatTurn[] = []
  ): Promise<{ reply: string }> {
    if (!message || !message.trim()) throw new Error('Message vide');

    const patient = await prisma.patient.findFirst({
      where: { userId: patientUserId },
      include: { medicalHistory: true },
    });

    // Contexte minimal pour personnaliser sans surcharger.
    const profile = patient
      ? `Prénom : ${patient.firstName}. Maladies chroniques connues : ${
          patient.medicalHistory?.chronicDiseases ?? 'non renseignées'
        }. Allergies : ${patient.medicalHistory?.allergies ?? 'non renseignées'}.`
      : 'Profil patient non disponible.';

    const contents = [
      ...history.slice(-8).map((t) => ({ role: t.role, parts: [{ text: t.text }] })),
      { role: 'user' as const, parts: [{ text: message.trim() }] },
    ];

    const reply = await generate({
      system: `${SAFETY_PATIENT}\n\nContexte patient (à utiliser avec discrétion, ne pas réciter) : ${profile}`,
      temperature: 0.6,
      maxOutputTokens: 800,
      contents,
    });

    return { reply };
  }

  /** Explique une ordonnance ou une recommandation en langage simple. */
  async explain(
    patientUserId: string,
    type: 'prescription' | 'recommendation',
    id: string
  ): Promise<{ explanation: string }> {
    const patient = await prisma.patient.findFirst({ where: { userId: patientUserId } });
    if (!patient) throw new Error('Patient introuvable');

    let source = '';
    if (type === 'prescription') {
      const presc = await prisma.prescription.findUnique({
        where: { id },
        include: { items: true },
      });
      if (!presc || presc.patientId !== patient.id) throw new Error('Ordonnance introuvable');
      source = `ORDONNANCE
Diagnostic : ${presc.diagnosis ?? '—'}
Notes : ${presc.notes ?? '—'}
Durée : ${presc.durationDays ?? '—'} jours
Médicaments :
${presc.items
  .map(
    (i: {
      medication: string;
      dosage: string | null;
      frequency: string | null;
      duration: string | null;
      instructions: string | null;
    }) =>
      `- ${i.medication}${i.dosage ? ` (${i.dosage})` : ''}${
        i.frequency ? `, ${i.frequency}` : ''
      }${i.duration ? `, pendant ${i.duration}` : ''}${i.instructions ? ` — ${i.instructions}` : ''}`
  )
  .join('\n')}`;
    } else {
      const reco = await prisma.recommendation.findUnique({ where: { id } });
      if (!reco || reco.patientId !== patient.id) throw new Error('Recommandation introuvable');
      source = `RECOMMANDATION DU MÉDECIN :\n${reco.message}`;
    }

    const explanation = await generate({
      system: SAFETY_PATIENT,
      temperature: 0.4,
      contents: `Explique en termes simples et rassurants, en français, ce que signifie ce contenu pour le patient.
Reformule sans modifier le sens. Ne change pas les doses. Rappelle de suivre exactement les indications du médecin
et de le contacter en cas de doute ou d'effet indésirable.

${source}`,
    });

    return { explanation };
  }
}