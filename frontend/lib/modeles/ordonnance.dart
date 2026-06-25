// lib/modeles/ordonnance.dart

class Medicament {
  final String medication;
  final String? dosage;
  final String? frequency;
  final String? duration;
  final String? instructions;

  Medicament({
    required this.medication,
    this.dosage,
    this.frequency,
    this.duration,
    this.instructions,
  });

  Map<String, dynamic> toJson() => {
        'medication': medication,
        if (dosage != null && dosage!.isNotEmpty) 'dosage': dosage,
        if (frequency != null && frequency!.isNotEmpty) 'frequency': frequency,
        if (duration != null && duration!.isNotEmpty) 'duration': duration,
        if (instructions != null && instructions!.isNotEmpty)
          'instructions': instructions,
      };

  factory Medicament.fromJson(Map<String, dynamic> json) => Medicament(
        medication: json['medication'] as String,
        dosage: json['dosage'] as String?,
        frequency: json['frequency'] as String?,
        duration: json['duration'] as String?,
        instructions: json['instructions'] as String?,
      );
}

class Ordonnance {
  final String id;
  final String? diagnosis;
  final String? notes;
  final int? durationDays;
  final String? signature;
  final String? pdfUrl;
  final List<Medicament> items;
  final DateTime createdAt;
  final String? nomMedecin;
  final String? specialiteMedecin;

  Ordonnance({
    required this.id,
    this.diagnosis,
    this.notes,
    this.durationDays,
    this.signature,
    this.pdfUrl,
    this.items = const [],
    required this.createdAt,
    this.nomMedecin,
    this.specialiteMedecin,
  });

  factory Ordonnance.fromJson(Map<String, dynamic> json) {
    final doctor = json['doctor'] as Map<String, dynamic>?;
    final nom = doctor != null
        ? 'Dr ${doctor['firstName'] ?? ''} ${doctor['lastName'] ?? ''}'.trim()
        : null;

    return Ordonnance(
      id: json['id'] as String,
      diagnosis: json['diagnosis'] as String?,
      notes: json['notes'] as String?,
      durationDays: (json['durationDays'] as num?)?.toInt(),
      signature: json['signature'] as String?,
      pdfUrl: json['pdfUrl'] as String?,
      items: (json['items'] as List?)
              ?.map((e) => Medicament.fromJson((e as Map).cast<String, dynamic>()))
              .toList() ??
          [],
      createdAt: DateTime.parse(json['createdAt'] as String),
      nomMedecin: nom,
      specialiteMedecin: doctor?['specialization'] as String?,
    );
  }
}