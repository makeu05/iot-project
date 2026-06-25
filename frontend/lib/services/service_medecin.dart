// lib/services/service_medecin.dart

import '../modeles/patient_api.dart';
import 'service_api.dart';

class ServiceMedecin {
  /// GET /doctors/me/patients — patients assignés au médecin connecté.
  static Future<List<PatientApi>> mesPatients() async {
    final resp = await ServiceApi.get('/doctors/me/patients');
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? 'Erreur de chargement');
    }
    final data = resp['data'];
    if (data is List) {
      return data
          .map((e) => PatientApi.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    }
    return [];
  }

  /// GET /patients/:id — dossier complet (avec antécédents).
  static Future<PatientApi?> detailPatient(String patientId) async {
    final resp = await ServiceApi.get('/patients/$patientId');
    final data = resp['data'];
    if (resp['success'] == true && data is Map) {
      return PatientApi.fromJson(data.cast<String, dynamic>());
    }
    return null;
  }
}