// lib/modeles/observance.dart

class MedicamentJour {
  final String prescriptionItemId;
  final String medication;
  final String? dosage;
  final String? frequency;
  final String? instructions;
  final String? status; // 'TAKEN' | 'SKIPPED' | null (non renseigné aujourd'hui)

  const MedicamentJour({
    required this.prescriptionItemId,
    required this.medication,
    this.dosage,
    this.frequency,
    this.instructions,
    this.status,
  });

  bool get estPris => status == 'TAKEN';
  bool get estSaute => status == 'SKIPPED';

  MedicamentJour copierAvecStatut(String? nouveau) => MedicamentJour(
        prescriptionItemId: prescriptionItemId,
        medication: medication,
        dosage: dosage,
        frequency: frequency,
        instructions: instructions,
        status: nouveau,
      );

  factory MedicamentJour.fromJson(Map<String, dynamic> j) => MedicamentJour(
        prescriptionItemId: j['prescriptionItemId'] as String,
        medication: (j['medication'] as String?) ?? 'Médicament',
        dosage: j['dosage'] as String?,
        frequency: j['frequency'] as String?,
        instructions: j['instructions'] as String?,
        status: j['status'] as String?,
      );
}
