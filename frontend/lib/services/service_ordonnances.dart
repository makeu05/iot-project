// lib/services/service_ordonnances.dart

import '../modeles/ordonnance.dart';
import 'service_api.dart';

class ServiceOrdonnances {
  /// Médecin : crée une ordonnance pour un patient. POST /prescriptions
  static Future<Ordonnance?> creer({
    required String patientId,
    String? diagnosis,
    String? notes,
    int? durationDays,
    required List<Medicament> items,
  }) async {
    final resp = await ServiceApi.post('/prescriptions', {
      'patientId': patientId,
      if (diagnosis != null && diagnosis.isNotEmpty) 'diagnosis': diagnosis,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
      if (durationDays != null) 'durationDays': durationDays,
      'items': items.map((e) => e.toJson()).toList(),
    });
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? 'Échec de la création');
    }
    final data = resp['data'];
    return data is Map ? Ordonnance.fromJson(data.cast<String, dynamic>()) : null;
  }

  /// Patient : ses ordonnances. GET /prescriptions/me
  static Future<List<Ordonnance>> mesOrdonnances() async {
    final resp = await ServiceApi.get('/prescriptions/me');
    return _parseListe(resp);
  }

  /// Médecin/admin : ordonnances d'un patient. GET /prescriptions/patient/:id
  static Future<List<Ordonnance>> ordonnancesPatient(String patientId) async {
    final resp = await ServiceApi.get('/prescriptions/patient/$patientId');
    return _parseListe(resp);
  }

  /// Détail. GET /prescriptions/:id
  static Future<Ordonnance?> detail(String id) async {
    final resp = await ServiceApi.get('/prescriptions/$id');
    final data = resp['data'];
    if (resp['success'] == true && data is Map) {
      return Ordonnance.fromJson(data.cast<String, dynamic>());
    }
    return null;
  }

  static List<Ordonnance> _parseListe(Map<String, dynamic> resp) {
    final data = resp['data'];
    if (resp['success'] == true && data is List) {
      return data
          .map((e) => Ordonnance.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    }
    return [];
  }
}