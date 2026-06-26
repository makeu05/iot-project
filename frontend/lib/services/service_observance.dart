// lib/services/service_observance.dart
//
// Observance médicamenteuse (Module 8). Le patient suit ses prises ; le médecin
// consulte un taux d'observance.

import '../modeles/observance.dart';
import 'service_api.dart';

class ServiceObservance {
  /// Médicaments actifs du jour + statut de prise.
  static Future<List<MedicamentJour>> aujourdhui() async {
    final resp = await ServiceApi.get('/medication/today');
    final data = resp['data'];
    if (resp['success'] == true && data is List) {
      return data
          .map((e) => MedicamentJour.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    }
    return [];
  }

  /// Enregistre la prise du jour : status = 'TAKEN' ou 'SKIPPED'.
  static Future<bool> marquer({
    required String prescriptionItemId,
    required String status,
  }) async {
    final resp = await ServiceApi.post('/medication/intake', {
      'prescriptionItemId': prescriptionItemId,
      'status': status,
    });
    return resp['success'] == true;
  }

  /// Taux d'observance du patient connecté (0–100, ou null si rien à suivre).
  static Future<int?> monAdherence() async {
    final resp = await ServiceApi.get('/medication/adherence/me');
    if (resp['success'] == true) {
      return (resp['data']?['adherence'] as num?)?.toInt();
    }
    return null;
  }

  /// Taux d'observance d'un patient (côté médecin).
  static Future<int?> adherencePatient(String patientId) async {
    final resp = await ServiceApi.get('/medication/adherence/$patientId');
    if (resp['success'] == true) {
      return (resp['data']?['adherence'] as num?)?.toInt();
    }
    return null;
  }
}
