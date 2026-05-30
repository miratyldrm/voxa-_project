import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';
import '../services/theme_service.dart';

class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});
  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> cards = [];
  int currentIndex = 0;
  bool isFlipped = false;
  bool isLoading = true;
  int knewCount = 0;
  int didntKnowCount = 0;
  bool sessionDone = false;

  late AnimationController _flipCtrl;
  late Animation<double> _flipAnim;

  @override
  void initState() {
    super.initState();
    _flipCtrl = AnimationController(
        duration: const Duration(milliseconds: 400), vsync: this);
    _flipAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipCtrl, curve: Curves.easeInOut),
    );
    _loadCards();
  }

  @override
  void dispose() {
    _flipCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCards() async {
    final userId = UserSession().userId ?? 1;
    final allWords = await DatabaseHelper().getAllWords(userId);
    // Öğrenilmemişleri önce göster, karıştır
    final notLearned =
        allWords.where((w) => (w['IsLearned'] as int?) != 1).toList();
    final learned =
        allWords.where((w) => (w['IsLearned'] as int?) == 1).toList();
    notLearned.shuffle();
    learned.shuffle();
    final combined = [...notLearned, ...learned];
    if (mounted)
      setState(() {
        cards = combined;
        isLoading = false;
      });
  }

  void _flipCard() {
    if (isFlipped) {
      _flipCtrl.reverse();
    } else {
      _flipCtrl.forward();
    }
    setState(() => isFlipped = !isFlipped);
  }

  void _nextCard(bool knew) {
    if (knew)
      knewCount++;
    else
      didntKnowCount++;
    if (currentIndex < cards.length - 1) {
      _flipCtrl.reset();
      setState(() {
        currentIndex++;
        isFlipped = false;
      });
    } else {
      setState(() => sessionDone = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();
    final bg = ts.scaffoldBg;
    final textColor = ts.textColor;
    final subColor = ts.subTextColor;

    if (isLoading)
      return Scaffold(
          backgroundColor: bg,
          body: const Center(
              child: CircularProgressIndicator(color: Color(0xFF7C6FFF))));

    if (cards.isEmpty) {
      return Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
            title: Text('Flashcards', style: TextStyle(color: textColor)),
            leading: IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: textColor),
                onPressed: () => Navigator.pop(context))),
        body: Center(
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.style_outlined, size: 60, color: subColor),
          const SizedBox(height: 16),
          Text('Henüz kelime yok!',
              style: TextStyle(
                  color: textColor, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Kelime ekleyerek başlayabilirsin.',
              style: TextStyle(color: subColor)),
        ])),
      );
    }

    if (sessionDone) {
      return Scaffold(
        backgroundColor: bg,
        body: SafeArea(
            child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.auto_stories_rounded,
                color: Color(0xFF7C6FFF), size: 80),
            const SizedBox(height: 24),
            Text('Oturum Tamamlandı! 🎯',
                style: TextStyle(
                    color: textColor,
                    fontSize: 26,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _statCol(
                  'Bildim ✓', knewCount.toString(), const Color(0xFF4CAF50)),
              _statCol('Bilmedim ✗', didntKnowCount.toString(),
                  const Color(0xFFCF6679)),
              _statCol(
                  'Toplam', cards.length.toString(), const Color(0xFF7C6FFF)),
            ]),
            const SizedBox(height: 32),
            SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      currentIndex = 0;
                      knewCount = 0;
                      didntKnowCount = 0;
                      sessionDone = false;
                      isFlipped = false;
                      cards.shuffle();
                    });
                    _flipCtrl.reset();
                  },
                  child: const Text('Tekrar Başla'),
                )),
            const SizedBox(height: 12),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Çık',
                    style: TextStyle(color: Color(0xFF9090A0)))),
          ]),
        )),
      );
    }

    final word = cards[currentIndex];
    final picturePath = word['Picture'] as String? ?? '';
    final hasImage = picturePath.isNotEmpty && File(picturePath).existsSync();
    final consecutive = word['ConsecutiveCorrect'] as int? ?? 0;
    final isLearned = (word['IsLearned'] as int?) == 1;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text('Flashcards', style: TextStyle(color: textColor)),
        leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: textColor),
            onPressed: () => Navigator.pop(context)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
                child: Text('${currentIndex + 1}/${cards.length}',
                    style: TextStyle(color: subColor, fontSize: 14))),
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (currentIndex + 1) / cards.length,
                backgroundColor: ts.borderColor,
                valueColor: const AlwaysStoppedAnimation(Color(0xFF7C6FFF)),
                minHeight: 5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // İstatistik
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('✓ Bildim: $knewCount',
                      style: const TextStyle(
                          color: Color(0xFF4CAF50),
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  Text('✗ Bilmedim: $didntKnowCount',
                      style: const TextStyle(
                          color: Color(0xFFCF6679),
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ]),
          ),
          const SizedBox(height: 16),

          // Kart - çevrilebilir
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: GestureDetector(
                onTap: _flipCard,
                child: AnimatedBuilder(
                  animation: _flipAnim,
                  builder: (ctx, child) {
                    final angle = _flipAnim.value * pi;
                    final isFront = angle < pi / 2;
                    return Transform(
                      transform: Matrix4.rotationY(angle),
                      alignment: Alignment.center,
                      child: isFront
                          ? _buildFrontCard(word, hasImage, picturePath,
                              consecutive, isLearned, ts)
                          : Transform(
                              transform: Matrix4.rotationY(pi),
                              alignment: Alignment.center,
                              child: _buildBackCard(word, ts),
                            ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Dokunma ipucu
          if (!isFlipped)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.touch_app_outlined, size: 16, color: subColor),
                const SizedBox(width: 4),
                Text('Türkçeyi görmek için kartı çevir',
                    style: TextStyle(color: subColor, fontSize: 12)),
              ]),
            ),

          // Butonlar
          if (isFlipped)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              child: Row(children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _nextCard(false),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCF6679).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: const Color(0xFFCF6679).withOpacity(0.5)),
                      ),
                      child: const Center(
                          child: Text('✗  Bilmedim',
                              style: TextStyle(
                                  color: Color(0xFFCF6679),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16))),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _nextCard(true),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: const Color(0xFF4CAF50).withOpacity(0.5)),
                      ),
                      child: const Center(
                          child: Text('✓  Bildim',
                              style: TextStyle(
                                  color: Color(0xFF4CAF50),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16))),
                    ),
                  ),
                ),
              ]),
            )
          else
            const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildFrontCard(Map<String, dynamic> word, bool hasImage,
      String picturePath, int consecutive, bool isLearned, ThemeService ts) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ts.cardBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: ts.borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (hasImage)
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              child: Image.file(File(picturePath),
                  height: 180, width: double.infinity, fit: BoxFit.cover),
            ),
          Expanded(
              child: Padding(
            padding: const EdgeInsets.all(28),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              // Seviye badge
              if (word['Level'] != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C6FFF).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: const Color(0xFF7C6FFF).withOpacity(0.3)),
                  ),
                  child: Text(word['Level'] as String,
                      style: const TextStyle(
                          color: Color(0xFF7C6FFF),
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ),
              Text(
                (word['EngWordName'] as String? ?? '').toUpperCase(),
                style: TextStyle(
                    color: ts.textColor,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              // 6 tekrar noktaları
              Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                      6,
                      (i) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: i < consecutive
                                  ? const Color(0xFF4CAF50)
                                  : ts.borderColor,
                              shape: BoxShape.circle,
                            ),
                          ))),
              if (isLearned) ...[
                const SizedBox(height: 8),
                const Text('✓ Öğrenildi',
                    style: TextStyle(
                        color: Color(0xFF4CAF50),
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ],
            ]),
          )),
        ],
      ),
    );
  }

  Widget _buildBackCard(Map<String, dynamic> word, ThemeService ts) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C6FFF), Color(0xFF5A4FCC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF7C6FFF).withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.translate_rounded, color: Colors.white54, size: 40),
          const SizedBox(height: 20),
          Text(
            word['TurWordName'] as String? ?? '',
            style: const TextStyle(
                color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            word['EngWordName'] as String? ?? '',
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 18,
                fontStyle: FontStyle.italic),
          ),
        ]),
      ),
    );
  }

  Widget _statCol(String label, String value, Color color) {
    return Column(children: [
      Text(value,
          style: TextStyle(
              color: color, fontSize: 28, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text(label,
          style: const TextStyle(color: Color(0xFF9090A0), fontSize: 12)),
    ]);
  }
}
