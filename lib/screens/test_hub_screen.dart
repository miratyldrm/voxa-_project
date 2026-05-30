import 'package:flutter/material.dart';
import '../services/theme_service.dart';
import 'active_quiz_screen.dart';
import 'wordle_screen.dart';
import 'word_chain_screen.dart';
import 'flashcard_screen.dart';

class TestHubScreen extends StatefulWidget {
  const TestHubScreen({super.key});
  @override
  State<TestHubScreen> createState() => _TestHubScreenState();
}

class _TestHubScreenState extends State<TestHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  // Sınav ayarları
  bool _instantFeedback = true;
  bool _timedExam = false;
  int _timeSeconds = 60;
  int _questionCount = 20;
  List<String> _selectedLevels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

  @override
  void initState() {
    super.initState();
    ThemeService().addListener(_onThemeChange);
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    ThemeService().removeListener(_onThemeChange);
    super.dispose();
  }

  // Tema değişikliğini dinleyen ve ekranı tazeleyen eksik metot
  void _onThemeChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();
    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      body: SafeArea(
          child: Column(children: [
        // Başlık
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
          child: Row(children: [
            Text('Test Merkezi',
                style: TextStyle(
                    color: ts.textColor,
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
            const Spacer(),
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                  color: ThemeService.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.bolt_rounded,
                  color: ThemeService.accent, size: 22),
            ),
          ]),
        ),
        const SizedBox(height: 16),

        // Tab bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
                color: ts.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ts.borderColor)),
            child: TabBar(
              controller: _tabCtrl,
              indicator: BoxDecoration(
                  color: ThemeService.accent,
                  borderRadius: BorderRadius.circular(10)),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: ts.subTextColor,
              labelStyle:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              padding: const EdgeInsets.all(4),
              tabs: const [Tab(text: '📝   Sınav'), Tab(text: '🎮   Oyunlar')],
            ),
          ),
        ),
        const SizedBox(height: 12),

        Expanded(
            child: TabBarView(
          controller: _tabCtrl,
          children: [_buildExamTab(ts), _buildGamesTab(ts)],
        )),
      ])),
    );
  }

  // ─── SINAV SEKMESİ ─────────────────────────────────────────────────────────
  Widget _buildExamTab(ThemeService ts) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── SINAV MERKEZİ KARTI ────────────────────────────────────────────
        _examCard(ts),
        const SizedBox(height: 16),

        // ── KELİME SEVİYELERİ ──────────────────────────────────────────────
        _sectionLabel('📊   Kelime Seviyeleri', ts),
        const SizedBox(height: 10),
        _levelSelector(ts),
      ]),
    );
  }

  Widget _examCard(ThemeService ts) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ts.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ts.borderColor),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Başlık
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: ThemeService.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.psychology_outlined,
                color: ThemeService.accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('SINAV MERKEZİ',
                    style: TextStyle(
                        color: ts.textColor,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5)),
                Text('Kendini test et ve seviyeni gör',
                    style: TextStyle(color: ts.subTextColor, fontSize: 12)),
              ])),
        ]),
        Divider(color: ts.borderColor, height: 28),

        // Soru sayısı slider
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('$_questionCount Soru Hazır',
              style: TextStyle(
                  color: ts.textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
          Text('$_questionCount',
              style: const TextStyle(
                  color: ThemeService.accent,
                  fontSize: 14,
                  fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 6),
        _buildSlider(
          value: _questionCount.toDouble(),
          min: 5,
          max: 50,
          divisions: 9,
          onChanged: (v) => setState(() => _questionCount = v.round()),
          ts: ts,
        ),
        const SizedBox(height: 12),

        // Anlık Geri Bildirim toggle
        _toggle('Anlık Geri Bildirim', _instantFeedback,
            (v) => setState(() => _instantFeedback = v), ts),
        const SizedBox(height: 8),

        // Süreli Sınav toggle
        _toggle('Süreli Sınav', _timedExam,
            (v) => setState(() => _timedExam = v), ts),

        // Süre slider - sadece süreli açıksa
        if (_timedExam) ...[
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('$_timeSeconds Saniye Süre',
                style: TextStyle(
                    color: ts.textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
            Text('$_timeSeconds',
                style: const TextStyle(
                    color: ThemeService.red,
                    fontSize: 14,
                    fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 6),
          _buildSlider(
            value: _timeSeconds.toDouble(),
            min: 10,
            max: 120,
            divisions: 11,
            onChanged: (v) => setState(() => _timeSeconds = v.round()),
            ts: ts,
            activeColor: ThemeService.red,
          ),
        ],

        const SizedBox(height: 16),

        // Başla butonu
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _startExam,
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeService.accent,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8),
            ),
            child: const Text('SINAVA BAŞLA'),
          ),
        ),
      ]),
    );
  }

  Widget _buildSlider({
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
    required ThemeService ts,
    Color? activeColor,
  }) {
    final color = activeColor ?? ThemeService.accent;
    return SliderTheme(
      data: SliderThemeData(
        activeTrackColor: color,
        inactiveTrackColor: ts.borderColor,
        thumbColor: color,
        overlayColor: color.withOpacity(0.15),
        trackHeight: 5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      ),
      child: Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged),
    );
  }

  Widget _toggle(
      String title, bool value, ValueChanged<bool> onChanged, ThemeService ts) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(title, style: TextStyle(color: ts.textColor, fontSize: 14)),
      Switch(
        value: value,
        onChanged: onChanged,
        activeColor: ThemeService.accent,
        inactiveTrackColor: ts.borderColor,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    ]);
  }

  Widget _levelSelector(ThemeService ts) {
    final levels = {
      'A1': const Color(0xFF4CAF50),
      'A2': const Color(0xFF8BC34A),
      'B1': const Color(0xFFFFC107),
      'B2': const Color(0xFFFF9800),
      'C1': const Color(0xFFF44336),
      'C2': const Color(0xFF9C27B0),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: ts.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: ts.borderColor)),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Seviye seç',
              style: TextStyle(color: ts.subTextColor, fontSize: 12)),
          GestureDetector(
            onTap: () => setState(() {
              _selectedLevels = _selectedLevels.length == levels.length
                  ? []
                  : levels.keys.toList();
            }),
            child: Text(
              _selectedLevels.length == levels.length
                  ? 'Hepsini kaldır'
                  : 'Hepsini seç',
              style: const TextStyle(
                  color: ThemeService.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: levels.entries.map((e) {
            final sel = _selectedLevels.contains(e.key);
            return GestureDetector(
              onTap: () => setState(() {
                if (sel) {
                  if (_selectedLevels.length > 1) _selectedLevels.remove(e.key);
                } else {
                  _selectedLevels.add(e.key);
                }
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 52,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: sel
                      ? e.value.withOpacity(0.18)
                      : ts.borderColor.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: sel ? e.value : Colors.transparent, width: 2),
                ),
                child: Column(children: [
                  Text(e.key,
                      style: TextStyle(
                          color: sel ? e.value : ts.subTextColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                  const SizedBox(height: 3),
                  Icon(sel ? Icons.check_circle_rounded : Icons.circle_outlined,
                      color: sel ? e.value : ts.subTextColor, size: 14),
                ]),
              ),
            );
          }).toList(),
        ),
      ]),
    );
  }

  Widget _sectionLabel(String title, ThemeService ts) => Text(title,
      style: TextStyle(
          color: ts.subTextColor,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3));

  void _startExam() {
    if (_selectedLevels.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('En az bir seviye seçin!'),
            behavior: SnackBarBehavior.floating),
      );
      return;
    }
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActiveQuizScreen(
            timeLimit: _timedExam ? _timeSeconds : 0,
            instantFeedback: _instantFeedback,
            selectedLevels: _selectedLevels,
            questionCount: _questionCount,
          ),
        ));
  }

  // ─── OYUNLAR SEKMESİ ───────────────────────────────────────────────────────
  Widget _buildGamesTab(ThemeService ts) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(children: [
        _gameCard(
            icon: Icons.grid_on_rounded,
            title: 'Wordle',
            subtitle: 'Kelime uzunluğuna göre dinamik hak',
            color: const Color(0xFF4CAF50),
            tag: 'KELİME TAHMİN',
            onTap: () =>
                Navigator.push(context, _pageRoute(const WordleScreen())),
            ts: ts),
        const SizedBox(height: 12),
        _gameCard(
            icon: Icons.link_rounded,
            title: 'Kelime Zinciri',
            subtitle: 'Son harften yeni kelime türet',
            color: const Color(0xFFFF9800),
            tag: 'ZİNCİR',
            onTap: () =>
                Navigator.push(context, _pageRoute(const WordChainScreen())),
            ts: ts),
        const SizedBox(height: 12),
        _gameCard(
            icon: Icons.style_rounded,
            title: 'Flashcards',
            subtitle: 'Kartı çevir, anlamı öğren',
            color: const Color(0xFF7C6FFF),
            tag: 'HAFIZA',
            onTap: () =>
                Navigator.push(context, _pageRoute(const FlashcardScreen())),
            ts: ts),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ThemeService.accent.withOpacity(0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ThemeService.accent.withOpacity(0.2)),
          ),
          child: Row(children: [
            const Icon(Icons.info_outline_rounded,
                color: ThemeService.accent, size: 18),
            const SizedBox(width: 10),
            Expanded(
                child: Text(
                    'Kelime listeniz büyüdükçe oyunlar daha eğlenceli olur!',
                    style: TextStyle(color: ts.subTextColor, fontSize: 12))),
          ]),
        ),
        const SizedBox(height: 20),
      ]),
    );
  }

  Route _pageRoute(Widget screen) => PageRouteBuilder(
        pageBuilder: (_, a, __) => screen,
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
              .animate(
                  CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 300),
      );

  Widget _gameCard(
      {required IconData icon,
      required String title,
      required String subtitle,
      required Color color,
      required String tag,
      required VoidCallback onTap,
      required ThemeService ts}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: ts.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ts.borderColor)),
        child: Row(children: [
          Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: color, size: 28)),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  Text(title,
                      style: TextStyle(
                          color: ts.textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(tag,
                        style: TextStyle(
                            color: color,
                            fontSize: 9,
                            fontWeight: FontWeight.bold)),
                  ),
                ]),
                const SizedBox(height: 3),
                Text(subtitle,
                    style: const TextStyle(
                        color: Color(0xFF9090A0), fontSize: 12)),
              ])),
          Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.arrow_forward_ios_rounded,
                  color: color, size: 16)),
        ]),
      ),
    );
  }
}
