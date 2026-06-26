// lib/services/service_ia.dart
//
// Service d'accès aux fonctionnalités IA (Gemini).
// IMPORTANT : Flutter n'appelle JAMAIS Gemini directement (la clé resterait
// exposée dans l'APK). On passe toujours par le backend /api/ai/*.

import 'service_api.dart';

/// Un tour de conversation pour l'assistant patient.
class TourIa {
  final String role; // 'user' | 'model'
  final String text;
  const TourIa({required this.role, required this.text});

  Map<String, dynamic> toJson() => {'role': role, 'text': text};
}

class ServiceIa {
  // ---------------- CÔTÉ PATIENT ----------------

  /// POST /ai/patient/assistant — assistant santé conversationnel.
  /// [historique] : tours précédents (les plus récents suffisent).
  static Future<String> assistant({
    required String message,
    List<TourIa> historique = const [],
  }) async {
    final resp = await ServiceApi.post('/ai/patient/assistant', {
      'message': message,
      'history': historique.map((t) => t.toJson()).toList(),
    });
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? "Échec de l'assistant IA");
    }
    return (resp['data']?['reply'] ?? '').toString();
  }

  /// POST /ai/patient/explain — explique une ordonnance ou une recommandation.
  /// [type] : 'prescription' | 'recommendation'.
  static Future<String> expliquer({
    required String type,
    required String id,
  }) async {
    final resp = await ServiceApi.post('/ai/patient/explain', {
      'type': type,
      'id': id,
    });
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? "Échec de l'explication IA");
    }
    return (resp['data']?['explanation'] ?? '').toString();
  }

  // ---------------- CÔTÉ MÉDECIN ----------------

  /// GET /ai/doctor/patient-summary/:patientId — synthèse clinique d'un patient.
  static Future<String> synthesePatient(String patientId) async {
    final resp = await ServiceApi.get('/ai/doctor/patient-summary/$patientId');
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? "Échec de la synthèse IA");
    }
    return (resp['data']?['summary'] ?? '').toString();
  }

  /// POST /ai/doctor/draft-recommendation — brouillon de recommandation à éditer.
  static Future<String> brouillonRecommandation({
    required String patientId,
    String? alertId,
  }) async {
    final resp = await ServiceApi.post('/ai/doctor/draft-recommendation', {
      'patientId': patientId,
      if (alertId != null) 'alertId': alertId,
    });
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? "Échec du brouillon IA");
    }
    return (resp['data']?['draft'] ?? '').toString();
  }
}
