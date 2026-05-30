import 'package:flutter/material.dart';
import '../services/theme_service.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});
  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  Map<String, int> stats = {};
  List<Map<String, dynamic>> levelStats = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    ThemeService().addListener(_onThemeChange);
    _loadData();
  }

  @override
  void dispose() {
    ThemeService().removeListener(_onThemeChange);
    super.dispose();
  }

  void _onThemeChange() => setState(() {});

  Future<void> _loadData() async {
    final userId = UserSession().userId ?? 1;
    final s = await DatabaseHelper().getWordStats(userId);
    final ls = await DatabaseHelper().getLevelStats(userId);
    if (mounted)
      setState(() {
        stats = s;
        levelStats = ls;
        isLoading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();

    if (isLoading) {
      return Scaffold(
        backgroundColor: ts.scaffoldBg,
        body: Center(
            child: CircularProgressIndicator(color: ThemeService.accent)),
      );
    }

    final total = stats['total'] ?? 0;
    final learned = stats['learned'] ?? 0;
    final inProgress = stats['inProgress'] ?? 0;
    final notStarted = stats['notStarted'] ?? 0;
    final score = stats['score'] ?? 0;
    final pct = total > 0 ? (learned / total * 100).round() : 0;

    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: ThemeService.accent,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Analiz',
                    style: TextStyle(
                        color: ts.textColor,
                        fontSize: 28,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),

                // Toplam Puan Kartı (gradient - her zaman renkli)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF29B6F6), Color(0xFF7C6FFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Text('Toplam Puan',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(score.toString(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 40,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('$total kelimeden $learned öğrenildi',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13)),
                        ])),
                    const Icon(Icons.emoji_events_rounded,
                        color: Colors.white, size: 52),
                  ]),
                ),
                const SizedBox(height: 20),

                // İlerleme Dağılımı
                _sectionTitle('İlerleme Dağılımı', ts),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: ts.cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: ts.borderColor),
                  ),
                  child: Column(children: [
                    _progressRow(
                        'Öğrenildi', learned, total, ThemeService.green, ts),
                    const SizedBox(height: 14),
                    _progressRow('Devam Ediyor', inProgress, total,
                        ThemeService.yellow, ts),
                    const SizedBox(height: 14),
                    _progressRow(
                        'Başlanmadı', notStarted, total, ts.subTextColor, ts),
                  ]),
                ),
                const SizedBox(height: 20),

                // Mini kartlar
                Row(children: [
                  Expanded(
                      child: _miniCard('Öğrenme Oranı', '%$pct',
                          ThemeService.accent, Icons.trending_up_rounded, ts)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _miniCard('Devam Eden', inProgress.toString(),
                          ThemeService.yellow, Icons.loop_rounded, ts)),
                ]),
                const SizedBox(height: 20),

                // Seviye bazlı
                if (levelStats.isNotEmpty) ...[
                  _sectionTitle('Seviye Bazlı Durum', ts),
                  const SizedBox(height: 12),
                  ...levelStats.map((ls) {
                    final lvlTotal = ls['total'] as int? ?? 0;
                    final lvlLearned = ls['learned'] as int? ?? 0;
                    final lvlPct = lvlTotal > 0 ? lvlLearned / lvlTotal : 0.0;
                    return _levelCard(ls['Level'] as String, lvlTotal,
                        lvlLearned, lvlPct.toDouble(), ts);
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, ThemeService ts) => Text(
        title,
        style: TextStyle(
            color: ts.subTextColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5),
      );

  Widget _progressRow(
      String label, int value, int total, Color color, ThemeService ts) {
    final pct = total > 0 ? value / total : 0.0;
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(children: [
          Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: ts.textColor, fontSize: 14)),
        ]),
        Text(value.toString(),
            style: TextStyle(
                color: color, fontSize: 14, fontWeight: FontWeight.bold)),
      ]),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
            value: pct,
            backgroundColor: ts.borderColor,
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 6),
      ),
    ]);
  }

  Widget _miniCard(
      String label, String value, Color color, IconData icon, ThemeService ts) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: ts.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: ts.borderColor)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 10),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(color: ts.subTextColor, fontSize: 12)),
      ]),
    );
  }

  Widget _levelCard(
      String level, int total, int learned, double pct, ThemeService ts) {
    final colors = {
      'A1': const Color(0xFF4CAF50),
      'A2': const Color(0xFF8BC34A),
      'B1': const Color(0xFFFFC107),
      'B2': const Color(0xFFFF9800),
      'C1': const Color(0xFFF44336),
      'C2': const Color(0xFF9C27B0),
    };
    final color = colors[level] ?? ThemeService.accent;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: ts.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ts.borderColor)),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12)),
          child: Center(
              child: Text(level,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 14))),
        ),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('$learned / $total kelime',
                style: TextStyle(color: ts.textColor, fontSize: 13)),
            Text('${(pct * 100).round()}%',
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 13)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
                value: pct,
                backgroundColor: ts.borderColor,
                valueColor: AlwaysStoppedAnimation(color),
                minHeight: 5),
          ),
        ])),
      ]),
    );
  }
}
