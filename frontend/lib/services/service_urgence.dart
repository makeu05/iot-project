

import 'package:geolocator/geolocator.dart';
import '../modeles/urgence.dart';
import 'service_api.dart';

class ServiceUrgence {
  /// Récupère la position courante, ou (null, null) si indisponible/refusée.
  static Future<({double? lat, double? lon})> _position() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return (lat: null, lon: null);
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return (lat: null, lon: null);
      }
      final pos = await Geolocator.getCurrentPosition();
      return (lat: pos.latitude, lon: pos.longitude);
    } catch (_) {
      return (lat: null, lon: null);
    }
  }

  /// Déclenche un SOS (UC32). Retourne true si l'alerte a bien été créée,
  /// et indique si une position a pu être jointe.
  static Future<({bool ok, bool avecPosition})> declencherSos({
    String? message,
  }) async {
    final p = await _position();
    final resp = await ServiceApi.post('/emergency/sos', {
      'latitude': p.lat,
      'longitude': p.lon,
      if (message != null) 'message': message,
      'type': 'SOS',
    });
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? 'Échec de l\u2019envoi du SOS');
    }
    return (ok: true, avecPosition: p.lat != null && p.lon != null);
  }

  /// Médecin : urgences des patients suivis (ouvertes en premier).
  static Future<List<AlerteUrgence>> pourMedecin() async {
    final resp = await ServiceApi.get('/emergency');
    final data = resp['data'];
    if (resp['success'] == true && data is List) {
      return data
          .map((e) => AlerteUrgence.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    }
    return [];
  }

  static Future<bool> resoudre(String id) async {
    final resp = await ServiceApi.patch('/emergency/$id/resolve');
    return resp['success'] == true;
  }

  // ── Contacts d'urgence (patient) ──────────────────────────────────────────

  static Future<List<ContactUrgence>> contacts() async {
    final resp = await ServiceApi.get('/emergency/contacts');
    final data = resp['data'];
    if (resp['success'] == true && data is List) {
      return data
          .map((e) => ContactUrgence.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    }
    return [];
  }

  static Future<bool> ajouterContact({
    required String name,
    required String phone,
    String? relation,
  }) async {
    final resp = await ServiceApi.post('/emergency/contacts', {
      'name': name,
      'phone': phone,
      if (relation != null && relation.isNotEmpty) 'relation': relation,
    });
    if (resp['success'] != true) {
      throw Exception(resp['message'] ?? 'Échec de l\u2019ajout');
    }
    return true;
  }

  static Future<bool> supprimerContact(String id) async {
    final resp = await ServiceApi.delete('/emergency/contacts/$id');
    return resp['success'] == true;
  }
}
