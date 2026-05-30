import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';
import '../services/theme_service.dart';

class WordleScreen extends StatefulWidget {
  const WordleScreen({super.key});
  @override
  State<WordleScreen> createState() => _WordleScreenState();
}

class _WordleScreenState extends State<WordleScreen>
    with TickerProviderStateMixin {
  // Oturum boyunca görülmüş/denenmiş kelimeler (aynı kelime tekrar gelmez)
  static final Set<String> _seenWords = {};

  String targetWord = '';
  String targetMeaning = '';
  List<String> attempts = [];
  String currentGuess = '';
  bool gameOver = false;
  bool won = false;
  bool isLoading = true;
  String? noWordMsg;
  Map<String, Color> keyColors = {};
  int wordLength = 0;
  int maxAttempts = 0;
  String? _hint; // örnek cümle
  bool _hintShown = false;

  // Tile reveal animasyonu için
  List<List<bool>> _revealed = [];

  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;

  static const Color _green = Color(0xFF4CAF50);
  static const Color _yellow = Color(0xFFFFC107);
  static const Color _grey = Color(0xFF4A4A5E);

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
        duration: const Duration(milliseconds: 500), vsync: this);
    _shakeAnim = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 6.0, end: 0.0), weight: 1),
    ]).animate(_shakeCtrl);
    _loadWord();
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  // Hak sayısı: harf_sayısı + 1, en az 4 en fazla 8
  int _maxAttempts(int len) => (len + 1).clamp(4, 8);

  Future<void> _loadWord() async {
    setState(() {
      isLoading = true;
      noWordMsg = null;
    });

    final userId = UserSession().userId ?? 1;
    final db = await DatabaseHelper().database;

    // Tüm kelimelerden görülmeyenleri çek — uzunluk 3-8 arası
    final seenList = _seenWords.isEmpty
        ? "'__none__'"
        : _seenWords.map((w) => "'${w.replaceAll("'", "''")}'").join(',');
    final rows = await db.rawQuery('''
      SELECT EngWordName, TurWordName, WordID FROM Words
      WHERE UserID = ?
        AND LENGTH(EngWordName) BETWEEN 3 AND 8
        AND LOWER(EngWordName) NOT IN ($seenList)
        AND EngWordName GLOB '[a-zA-Z]*'
      ORDER BY RANDOM()
      LIMIT 1
    ''', [userId]);

    // Görülmemiş kelime yoksa _seenWords'ü sıfırla ve tekrar dene
    if (rows.isEmpty) {
      _seenWords.clear();
      final retry = await db.rawQuery('''
        SELECT EngWordName, TurWordName, WordID FROM Words
        WHERE UserID = ?
          AND LENGTH(EngWordName) BETWEEN 3 AND 8
          AND EngWordName GLOB '[a-zA-Z]*'
        ORDER BY RANDOM()
        LIMIT 1
      ''', [userId]);

      if (retry.isEmpty) {
        if (mounted)
          setState(() {
            isLoading = false;
            noWordMsg =
                'Kelime bulunamadı.\n\nÖğren sekmesinden kelime ekle veya Oxford kelimelerini yükle.';
          });
        return;
      }
      _initWord(retry.first);
    } else {
      _initWord(rows.first);
    }

    // Örnek cümleyi yükle
    if (mounted) {
      final wId = int.tryParse(
              rows.isNotEmpty ? rows.first['WordID'].toString() : '0') ??
          0;
      if (wId > 0) {
        final samples = await db
            .query('WordSamples', where: 'WordID = ?', whereArgs: [wId]);
        if (samples.isNotEmpty && mounted) {
          setState(() => _hint = samples.first['Samples'] as String?);
        }
      }
    }
  }

  void _initWord(Map<String, dynamic> row) {
    final eng = (row['EngWordName'] as String).toLowerCase().trim();
    final tr = row['TurWordName'] as String;
    _seenWords.add(eng); // bu kelimeyi görüldü olarak işaretle
    final len = eng.length;
    final maxAtt = _maxAttempts(len);
    setState(() {
      targetWord = eng;
      targetMeaning = tr;
      wordLength = len;
      maxAttempts = maxAtt;
      attempts = [];
      currentGuess = '';
      gameOver = false;
      won = false;
      keyColors = {};
      _hint = null;
      _hintShown = false;
      isLoading = false;
      _revealed = List.generate(maxAtt, (_) => List.filled(len, false));
    });
  }

  // ─── KLAVYE ───────────────────────────────────────────────────────────────

  void _onKey(String key) {
    if (gameOver) return;
    HapticFeedback.lightImpact();
    if (key == 'DEL') {
      if (currentGuess.isNotEmpty) {
        setState(() =>
            currentGuess = currentGuess.substring(0, currentGuess.length - 1));
      }
    } else if (key == 'ENTER') {
      _submit();
    } else if (currentGuess.length < wordLength) {
      setState(() => currentGuess += key.toLowerCase());
    }
  }

  void _submit() {
    if (currentGuess.length != wordLength) {
      _shakeCtrl.forward(from: 0);
      _showSnack('$wordLength harf giriniz!', duration: 900);
      return;
    }

    final row = attempts.length;
    setState(() {
      attempts.add(currentGuess);
      currentGuess = '';
    });

    // Tile'ları sırayla aç (animasyon)
    for (int col = 0; col < wordLength; col++) {
      Future.delayed(Duration(milliseconds: col * 120), () {
        if (mounted) setState(() => _revealed[row][col] = true);
      });
    }

    Future.delayed(Duration(milliseconds: wordLength * 120 + 100), () {
      if (!mounted) return;
      _updateKeys(attempts[row]);

      if (attempts[row] == targetWord) {
        setState(() {
          won = true;
          gameOver = true;
        });
        Future.delayed(const Duration(milliseconds: 400), _showResult);
      } else if (attempts.length >= maxAttempts) {
        setState(() {
          gameOver = true;
        });
        Future.delayed(const Duration(milliseconds: 400), _showResult);
      }

      // İpucu: son 2 hakta otomatik göster
      final hintAt = maxAttempts - 2;
      if (!_hintShown && attempts.length >= hintAt && !gameOver) {
        _hintShown = true;
        _showHintSnack();
      }
    });
  }

  void _showHintSnack() {
    if (!mounted) return;
    final text = (_hint != null && _hint!.isNotEmpty)
        ? '💡 İpucu: "$_hint"'
        : '💡 Türkçesi: "$targetMeaning"';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text,
          style: const TextStyle(
              color: Colors.black87, fontWeight: FontWeight.w500)),
      backgroundColor: _yellow,
      duration: const Duration(seconds: 4),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  void _showSnack(String msg, {int duration = 1200}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      duration: Duration(milliseconds: duration),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _updateKeys(String guess) {
    final tc = targetWord.split('');
    // Önce yeşilleri
    for (int i = 0; i < guess.length && i < tc.length; i++) {
      if (guess[i] == tc[i]) {
        keyColors[guess[i]] = _green;
        tc[i] = '';
      }
    }
    // Sonra sarılar ve griler
    for (int i = 0; i < guess.length; i++) {
      if (keyColors[guess[i]] == _green) continue;
      final idx = tc.indexOf(guess[i]);
      if (idx != -1) {
        keyColors[guess[i]] = _yellow;
        tc[idx] = '';
      } else {
        keyColors[guess[i]] ??= _grey;
      }
    }
    setState(() {});
  }

  List<Color> _getColors(String guess) {
    final colors = List<Color>.filled(wordLength, _grey);
    final tc = targetWord.split('');
    for (int i = 0; i < guess.length && i < wordLength; i++) {
      if (guess[i] == tc[i]) {
        colors[i] = _green;
        tc[i] = '';
      }
    }
    for (int i = 0; i < guess.length && i < wordLength; i++) {
      if (colors[i] == _green) continue;
      final idx = tc.indexOf(guess[i]);
      if (idx != -1) {
        colors[i] = _yellow;
        tc[idx] = '';
      }
    }
    return colors;
  }

  void _showResult() {
    if (!mounted) return;
    final ts = ThemeService();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: ts.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(won ? '🎉' : '😞', style: const TextStyle(fontSize: 64)),
          const SizedBox(height: 10),
          Text(won ? 'Harika!' : 'Üzgünüm!',
              style: TextStyle(
                  color: ts.textColor,
                  fontSize: 24,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(
            won
                ? '${attempts.length}/$maxAttempts denemede buldun!'
                : 'Doğru: ${targetWord.toUpperCase()}',
            style: TextStyle(color: ts.subTextColor, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          Text('($targetMeaning)',
              style: const TextStyle(color: ThemeService.accent, fontSize: 14)),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
                child: OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: ts.borderColor),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Çık', style: TextStyle(color: ts.textColor)),
            )),
            const SizedBox(width: 10),
            Expanded(
                child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _loadWord();
              },
              child: const Text('Sonraki'),
            )),
          ]),
        ]),
      ),
    );
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();
    final bg = ts.scaffoldBg;

    if (isLoading) {
      return Scaffold(
        backgroundColor: bg,
        body: const Center(
            child: CircularProgressIndicator(color: ThemeService.accent)),
      );
    }

    if (noWordMsg != null) {
      return Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          title: Text('Wordle', style: TextStyle(color: ts.textColor)),
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: ts.textColor),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
            child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.grid_on_rounded, size: 64, color: ts.subTextColor),
            const SizedBox(height: 16),
            Text(noWordMsg!,
                style:
                    TextStyle(color: ts.textColor, fontSize: 16, height: 1.7),
                textAlign: TextAlign.center),
          ]),
        )),
      );
    }

    // Tile boyutu ekrana göre hesapla
    final screenW = MediaQuery.of(context).size.width;
    final tileSize =
        ((screenW - 44 - (wordLength - 1) * 6) / wordLength).clamp(38.0, 62.0);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: Column(children: [
          Text('Wordle',
              style: TextStyle(
                  color: ts.textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          Text('$wordLength harf · $maxAttempts hak',
              style: TextStyle(color: ts.subTextColor, fontSize: 11)),
        ]),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: ts.textColor),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.lightbulb_outline_rounded,
                color: _hintShown ? _yellow : ts.subTextColor),
            onPressed: _showHintSnack,
            tooltip: 'İpucu',
          ),
          IconButton(
            icon: Icon(Icons.help_outline_rounded, color: ts.textColor),
            onPressed: _showHelp,
          ),
        ],
      ),
      body: ClipRect(
        child: Column(
          children: [
            // Türkçe anlam ipucu
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 4),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: ThemeService.accent.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: ThemeService.accent.withOpacity(0.25)),
                ),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Text('💡 Türkçesi: ',
                      style: TextStyle(color: Color(0xFF9090A0), fontSize: 13)),
                  Flexible(
                      child: Text('"$targetMeaning"',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: ThemeService.accent,
                              fontSize: 14,
                              fontWeight: FontWeight.bold))),
                  Text('  ($wordLength harf)',
                      style: TextStyle(color: ts.subTextColor, fontSize: 12)),
                ]),
              ),
            ),

            // Izgara
            Expanded(
                child: Center(
                    child: AnimatedBuilder(
              animation: _shakeAnim,
              builder: (ctx, child) => Transform.translate(
                offset: Offset(_shakeAnim.value, 0),
                child: child,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                      maxAttempts, (row) => _buildRow(row, tileSize, ts)),
                ),
              ),
            ))),

            // Klavye
            _buildKeyboard(ts),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(int row, double tileSize, ThemeService ts) {
    String guess = '';
    if (row < attempts.length) {
      guess = attempts[row];
    } else if (row == attempts.length && !gameOver) {
      guess = currentGuess;
    }
    final submitted = row < attempts.length;
    final colors = submitted ? _getColors(guess) : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(wordLength, (col) {
          final letter = col < guess.length ? guess[col].toUpperCase() : '';
          final isRevealed = submitted &&
              (_revealed.isNotEmpty &&
                  row < _revealed.length &&
                  col < _revealed[row].length &&
                  _revealed[row][col]);
          final tileColor = isRevealed
              ? colors![col]
              : (letter.isNotEmpty ? const Color(0xFF2A2A4E) : ts.cardBg);

          return AnimatedContainer(
            duration: Duration(milliseconds: isRevealed ? 200 : 80),
            width: tileSize,
            height: tileSize,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: tileColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isRevealed
                    ? tileColor
                    : (letter.isNotEmpty
                        ? ThemeService.accent
                        : ts.borderColor),
                width: 2,
              ),
            ),
            child: Center(
              child: Text(
                letter,
                style: TextStyle(
                  color: submitted ? Colors.white : ts.textColor,
                  fontSize: tileSize * 0.38,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildKeyboard(ThemeService ts) {
    const rows = [
      ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'],
      ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'],
      ['ENTER', 'Z', 'X', 'C', 'V', 'B', 'N', 'M', 'DEL'],
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Column(
        children: rows.map((row) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: row.map((key) {
                final isSpecial = key == 'ENTER' || key == 'DEL';
                final kc = keyColors[key.toLowerCase()];
                final bg = kc ?? ts.borderColor;
                final textCol = kc != null ? Colors.white : ts.textColor;
                return GestureDetector(
                  onTap: () => _onKey(key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: isSpecial ? 52 : 32,
                    height: 46,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        key == 'DEL' ? '⌫' : key,
                        style: TextStyle(
                          color: textCol,
                          fontSize: isSpecial ? 10 : 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showHelp() {
    final ts = ThemeService();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: ts.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Nasıl Oynanır?', style: TextStyle(color: ts.textColor)),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Türkçe anlamı verilen kelimeyi bul!',
                  style: TextStyle(color: ts.subTextColor)),
              const SizedBox(height: 8),
              Text('• Kelimeler 3-8 harf arasında olabilir',
                  style: TextStyle(color: ts.subTextColor, fontSize: 13)),
              Text('• Hak sayısı = harf sayısı + 1',
                  style: TextStyle(color: ts.subTextColor, fontSize: 13)),
              Text('• Son 2 hakta otomatik ipucu gelir',
                  style: TextStyle(color: ts.subTextColor, fontSize: 13)),
              Text('• Her seferinde farklı kelime gelir',
                  style: TextStyle(color: ts.subTextColor, fontSize: 13)),
              const SizedBox(height: 14),
              _helpRow(_green, 'Doğru harf, doğru konum'),
              const SizedBox(height: 6),
              _helpRow(_yellow, 'Doğru harf, yanlış konum'),
              const SizedBox(height: 6),
              _helpRow(_grey, 'Kelimede bu harf yok'),
            ]),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  Widget _helpRow(Color color, String text) {
    return Row(children: [
      Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(5)),
          child: const Center(
              child: Text('A',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13)))),
      const SizedBox(width: 10),
      Expanded(
          child: Text(text,
              style: TextStyle(color: ThemeService().textColor, fontSize: 12))),
    ]);
  }
}
