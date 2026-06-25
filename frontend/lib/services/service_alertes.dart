// lib/services/service_alertes.dart

import '../modeles/alerte.dart';
import 'service_api.dart';

class ServiceAlertes {
  /// GET /alerts — patient : ses alertes ; médecin : alertes de ses patients.
  static Future<List<Alerte>> mesAlertes({bool nonLuesSeulement = false}) async {
    final resp =
        await ServiceApi.get('/alerts${nonLuesSeulement ? '?unread=true' : ''}');
    final data = resp['data'];
    if (resp['success'] == true && data is List) {
      return data
          .map((e) => Alerte.fromJson((e as Map).cast<String, dynamic>()))
          .toList();
    }
    return [];
  }

  /// PATCH /alerts/:id/read
  static Future<bool> marquerLue(String id) async {
    final resp = await ServiceApi.patch('/alerts/$id/read');
    return resp['success'] == true;
  }

  /// PATCH /alerts/read-all (patient)
  static Future<bool> toutMarquerLu() async {
    final resp = await ServiceApi.patch('/alerts/read-all');
    return resp['success'] == true;
  }
}