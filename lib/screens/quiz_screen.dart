import 'dart:io';
import 'package:flutter/material.dart';
import '../services/theme_service.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> quizWords = [];
  List<String> options = [];
  int currentIndex = 0;
  bool isFinished = false;
  bool isLoading = true;
  String? _selectedOption;
  int correctCount = 0;
  int wrongCount = 0;
  bool _showHint = false;
  String? _hintSentence;
  late AnimationController _animCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    ThemeService().addListener(_onThemeChange);
    _animCtrl = AnimationController(
        duration: const Duration(milliseconds: 350), vsync: this);
    _scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutBack),
    );
    _loadQuizWords();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    ThemeService().removeListener(_onThemeChange);
    super.dispose();
  }

  Future<void> _loadQuizWords() async {
    final userId = UserSession().userId ?? 1;
    final dailyGoal = UserSession().dailyWordGoal;
    final words = await DatabaseHelper().getTodayQuizWords(userId, dailyGoal);
    if (mounted) {
      setState(() {
        quizWords = words;
        isLoading = false;
      });
      if (words.isNotEmpty) {
        _generateOptions();
        _loadHint();
        _animCtrl.forward();
      }
    }
  }

  Future<void> _generateOptions() async {
    if (quizWords.isEmpty) return;
    final db = await DatabaseHelper().database;
    final correct = quizWords[currentIndex]['TurWordName'];
    final wrong = await db.rawQuery(
      'SELECT TurWordName FROM Words WHERE TurWordName != ? ORDER BY RANDOM() LIMIT 3',
      [correct],
    );
    final opts = wrong.map((e) => e['TurWordName'].toString()).toList()
      ..add(correct)
      ..shuffle();
    if (mounted)
      setState(() {
        options = opts;
        _showHint = false;
      });
  }

  Future<void> _loadHint() async {
    if (quizWords.isEmpty) return;
    final wordId = quizWords[currentIndex]['WordID'] as int;
    final db = await DatabaseHelper().database;
    final samples =
        await db.query('WordSamples', where: 'WordID = ?', whereArgs: [wordId]);
    final sentence =
        samples.isNotEmpty ? samples.first['Samples'] as String? : null;
    if (mounted)
      setState(() => _hintSentence =
          (sentence != null && sentence.isNotEmpty) ? sentence : null);
  }

  Future<void> _handleAnswer(String selected) async {
    if (_selectedOption != null) return;
    final correct = quizWords[currentIndex]['TurWordName'];
    final isCorrect = selected == correct;
    setState(() {
      _selectedOption = selected;
      if (isCorrect)
        correctCount++;
      else
        wrongCount++;
    });

    final wordId = quizWords[currentIndex]['WordID'] as int;
    final userId = UserSession().userId ?? 1;
    await DatabaseHelper().updateWordAfterAnswer(wordId, isCorrect, userId);

    await Future.delayed(const Duration(milliseconds: 950));
    if (!mounted) return;
    if (currentIndex < quizWords.length - 1) {
      _animCtrl.reset();
      setState(() {
        currentIndex++;
        _selectedOption = null;
      });
      await _generateOptions();
      await _loadHint();
      _animCtrl.forward();
    } else {
      setState(() => isFinished = true);
    }
  }

  void _onThemeChange() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? ts.scaffoldBg : const Color(0xFFF5F5F7);
    final cardBg = isDark ? ts.cardBg : Colors.white;
    final border = isDark ? ts.borderColor : const Color(0xFFE8E8E8);
    final textColor = isDark ? Colors.white : ts.cardBg;
    final subColor = isDark ? const Color(0xFF9090A0) : const Color(0xFF808090);

    if (isLoading)
      return Scaffold(
          backgroundColor: bg,
          body: const Center(
              child: CircularProgressIndicator(color: Color(0xFF7C6FFF))));

    if (quizWords.isEmpty) {
      return Scaffold(
        backgroundColor: bg,
        body: SafeArea(
            child: Center(
                child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.check_circle_outline_rounded,
                color: Color(0xFF4CAF50), size: 80),
            const SizedBox(height: 20),
            Text('Bugünlük Bitti!',
                style: TextStyle(
                    color: textColor,
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text('Tüm kelimeleri tamamladın. Yarın tekrar gel!',
                textAlign: TextAlign.center,
                style: TextStyle(color: subColor, fontSize: 15)),
          ]),
        ))),
      );
    }

    if (isFinished) return _buildResult(bg, cardBg, textColor, subColor);

    final word = quizWords[currentIndex];
    final consecutive = word['ConsecutiveCorrect'] as int? ?? 0;
    final picturePath = word['Picture'] as String? ?? '';
    final hasImage = picturePath.isNotEmpty && File(picturePath).existsSync();

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            // Üst bar
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
              child: Row(
                children: [
                  Text('Günlük Test',
                      style: TextStyle(
                          color: textColor,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: border)),
                    child: Text('${currentIndex + 1} / ${quizWords.length}',
                        style: TextStyle(color: subColor, fontSize: 13)),
                  ),
                ],
              ),
            ),
            // Progress bar
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (currentIndex + 1) / quizWords.length,
                  backgroundColor: border,
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF7C6FFF)),
                  minHeight: 5,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Soru kartı
            ScaleTransition(
              scale: _scaleAnim,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    children: [
                      // Resim ipucu (varsa)
                      if (hasImage)
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(24)),
                          child: Image.file(
                            File(picturePath),
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      Padding(
                        padding:
                            EdgeInsets.fromLTRB(22, hasImage ? 16 : 26, 22, 20),
                        child: Column(
                          children: [
                            Text('Bu kelimenin Türkçe anlamı nedir?',
                                style:
                                    TextStyle(color: subColor, fontSize: 13)),
                            const SizedBox(height: 10),
                            Text(
                              word['EngWordName'] ?? '',
                              style: const TextStyle(
                                  color: Color(0xFF7C6FFF),
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1),
                            ),
                            const SizedBox(height: 12),
                            // 6 tekrar noktaları
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                  6,
                                  (i) => Container(
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 3),
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: i < consecutive
                                              ? const Color(0xFF4CAF50)
                                              : border,
                                          shape: BoxShape.circle,
                                        ),
                                      )),
                            ),
                            const SizedBox(height: 4),
                            Text('$consecutive/6 tekrar',
                                style:
                                    TextStyle(color: subColor, fontSize: 11)),

                            // İpucu satırı
                            if (_hintSentence != null || !hasImage) ...[
                              const SizedBox(height: 12),
                              GestureDetector(
                                onTap: () =>
                                    setState(() => _showHint = !_showHint),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.lightbulb_outline_rounded,
                                        color: _showHint
                                            ? const Color(0xFFFFC107)
                                            : subColor,
                                        size: 16),
                                    const SizedBox(width: 4),
                                    Text(
                                      _showHint
                                          ? 'İpucunu Gizle'
                                          : 'İpucu Göster',
                                      style: TextStyle(
                                        color: _showHint
                                            ? const Color(0xFFFFC107)
                                            : subColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_showHint && _hintSentence != null) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFC107)
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFFFFC107)
                                            .withOpacity(0.3)),
                                  ),
                                  child: Text(
                                    '"$_hintSentence"',
                                    style: const TextStyle(
                                        color: Color(0xFFFFC107),
                                        fontSize: 13,
                                        fontStyle: FontStyle.italic),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                              if (_showHint && _hintSentence == null) ...[
                                const SizedBox(height: 8),
                                Text('Bu kelime için ipucu eklenmemiş.',
                                    style: TextStyle(
                                        color: subColor, fontSize: 12)),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Şıklar
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  children: options
                      .map((opt) => _buildOption(
                          opt, word['TurWordName'], cardBg, border, textColor))
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOption(
      String opt, String correct, Color cardBg, Color border, Color textColor) {
    Color bg = cardBg;
    Color borderColor = border;
    Color txtColor = textColor;

    if (_selectedOption != null) {
      if (opt == correct) {
        bg = const Color(0xFF4CAF50).withOpacity(0.15);
        borderColor = const Color(0xFF4CAF50);
        txtColor = const Color(0xFF4CAF50);
      } else if (opt == _selectedOption) {
        bg = const Color(0xFFCF6679).withOpacity(0.15);
        borderColor = const Color(0xFFCF6679);
        txtColor = const Color(0xFFCF6679);
      }
    }

    return GestureDetector(
      onTap: () => _handleAnswer(opt),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Center(
          child: Text(opt,
              style: TextStyle(
                  color: txtColor, fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Widget _buildResult(Color bg, Color cardBg, Color textColor, Color subColor) {
    final total = quizWords.length;
    final pct = total > 0 ? (correctCount / total * 100).round() : 0;
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.stars_rounded,
                  color: Color(0xFFFFC107), size: 90),
              const SizedBox(height: 24),
              Text('Harika İş! 🎉',
                  style: TextStyle(
                      color: textColor,
                      fontSize: 30,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _resStat('Doğru', correctCount.toString(),
                      const Color(0xFF4CAF50), textColor),
                  _resStat('Yanlış', wrongCount.toString(),
                      const Color(0xFFCF6679), textColor),
                  _resStat(
                      'Başarı', '%$pct', const Color(0xFF7C6FFF), textColor),
                ],
              ),
              const SizedBox(height: 30),
              Text(
                '6 Sefer Tekrar algoritması kelimeleri otomatik planladı.\nGünlük pratiğini sürdür!',
                textAlign: TextAlign.center,
                style: TextStyle(color: subColor, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resStat(String label, String value, Color color, Color textColor) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color, fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(color: Color(0xFF9090A0), fontSize: 13)),
      ],
    );
  }
}
