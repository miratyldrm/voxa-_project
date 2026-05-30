import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';
import '../services/theme_service.dart';
import '../services/llm_service.dart'; // <--- LLMService bağlandı kral!

class ActiveQuizScreen extends StatefulWidget {
  final int timeLimit;
  final bool instantFeedback;
  final List<String> selectedLevels;
  final int questionCount;
  final bool isLearningMode;

  const ActiveQuizScreen({
    super.key,
    required this.timeLimit,
    required this.instantFeedback,
    required this.selectedLevels,
    required this.questionCount,
    this.isLearningMode = false,
  });

  @override
  State<ActiveQuizScreen> createState() => _ActiveQuizScreenState();
}

class _ActiveQuizScreenState extends State<ActiveQuizScreen>
    with TickerProviderStateMixin {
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

  // Animasyonlar
  late AnimationController _cardCtrl;
  late Animation<double> _cardAnim;
  late AnimationController _slideCtrl;
  late Animation<Offset> _slideAnim;

  // Zamanlayıcı
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    _cardCtrl = AnimationController(
        duration: const Duration(milliseconds: 400), vsync: this);
    _cardAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutBack),
    );
    _slideCtrl = AnimationController(
        duration: const Duration(milliseconds: 350), vsync: this);

    // Yana kayma (sıçrama) sorununu kökten çözen dikey süzülme animasyonu 🚀
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(
      CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic),
    );
    _remainingSeconds = widget.timeLimit;
    _loadQuizWords();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cardCtrl.dispose();
    _slideCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadQuizWords() async {
    final userId = UserSession().userId ?? 1;
    final db = await DatabaseHelper().database;

    final levelFilter = widget.selectedLevels.map((_) => '?').join(',');
    final args = [userId, ...widget.selectedLevels, widget.questionCount];

    final words = await db.rawQuery('''
      SELECT * FROM Words
      WHERE UserID = ? AND Level IN ($levelFilter)
      ORDER BY RANDOM() LIMIT ?
    ''', args);

    if (mounted) {
      setState(() {
        quizWords = words;
        isLoading = false;
      });
      if (words.isNotEmpty) {
        await _generateOptions(); // Şıkların hazır olmasını bekliyoruz

        // 🔥 DÜZELTME 1: Kart animasyonlarını beklemeden ANINDA tetikliyoruz!
        _cardCtrl.forward();
        _slideCtrl.forward();
        if (widget.timeLimit > 0) _startTimer();

        // İpucu yükleme işini arka plana atıyoruz, arayüzü kilitlemiyor 🚀
        _loadHint();
      }
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _remainingSeconds--;
        if (_remainingSeconds <= 0) {
          t.cancel();
          _timedOut = true;
          _handleAnswer('__TIMEOUT__');
        }
      });
    });
  }

  Future<void> _generateOptions() async {
    if (quizWords.isEmpty) return;
    final db = await DatabaseHelper().database;
    final correct = quizWords[currentIndex]['TurWordName'];
    final wrong = await db.rawQuery(
        'SELECT TurWordName FROM Words WHERE TurWordName != ? ORDER BY RANDOM() LIMIT 3',
        [correct]);
    final opts = wrong.map((e) => e['TurWordName'].toString()).toList()
      ..add(correct)
      ..shuffle();
    if (mounted) {
      setState(() {
        options = opts;
        _showHint = false;
        _timedOut = false;
      });
    }
  }

  /// 📌 GARANTİLİ LLM İPUCU TETİKLEYİCİ
  Future<void> _loadHint() async {
    if (quizWords.isEmpty) return;

    final currentWordMap = quizWords[currentIndex];
    final wordId = currentWordMap['WordID'] as int;
    final engWord = currentWordMap['EngWordName'] as String? ?? '';
    final turWord = currentWordMap['TurWordName'] as String? ?? '';

    // Ekranda eski cümlenin kalmaması için hemen temizleyip yükleniyor moduna alıyoruz
    if (mounted) {
      setState(() {
        _hintSentence = "Yapay zeka ipucu hazırlıyor...";
      });
    }

    final db = await DatabaseHelper().database;
    final samples =
        await db.query('WordSamples', where: 'WordID = ?', whereArgs: [wordId]);

    String? localSentence;
    if (samples.isNotEmpty) {
      localSentence = samples.first['Samples'] as String?;
    }

    if (localSentence != null && localSentence.trim().isNotEmpty) {
      // Eğer yerel veritabanında geçerli bir cümle varsa onu bas
      if (mounted) {
        setState(() => _hintSentence = localSentence);
      }
    } else {
      // Yerelde yoksa veya boş metinse doğrudan canlı yapay zekaya istek atıyoruz
      try {
        final aiSentence =
            await LLMService().generateExampleSentence(engWord, turWord);
        if (mounted) {
          setState(() => _hintSentence = aiSentence);
        }
      } catch (e) {
        if (mounted) {
          setState(
              () => _hintSentence = "Örnek cümle oluşturulamadı: $engWord");
        }
      }
    }
  }

  Future<void> _handleAnswer(String selected) async {
    if (_selectedOption != null) return;
    _timer?.cancel();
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

    final delay = widget.instantFeedback ? 1000 : 300;
    await Future.delayed(Duration(milliseconds: delay));
    if (!mounted) return;

    if (currentIndex < quizWords.length - 1) {
      _cardCtrl.reset();
      _slideCtrl.reset();
      setState(() {
        currentIndex++;
        _selectedOption = null;
      });
      if (widget.timeLimit > 0) {
        setState(() => _remainingSeconds = widget.timeLimit);
        _startTimer();
      }

      await _generateOptions(); // Şıklar hızlıca üretilsin

      // 🔥 DÜZELTME 2: Sonraki soruya geçerken de kart animasyonunu anında uçuruyoruz!
      _cardCtrl.forward();
      _slideCtrl.forward();

      // İpucunu yine arka planda, animasyonu bozmayacak şekilde asenkron tetikliyoruz
      _loadHint();
    } else {
      setState(() => isFinished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();
    if (isLoading) {
      return Scaffold(
          backgroundColor: ts.scaffoldBg,
          body: const Center(
              child: CircularProgressIndicator(color: ThemeService.accent)));
    }

    if (quizWords.isEmpty) {
      return Scaffold(
        backgroundColor: ts.scaffoldBg,
        body: SafeArea(
            child: Center(
                child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.search_off_rounded, size: 70, color: ts.subTextColor),
            const SizedBox(height: 20),
            Text('Kelime bulunamadı',
                style: TextStyle(
                    color: ts.textColor,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
                'Seçilen seviyelerde kelime yok. Öğren sekmesinden kelime ekleyin.',
                textAlign: TextAlign.center,
                style: TextStyle(color: ts.subTextColor, fontSize: 14)),
            const SizedBox(height: 24),
            ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Geri Dön')),
          ]),
        ))),
      );
    }

    if (isFinished) return _buildResult(ts);

    final word = quizWords[currentIndex];
    final consecutive = word['ConsecutiveCorrect'] as int? ?? 0;
    final picturePath = word['Picture'] as String? ?? '';
    final hasImage = picturePath.isNotEmpty && File(picturePath).existsSync();

    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      body: SafeArea(
          child: Column(children: [
        // Üst bar
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
          child: Row(children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                      color: ts.cardBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: ts.borderColor)),
                  child:
                      Icon(Icons.close_rounded, color: ts.textColor, size: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (currentIndex + 1) / quizWords.length,
                backgroundColor: ts.borderColor,
                valueColor: const AlwaysStoppedAnimation(ThemeService.accent),
                minHeight: 7,
              ),
            )),
            const SizedBox(width: 12),
            // Sayaç
            if (widget.timeLimit > 0)
              _timerWidget(ts)
            else
              Text('${currentIndex + 1}/${quizWords.length}',
                  style: TextStyle(color: ts.subTextColor, fontSize: 13)),
          ]),
        ),
        const SizedBox(height: 16),

        // Soru kartı
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: SlideTransition(
            position: _slideAnim,
            child: ScaleTransition(
              scale: _cardAnim,
              child: _buildQuestionCard(
                  word, hasImage, picturePath, consecutive, ts),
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
                  .map((opt) => _buildOption(opt, word['TurWordName'], ts))
                  .toList()),
        )),
      ])),
    );
  }

  Widget _timerWidget(ThemeService ts) {
    final pct = _remainingSeconds / widget.timeLimit;
    final color = pct > 0.5
        ? ThemeService.green
        : pct > 0.25
            ? ThemeService.yellow
            : ThemeService.red;
    return Container(
      width: 44,
      height: 44,
      child: Stack(alignment: Alignment.center, children: [
        CircularProgressIndicator(
            value: pct,
            backgroundColor: ts.borderColor,
            color: color,
            strokeWidth: 3),
        Text('$_remainingSeconds',
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> word, bool hasImage,
      String picturePath, int consecutive, ThemeService ts) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ts.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ts.borderColor),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 6))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (hasImage)
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              child: Image.file(File(picturePath),
                  height: 130, width: double.infinity, fit: BoxFit.cover),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, hasImage ? 14 : 24, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('Bu kelimenin Türkçe anlamı nedir?',
                    style: TextStyle(color: ts.subTextColor, fontSize: 12)),
                const SizedBox(height: 10),
                Text(word['EngWordName'] ?? '',
                    style: const TextStyle(
                        color: ThemeService.accent,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1)),
                const SizedBox(height: 12),
                // 6 tekrar
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  ...List.generate(
                      6,
                      (i) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: i < consecutive
                                  ? ThemeService.green
                                  : ts.borderColor,
                              shape: BoxShape.circle,
                            ),
                          )),
                  const SizedBox(width: 6),
                  Text('$consecutive/6',
                      style: TextStyle(color: ts.subTextColor, fontSize: 10)),
                ]),
                // İpucu Butonu
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => setState(() => _showHint = !_showHint),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: _showHint
                          ? ThemeService.yellow.withOpacity(0.1)
                          : ts.borderColor.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: _showHint
                              ? ThemeService.yellow.withOpacity(0.4)
                              : Colors.transparent),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.lightbulb_outline_rounded,
                          color:
                              _showHint ? ThemeService.yellow : ts.subTextColor,
                          size: 15),
                      const SizedBox(width: 5),
                      Text(_showHint ? 'İpucunu Gizle' : 'İpucu Göster',
                          style: TextStyle(
                              color: _showHint
                                  ? ThemeService.yellow
                                  : ts.subTextColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w500)),
                    ]),
                  ),
                ),
                if (_showHint) ...[
                  const SizedBox(height: 8),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    alignment: Alignment.topCenter,
                    child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: ThemeService.yellow.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: ThemeService.yellow.withOpacity(0.25)),
                        ),
                        child: Text(
                            _hintSentence ?? "Yapay zeka ipucu hazırlıyor...",
                            style: const TextStyle(
                                color: ThemeService.yellow,
                                fontSize: 13,
                                fontStyle: FontStyle.italic),
                            textAlign: TextAlign.center)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(String opt, String correct, ThemeService ts) {
    Color bg = ts.cardBg;
    Color borderColor = ts.borderColor;
    Color txtColor = ts.textColor;
    Widget? trailing;

    if (_selectedOption != null && widget.instantFeedback) {
      if (opt == correct) {
        bg = ThemeService.green.withOpacity(0.12);
        borderColor = ThemeService.green;
        txtColor = ThemeService.green;
        trailing = const Icon(Icons.check_circle_rounded,
            color: ThemeService.green, size: 20);
      } else if (opt == _selectedOption) {
        bg = ThemeService.red.withOpacity(0.12);
        borderColor = ThemeService.red;
        txtColor = ThemeService.red;
        trailing =
            const Icon(Icons.cancel_rounded, color: ThemeService.red, size: 20);
      }
    } else if (_selectedOption != null && !widget.instantFeedback) {
      if (opt == _selectedOption) {
        bg = ThemeService.accent.withOpacity(0.12);
        borderColor = ThemeService.accent;
        txtColor = ThemeService.accent;
      }
    }

    return GestureDetector(
      onTap: () => _handleAnswer(opt),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1.5)),
        child: Row(children: [
          Expanded(
              child: Text(opt,
                  style: TextStyle(
                      color: txtColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w600))),
          if (trailing != null) trailing,
        ]),
      ),
    );
  }

  Widget _buildResult(ThemeService ts) {
    final total = quizWords.length;
    final pct = total > 0 ? (correctCount / total * 100).round() : 0;
    final emoji = pct >= 80
        ? '🏆'
        : pct >= 60
            ? '⭐'
            : pct >= 40
                ? '💪'
                : '📚';
    final msg = pct >= 80
        ? 'Mükemmel!'
        : pct >= 60
            ? 'Çok İyi!'
            : pct >= 40
                ? 'İyi Gidiyorsun!'
                : 'Daha fazla çalış!';

    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      body: SafeArea(
          child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const SizedBox(height: 20),
          Text(emoji, style: const TextStyle(fontSize: 80)),
          const SizedBox(height: 16),
          Text(msg,
              style: TextStyle(
                  color: ts.textColor,
                  fontSize: 28,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 28),

          // Sonuç kartları
          Row(children: [
            _resultCard('Doğru', correctCount.toString(), ThemeService.green,
                Icons.check_circle_outline_rounded, ts),
            const SizedBox(width: 12),
            _resultCard('Yanlış', wrongCount.toString(), ThemeService.red,
                Icons.cancel_outlined, ts),
            const SizedBox(width: 12),
            _resultCard('Başarı', '%$pct', ThemeService.accent,
                Icons.star_outline_rounded, ts),
          ]),
          const SizedBox(height: 20),

          // Puan çubuğu
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: ts.cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ts.borderColor)),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Başarı Oranı',
                    style: TextStyle(color: ts.subTextColor, fontSize: 13)),
                Text('%$pct',
                    style: TextStyle(
                        color:
                            pct >= 60 ? ThemeService.green : ThemeService.red,
                        fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct / 100,
                  backgroundColor: ts.borderColor,
                  valueColor: AlwaysStoppedAnimation(
                      pct >= 60 ? ThemeService.green : ThemeService.red),
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '6 Sefer Tekrar algoritması kelimelerinizi otomatik planladı.',
                style: TextStyle(color: ts.subTextColor, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ]),
          ),
          const SizedBox(height: 24),

          Row(children: [
            Expanded(
                child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: ts.borderColor),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text('Geri', style: TextStyle(color: ts.textColor)),
            )),
            const SizedBox(width: 12),
            Expanded(
                child: ElevatedButton(
              onPressed: () {
                setState(() {
                  currentIndex = 0;
                  correctCount = 0;
                  wrongCount = 0;
                  isFinished = false;
                  isLoading = true;
                  _selectedOption = null;
                  _remainingSeconds = widget.timeLimit;
                });
                _loadQuizWords();
              },
              child: const Text('Tekrar'),
            )),
          ]),
        ]),
      )),
    );
  }

  Widget _resultCard(
      String label, String value, Color color, IconData icon, ThemeService ts) {
    return Expanded(
        child: Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value,
            style: TextStyle(
                color: color, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(color: ts.subTextColor, fontSize: 11)),
      ]),
    ));
  }
}
