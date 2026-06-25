// lib/modeles/patient_api.dart
//
// Vrai modèle patient aligné sur l'API (remplace l'usage du mock `Patient`
// côté médecin). Parse à la fois /doctors/me/patients et /patients/:id.

class HistoriqueMedical {
  final String? allergies;
  final String? maladiesChroniques;
  final String? medicaments;
  final String? chirurgies;
  final String? antecedentsFamiliaux;
  final String? notes;

  HistoriqueMedical({
    this.allergies,
    this.maladiesChroniques,
    this.medicaments,
    this.chirurgies,
    this.antecedentsFamiliaux,
    this.notes,
  });

  factory HistoriqueMedical.fromJson(Map<String, dynamic> j) =>
      HistoriqueMedical(
        allergies: j['allergies'] as String?,
        maladiesChroniques: j['chronicDiseases'] as String?,
        medicaments: j['medications'] as String?,
        chirurgies: j['surgeries'] as String?,
        antecedentsFamiliaux: j['familyHistory'] as String?,
        notes: j['notes'] as String?,
      );
}

class PatientApi {
  final String id;
  final String firstName;
  final String lastName;
  final DateTime? dateOfBirth;
  final String? phone;
  final String? address;
  final String? photoUrl;
  final String? gender;
  final String? bloodGroup;
  final double? height; // cm
  final double? weight; // kg

  // Dernière mesure connue
  final double? heartRate;
  final double? temperature;
  final double? spO2;

  final int alertesNonLues;
  final HistoriqueMedical? historique;

  PatientApi({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.dateOfBirth,
    this.phone,
    this.address,
    this.photoUrl,
    this.gender,
    this.bloodGroup,
    this.height,
    this.weight,
    this.heartRate,
    this.temperature,
    this.spO2,
    this.alertesNonLues = 0,
    this.historique,
  });

  String get nomComplet => '$firstName $lastName'.trim();

  int? get age {
    if (dateOfBirth == null) return null;
    final now = DateTime.now();
    var a = now.year - dateOfBirth!.year;
    if (now.month < dateOfBirth!.month ||
        (now.month == dateOfBirth!.month && now.day < dateOfBirth!.day)) {
      a--;
    }
    return a;
  }

  factory PatientApi.fromJson(Map<String, dynamic> j) {
    final vitals = j['vitalSigns'] as List?;
    final last = (vitals != null && vitals.isNotEmpty)
        ? (vitals.first as Map).cast<String, dynamic>()
        : null;
    final alerts = j['alerts'] as List?;
    final mh = j['medicalHistory'] as Map?;

    return PatientApi(
      id: j['id'] as String,
      firstName: (j['firstName'] as String?) ?? '',
      lastName: (j['lastName'] as String?) ?? '',
      dateOfBirth: j['dateOfBirth'] != null
          ? DateTime.tryParse(j['dateOfBirth'] as String)
          : null,
      phone: j['phone'] as String?,
      address: j['address'] as String?,
      photoUrl: j['photoUrl'] as String?,
      gender: j['gender'] as String?,
      bloodGroup: j['bloodGroup'] as String?,
      height: (j['height'] as num?)?.toDouble(),
      weight: (j['weight'] as num?)?.toDouble(),
      heartRate: (last?['heartRate'] as num?)?.toDouble(),
      temperature: (last?['temperature'] as num?)?.toDouble(),
      spO2: (last?['spO2'] as num?)?.toDouble(),
      alertesNonLues: alerts?.where((a) => (a as Map)['isRead'] == false).length ?? 0,
      historique: mh != null
          ? HistoriqueMedical.fromJson(mh.cast<String, dynamic>())
          : null,
    );
  }
}