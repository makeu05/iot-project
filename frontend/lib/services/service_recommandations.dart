// lib/services/service_recommandations.dart

import '../modeles/recommandation.dart';
import 'service_api.dart';

class ServiceRecommandations {
  /// POST /recommendations — le médecin envoie une recommandation.
  static Future<bool> creer({
    required String patientId,
    String? alertId,
    required String message,
  }) async {
    final resp = await ServiceApi.post('/recommendations', {
      'patientId': patientId,
      if (alertId != null) 'alertId': alertId,
      'message': message,
    });
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? 'Échec de l\'envoi');
    }
    return true;
  }

  /// GET /recommendations/me — recommandations du patient connecté.
  static Future<List<Recommandation>> mesRecommandations() async {
    final resp = await ServiceApi.get('/recommendations/me');
    final data = resp['data'];
    if (resp['success'] == true && data is List) {
      return data
          .map((e) => Recommandation.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    }
    return [];
  }

  /// PATCH /recommendations/:id/read
  static Future<bool> marquerLue(String id) async {
    final resp = await ServiceApi.patch('/recommendations/$id/read');
    return resp['success'] == true;
  }
}