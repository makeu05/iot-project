// lib/services/service_vitales.dart
//
// Consomme l'API de collecte déjà présente côté backend, en réutilisant
// ServiceApi (gestion du token + base url). Enveloppe attendue : { success, message, data }.

import '../modeles/mesure_vitale.dart';
import 'service_api.dart';

class ServiceVitales {
  /// POST /vitals/me — enregistre une mesure réelle.
  /// Le backend déclenche automatiquement la détection d'anomalies
  /// et la création d'alertes. Retourne la mesure enregistrée, ou null.
  static Future<MesureVitale?> enregistrer(MesureVitale mesure) async {
    final resp = await ServiceApi.post('/vitals/me', mesure.toJson());
    final data = resp['data'];
    if (resp['success'] == true && data is Map && data['vitalSign'] != null) {
      return MesureVitale.fromJson(
          (data['vitalSign'] as Map).cast<String, dynamic>());
    }
    return null;
  }

  /// GET /vitals/me/latest — dernière mesure connue (ou null si aucune).
  static Future<MesureVitale?> derniere() async {
    final resp = await ServiceApi.get('/vitals/me/latest');
    final data = resp['data'];
    if (resp['success'] == true && data is Map) {
      return MesureVitale.fromJson(data.cast<String, dynamic>());
    }
    return null;
  }

  /// POST /watch/simulate?count=N — génère N mesures simulées côté serveur.
  /// Retourne la plus récente (le backend renvoie la liste, plus récent d'abord).
  static Future<MesureVitale?> simuler({int count = 1}) async {
    final resp = await ServiceApi.post('/watch/simulate?count=$count', {});
    final data = resp['data'];
    if (resp['success'] == true && data is List && data.isNotEmpty) {
      final premier = data.first;
      final vs = (premier is Map && premier['vitalSign'] != null)
          ? premier['vitalSign']
          : premier;
      return MesureVitale.fromJson((vs as Map).cast<String, dynamic>());
    }
    return null;
  }

  /// GET /vitals/me?limit=N — historique paginé des mesures.
  static Future<List<MesureVitale>> historique({int limit = 30}) async {
    final resp = await ServiceApi.get('/vitals/me?limit=$limit');
    final data = resp['data'];
    if (resp['success'] == true && data is Map && data['data'] is List) {
      return (data['data'] as List)
          .map((e) => MesureVitale.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    }
    return [];
  }

  /// GET /vitals/me/stats?days=N — statistiques (avg/min/max).
  static Future<Map<String, dynamic>?> statistiques({int days = 7}) async {
    final resp = await ServiceApi.get('/vitals/me/stats?days=$days');
    final data = resp['data'];
    if (resp['success'] == true && data is Map) {
      return data.cast<String, dynamic>();
    }
    return null;
  }
}