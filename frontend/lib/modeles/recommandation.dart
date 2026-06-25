// lib/modeles/recommandation.dart

class Recommandation {
  final String id;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final String? alertId;
  final String? medecinNom;

  Recommandation({
    required this.id,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.alertId,
    this.medecinNom,
  });

  factory Recommandation.fromJson(Map<String, dynamic> j) {
    final d = j['doctor'] as Map<String, dynamic>?;
    final nom = d != null
        ? 'Dr ${d['firstName'] ?? ''} ${d['lastName'] ?? ''}'.trim()
        : null;
    return Recommandation(
      id: j['id'] as String,
      message: j['message'] as String,
      isRead: (j['isRead'] as bool?) ?? false,
      createdAt: DateTime.parse(j['createdAt'] as String),
      alertId: j['alertId'] as String?,
      medecinNom: (nom != null && nom.isNotEmpty) ? nom : null,
    );
  }
}