import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../constantes/constantes_app.dart';
import '../modeles/mesure_vitale.dart';
import '../services/service_vitales.dart';

class EcranStatistiques extends StatefulWidget {
  const EcranStatistiques({super.key});

  @override
  State<EcranStatistiques> createState() => _EcranStatistiquesState();
}

class _EcranStatistiquesState extends State<EcranStatistiques> {
  int _jours = 7;
  bool _chargement = true;
  Map<String, dynamic>? _stats;
  List<MesureVitale> _historique = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    final results = await Future.wait([
      ServiceVitales.statistiques(days: _jours),
      ServiceVitales.historique(limit: 30),
    ]);
    if (mounted) {
      setState(() {
        _stats = results[0] as Map<String, dynamic>?;
        _historique = results[1] as List<MesureVitale>;
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes statistiques'),
        backgroundColor: ConstantesApp.couleurPrimaire,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _charger),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _charger,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _selecteurPeriode(),
                    const SizedBox(height: 20),
                    if (_stats == null)
                      _carteVide()
                    else ...[
                      const Text('Constantes vitales',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      _carteVitale(
                        titre: 'Fréquence cardiaque',
                        icone: Icons.favorite,
                        couleur: Colors.red,
                        unite: 'bpm',
                        cle: 'heartRate',
                      ),
                      const SizedBox(height: 8),
                      _buildGraphique(
                        couleur: Colors.red,
                        valeurs: _historique
                            .where((m) => m.heartRate != null)
                            .map((m) => m.heartRate!.toDouble())
                            .toList(),
                        unite: 'bpm',
                      ),
                      const SizedBox(height: 16),
                      _carteVitale(
                        titre: 'Température',
                        icone: Icons.thermostat,
                        couleur: Colors.orange,
                        unite: '°C',
                        cle: 'temperature',
                      ),
                      const SizedBox(height: 8),
                      _buildGraphique(
                        couleur: Colors.orange,
                        valeurs: _historique
                            .where((m) => m.temperature != null)
                            .map((m) => m.temperature!)
                            .toList(),
                        unite: '°C',
                      ),
                      const SizedBox(height: 16),
                      _carteVitale(
                        titre: 'SpO₂',
                        icone: Icons.air,
                        couleur: Colors.blue,
                        unite: '%',
                        cle: 'spO2',
                      ),
                      const SizedBox(height: 8),
                      _buildGraphique(
                        couleur: Colors.blue,
                        valeurs: _historique
                            .where((m) => m.spO2 != null)
                            .map((m) => m.spO2!)
                            .toList(),
                        unite: '%',
                      ),
                      const SizedBox(height: 16),
                      _carteVitale(
                        titre: 'Pas quotidiens',
                        icone: Icons.directions_walk,
                        couleur: ConstantesApp.couleurSecondaire,
                        unite: 'pas',
                        cle: 'steps',
                      ),
                    ],
                    const SizedBox(height: 24),
                    const Text('Historique récent',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (_historique.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Aucune mesure enregistrée',
                              style: TextStyle(color: Colors.grey)),
                        ),
                      )
                    else
                      ..._historique.map(_ligneHistorique),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildGraphique({
    required Color couleur,
    required List<double> valeurs,
    required String unite,
  }) {
    if (valeurs.isEmpty) return const SizedBox.shrink();

    final spots = valeurs.reversed
        .toList()
        .asMap()
        .entries
        .map((e) => FlSpot(e.key.toDouble(), e.value))
        .toList();

    final minY = valeurs.reduce((a, b) => a < b ? a : b) - 1;
    final maxY = valeurs.reduce((a, b) => a > b ? a : b) + 1;

    return Container(
      height: 120,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: Colors.grey.shade100, strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (v, _) => Text(
                  v.toStringAsFixed(0),
                  style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                ),
              ),
            ),
            bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: couleur,
              barWidth: 2.5,
              dotData: FlDotData(
                show: spots.length <= 10,
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 3,
                  color: couleur,
                  strokeColor: Colors.white,
                  strokeWidth: 1.5,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: couleur.withValues(alpha: 0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _selecteurPeriode() {
    return Row(
      children: [7, 14, 30].map((j) {
        final sel = _jours == j;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () {
              if (!sel) { setState(() => _jours = j); _charger(); }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: sel ? ConstantesApp.couleurPrimaire : Colors.transparent,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: sel ? ConstantesApp.couleurPrimaire : Colors.grey.shade300,
                ),
              ),
              child: Text('$j jours',
                  style: TextStyle(
                    color: sel ? Colors.white : ConstantesApp.couleurTexteFonce,
                    fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                  )),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _carteVide() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Icon(Icons.show_chart, size: 48, color: Colors.grey),
          SizedBox(height: 12),
          Text('Aucune donnée disponible',
              style: TextStyle(fontSize: 16, color: Colors.grey)),
          SizedBox(height: 4),
          Text('Commencez par synchroniser votre capteur',
              style: TextStyle(fontSize: 13, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _carteVitale({
    required String titre,
    required IconData icone,
    required Color couleur,
    required String unite,
    required String cle,
  }) {
    final data = _stats?[cle] as Map<String, dynamic>?;
    if (data == null) return const SizedBox.shrink();

    final avg = (data['avg'] as num?)?.toStringAsFixed(1) ?? '—';
    final min = (data['min'] as num?)?.toStringAsFixed(1) ?? '—';
    final max = (data['max'] as num?)?.toStringAsFixed(1) ?? '—';
    final count = data['count'] as int? ?? 0;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: couleur.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icone, color: couleur, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(titre,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
                Text('$count mesures',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _valStat('Moyenne', avg, unite, couleur),
                const SizedBox(width: 8),
                _valStat('Min', min, unite, Colors.blue),
                const SizedBox(width: 8),
                _valStat('Max', max, unite, Colors.red),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _valStat(String label, String valeur, String unite, Color couleur) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: couleur.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(valeur,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold, color: couleur)),
            Text(unite, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _ligneHistorique(MesureVitale m) {
    final d = m.timestamp;
    final date = '${d.day}/${d.month} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Text(date, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(width: 12),
            _puce(Icons.favorite, Colors.red, m.heartRate?.toString()),
            const SizedBox(width: 8),
            _puce(Icons.thermostat, Colors.orange, m.temperature?.toStringAsFixed(1)),
            const SizedBox(width: 8),
            _puce(Icons.air, Colors.blue, m.spO2?.toString()),
          ],
        ),
      ),
    );
  }

  Widget _puce(IconData icone, Color couleur, String? valeur) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, color: couleur, size: 14),
        const SizedBox(width: 3),
        Text(valeur ?? '—',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: couleur)),
      ],
    );
  }
}
