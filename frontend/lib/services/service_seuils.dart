// lib/services/service_seuils.dart
//
// Seuils d'alerte personnalisés (Module 9). Le médecin règle les bornes ;
// le backend les applique à la détection d'anomalies.

import 'service_api.dart';

class Seuils {
  final double? heartRateMin;
  final double? heartRateMax;
  final double? temperatureMax;
  final double? spO2Min;

  const Seuils({
    this.heartRateMin,
    this.heartRateMax,
    this.temperatureMax,
    this.spO2Min,
  });

  factory Seuils.fromJson(Map<String, dynamic> j) => Seuils(
        heartRateMin: (j['heartRateMin'] as num?)?.toDouble(),
        heartRateMax: (j['heartRateMax'] as num?)?.toDouble(),
        temperatureMax: (j['temperatureMax'] as num?)?.toDouble(),
        spO2Min: (j['spO2Min'] as num?)?.toDouble(),
      );
}

class ServiceSeuils {
  /// GET /thresholds/patient/:id — null si le patient utilise les valeurs par défaut.
  static Future<Seuils?> pourPatient(String patientId) async {
    final resp = await ServiceApi.get('/thresholds/patient/$patientId');
    if (resp['success'] == true) {
      final t = resp['data']?['threshold'];
      if (t is Map) return Seuils.fromJson(t.cast<String, dynamic>());
    }
    return null;
  }

  /// PUT /thresholds/patient/:id — définit/modifie les seuils (un champ null = défaut).
  static Future<bool> enregistrer({
    required String patientId,
    double? heartRateMin,
    double? heartRateMax,
    double? temperatureMax,
    double? spO2Min,
  }) async {
    final resp = await ServiceApi.put('/thresholds/patient/$patientId', {
      'heartRateMin': heartRateMin,
      'heartRateMax': heartRateMax,
      'temperatureMax': temperatureMax,
      'spO2Min': spO2Min,
    });
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? "Échec de l'enregistrement");
    }
    return true;
  }
}
