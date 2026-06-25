// lib/modeles/alerte.dart

class Alerte {
  final String id;
  final String patientId;
  final String type; // HIGH_TEMPERATURE | LOW_SPO2 | ABNORMAL_HEART_RATE | GENERAL
  final String message;
  final String severity; // LOW | MEDIUM | HIGH | CRITICAL
  final bool isRead;
  final DateTime createdAt;
  final String? patientNom; // présent en vue médecin

  Alerte({
    required this.id,
    required this.patientId,
    required this.type,
    required this.message,
    required this.severity,
    required this.isRead,
    required this.createdAt,
    this.patientNom,
  });

  factory Alerte.fromJson(Map<String, dynamic> j) {
    final p = j['patient'] as Map<String, dynamic>?;
    final nom = p != null
        ? '${p['firstName'] ?? ''} ${p['lastName'] ?? ''}'.trim()
        : null;
    return Alerte(
      id: j['id'] as String,
      patientId: j['patientId'] as String,
      type: j['type'] as String,
      message: j['message'] as String,
      severity: j['severity'] as String,
      isRead: (j['isRead'] as bool?) ?? false,
      createdAt: DateTime.parse(j['createdAt'] as String),
      patientNom: (nom != null && nom.isNotEmpty) ? nom : null,
    );
  }
}