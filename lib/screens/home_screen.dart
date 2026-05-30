import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';
import '../services/theme_service.dart';
import 'active_quiz_screen.dart';
import 'story_creator_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int totalWords = 0;
  int _learnGoal = 10;
  bool _isInitializing = false;

  @override
  void initState() {
    super.initState();
    ThemeService().addListener(_onThemeChange);
    _learnGoal = UserSession().dailyWordGoal;
    _initWords();
  }

  @override
  void dispose() {
    ThemeService().removeListener(_onThemeChange);
    super.dispose();
  }

  void _onThemeChange() => setState(() {});

  /// İlk girişte Oxford kelimelerini otomatik yükle
  Future<void> _initWords() async {
    final userId = UserSession().userId ?? 1;
    final stats = await DatabaseHelper().getWordStats(userId);
    final total = stats['total'] ?? 0;

    if (total == 0 && !_isInitializing) {
      setState(() => _isInitializing = true);
      await _importAllOxford();
    } else {
      if (mounted) setState(() => totalWords = total);
    }
  }

  Future<void> _importAllOxford() async {
    try {
      final String response =
          await rootBundle.loadString('assets/oxford_words.json');
      final List<dynamic> data = json.decode(response);
      final userId = UserSession().userId ?? 1;
      for (var item in data) {
        await DatabaseHelper().insertWord(
          userId: userId,
          engWord: item['eng'] ?? '',
          turWord: item['tr'] ?? '',
          level: item['level'] ?? 'A1',
          isOxford: true,
        );
      }
    } catch (_) {}
    await _loadStats();
    if (mounted) setState(() => _isInitializing = false);
  }

  Future<void> _loadStats() async {
    final userId = UserSession().userId ?? 1;
    final stats = await DatabaseHelper().getWordStats(userId);
    if (mounted) setState(() => totalWords = stats['total'] ?? 0);
  }

  void _startLearning() async {
    final userId = UserSession().userId ?? 1;
    await DatabaseHelper()
        .updateUserSettings(userId, {'DailyWordGoal': _learnGoal});
    UserSession().dailyWordGoal = _learnGoal;
    if (!mounted) return;
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActiveQuizScreen(
            timeLimit: 0,
            instantFeedback: true,
            selectedLevels: const ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'],
            questionCount: _learnGoal,
            isLearningMode: true,
          ),
        )).then((_) => _loadStats());
  }

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();

    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),

              // Başlık
              Text('Merhaba 👋',
                  style: TextStyle(color: ts.subTextColor, fontSize: 14)),
              const SizedBox(height: 2),
              Text(UserSession().userName ?? 'Kullanıcı',
                  style: TextStyle(
                      color: ts.textColor,
                      fontSize: 28,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 28),

              // Yükleniyor göstergesi
              if (_isInitializing)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: ThemeService.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: ThemeService.accent.withOpacity(0.3)),
                  ),
                  child: Row(children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: ThemeService.accent),
                    ),
                    const SizedBox(width: 12),
                    Text('Kelimeler yükleniyor...',
                        style: TextStyle(color: ts.subTextColor, fontSize: 13)),
                  ]),
                ),

              // ── ÖĞRENME MODU KARTI ────────────────────────────────────
              _buildLearningCard(ts),
              const SizedBox(height: 16),

              // ── HİKAYE OLUŞTURUCU KARTI ──────────────────────────────
              _buildStoryCard(ts),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLearningCard(ThemeService ts) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: ts.cardBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: ts.borderColor),
        boxShadow: [
          BoxShadow(
            color: ThemeService.accent.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Başlık
        Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  ThemeService.accent,
                  ThemeService.accent.withOpacity(0.6)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.auto_stories_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ÖĞRENME MODU',
                  style: TextStyle(
                      color: ts.textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5)),
              const SizedBox(height: 2),
              Text('Yeni kelimeler keşfet ve ezberle',
                  style: TextStyle(color: ts.subTextColor, fontSize: 12)),
            ]),
          ),
          // Kelime sayısı badge
          if (totalWords > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: ThemeService.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$totalWords kelime',
                  style: const TextStyle(
                      color: ThemeService.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ),
        ]),

        Divider(color: ts.borderColor, height: 28),

        // Slider
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('$_learnGoal Kelime Hedefi',
              style: TextStyle(
                  color: ts.textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
          Text('$_learnGoal',
              style: const TextStyle(
                  color: ThemeService.accent,
                  fontSize: 14,
                  fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 6),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: ThemeService.accent,
            inactiveTrackColor: ts.borderColor,
            thumbColor: ThemeService.accent,
            overlayColor: ThemeService.accent.withOpacity(0.15),
            trackHeight: 5,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
          ),
          child: Slider(
            value: _learnGoal.toDouble(),
            min: 5,
            max: 50,
            divisions: 9,
            onChanged: (v) => setState(() => _learnGoal = v.round()),
          ),
        ),
        const SizedBox(height: 16),

        // Başla butonu
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed:
                (totalWords > 0 && !_isInitializing) ? _startLearning : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeService.accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 0,
              textStyle: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 1),
            ),
            child: Text(
              _isInitializing
                  ? 'Yükleniyor...'
                  : totalWords > 0
                      ? 'YOLCULUĞA BAŞLA'
                      : 'ÖNCE KELİME EKLE',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildStoryCard(ThemeService ts) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const StoryCreatorScreen())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: ts.cardBg,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
              color: ThemeService.accent.withOpacity(0.5), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: ThemeService.accent.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  ThemeService.accent.withOpacity(0.8),
                  const Color(0xFF29B6F6)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hikaye Oluşturucu',
                  style: TextStyle(
                      color: ts.textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('AI ile hikaye ve görsel yarat',
                  style: TextStyle(color: ts.subTextColor, fontSize: 13)),
            ]),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: ThemeService.accent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.arrow_forward_ios_rounded,
                color: ThemeService.accent, size: 18),
          ),
        ]),
      ),
    );
  }
}
