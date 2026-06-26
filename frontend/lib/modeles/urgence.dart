// lib/modeles/urgence.dart

class AlerteUrgence {
  final String id;
  final String type; // SOS | CRITICAL
  final double? latitude;
  final double? longitude;
  final String? message;
  final String status; // OPEN | RESOLVED
  final DateTime createdAt;
  final String? patientNom;
  final String? patientPhone;

  const AlerteUrgence({
    required this.id,
    required this.type,
    this.latitude,
    this.longitude,
    this.message,
    required this.status,
    required this.createdAt,
    this.patientNom,
    this.patientPhone,
  });

  bool get estOuverte => status == 'OPEN';
  bool get aPosition => latitude != null && longitude != null;

  factory AlerteUrgence.fromJson(Map<String, dynamic> j) {
    // Le médecin reçoit un objet `patient` inclus ; le SOS temps réel a `patientName`.
    final p = j['patient'] as Map<String, dynamic>?;
    String? nom;
    String? phone;
    if (p != null) {
      nom = '${p['firstName'] ?? ''} ${p['lastName'] ?? ''}'.trim();
      phone = p['phone'] as String?;
    } else {
      nom = j['patientName'] as String?;
    }
    return AlerteUrgence(
      id: j['id'] as String,
      type: (j['type'] as String?) ?? 'SOS',
      latitude: (j['latitude'] as num?)?.toDouble(),
      longitude: (j['longitude'] as num?)?.toDouble(),
      message: j['message'] as String?,
      status: (j['status'] as String?) ?? 'OPEN',
      createdAt:
          DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      patientNom: (nom != null && nom.isEmpty) ? null : nom,
      patientPhone: phone,
    );
  }
}

class ContactUrgence {
  final String id;
  final String name;
  final String phone;
  final String? relation;

  const ContactUrgence({
    required this.id,
    required this.name,
    required this.phone,
    this.relation,
  });

  factory ContactUrgence.fromJson(Map<String, dynamic> j) => ContactUrgence(
        id: j['id'] as String,
        name: (j['name'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        relation: j['relation'] as String?,
      );
}
