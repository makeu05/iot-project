import '../modeles/medecin.dart';
import 'service_api.dart';

class ServiceMedecins {
  static Future<List<Medecin>> lister({String? specialisation}) async {
    try {
      final path = specialisation != null && specialisation.isNotEmpty
          ? '/doctors?specialization=${Uri.encodeComponent(specialisation)}'
          : '/doctors';
      final res = await ServiceApi.get(path);
      if (res['success'] != true) return Medecin.medecinsMock;
      final data = (res['data'] as List<dynamic>?) ?? [];
      if (data.isEmpty) return Medecin.medecinsMock;
      return data.map((d) => Medecin.fromJson(d as Map<String, dynamic>)).toList();
    } catch (_) {
      return Medecin.medecinsMock;
    }
  }
}
