import 'dart:io';
import 'package:flutter/material.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';
import '../services/theme_service.dart';
import '../services/llm_service.dart';
import 'story_result_screen.dart';
import 'story_creator_screen.dart';

class WordChainScreen extends StatefulWidget {
  const WordChainScreen({super.key});
  @override
  State<WordChainScreen> createState() => _WordChainScreenState();
}

class _WordChainScreenState extends State<WordChainScreen> {
  List<Map<String, dynamic>> userWords = [];
  List<String> chain = [];
  List<String> usedWords = [];
  String? errorMessage;
  bool isLoading = true;
  bool gameOver = false;
  bool isGenerating = false;
  int score = 0;
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadWords() async {
    final userId = UserSession().userId ?? 1;
    final words = await DatabaseHelper().getAllWords(userId);
    if (mounted) {
      setState(() {
        userWords = words;
        isLoading = false;
      });
      if (words.isNotEmpty) {
        final shuffled = List.from(words)..shuffle();
        final start = (shuffled.first['EngWordName'] as String).toLowerCase();
        setState(() {
          chain = [start];
          usedWords = [start];
        });
      }
    }
  }

  String get lastWord => chain.isNotEmpty ? chain.last : '';
  String get nextLetter =>
      lastWord.isNotEmpty ? lastWord[lastWord.length - 1].toUpperCase() : '';

  void _submitWord() {
    final word = _ctrl.text.trim().toLowerCase();
    setState(() => errorMessage = null);
    if (word.isEmpty) return;
    if (usedWords.contains(word)) {
      setState(() => errorMessage = '❌ Bu kelime zaten kullanıldı!');
      return;
    }
    if (lastWord.isNotEmpty && word[0] != lastWord[lastWord.length - 1]) {
      setState(
          () => errorMessage = '❌ Kelime "$nextLetter" harfiyle başlamalı!');
      return;
    }
    final found = userWords.firstWhere(
        (w) => (w['EngWordName'] as String).toLowerCase() == word,
        orElse: () => {});
    if (found.isEmpty) {
      setState(() => errorMessage = '❌ Bu kelime listenizde yok!');
      return;
    }
    setState(() {
      chain.add(word);
      usedWords.add(word);
      score += word.length;
      _ctrl.clear();
    });
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  String _getMeaning(String word) {
    final found = userWords.firstWhere(
        (w) => (w['EngWordName'] as String).toLowerCase() == word.toLowerCase(),
        orElse: () => {'TurWordName': ''});
    return found['TurWordName'] as String? ?? '';
  }

  /// Oyunu bitir → LLM hikaye + görsel üret → sonuç sayfasına git
  Future<void> _finishGame() async {
    if (chain.length < 2) {
      setState(() => errorMessage = '❗ En az 2 kelime olmalı!');
      return;
    }
    setState(() {
      gameOver = true;
      isGenerating = true;
    });

    try {
      // Hikaye üret (İngilizce + Türkçe)
      final result = await LLMService().generateStoryWithTranslation(chain);
      // Görsel üret
      final imagePath =
          await LLMService().generateImage(chain, result['english']!);
      // Kaydet
      final record = StoryRecord(
        words: chain.join(', '),
        story: result['english']!,
        turkishStory: result['turkish'],
        imagePath: imagePath,
        date: DateTime.now(),
      );
      await LLMService().saveStoryRecord(record);

      if (!mounted) return;
      // Sonuç sayfasına git
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => StoryResultScreen(record: record, chain: chain),
          ));
    } catch (e) {
      if (mounted) {
        setState(() {
          gameOver = false;
          isGenerating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Hikaye oluşturulurken hata oluştu. API token\'ını kontrol et.'),
              backgroundColor: ThemeService.red,
              behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();

    if (isLoading)
      return Scaffold(
          backgroundColor: ts.scaffoldBg,
          body: Center(
              child: CircularProgressIndicator(color: ThemeService.accent)));

    // Üretim ekranı
    if (isGenerating) {
      return Scaffold(
        backgroundColor: ts.scaffoldBg,
        body: Center(
            child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: ThemeService.accent.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(
                    color: ThemeService.accent, strokeWidth: 3),
              ),
            ),
            const SizedBox(height: 28),
            Text('Hikaye Oluşturuluyor...',
                style: TextStyle(
                    color: ts.textColor,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(
                'AI ${chain.length} kelimenden bir hikaye yazıyor\nve görsel oluşturuyor...',
                textAlign: TextAlign.center,
                style: TextStyle(color: ts.subTextColor, fontSize: 14)),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: chain
                  .map((w) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: ThemeService.accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: ThemeService.accent.withOpacity(0.3)),
                        ),
                        child: Text(w.toUpperCase(),
                            style: const TextStyle(
                                color: ThemeService.accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12)),
                      ))
                  .toList(),
            ),
          ]),
        )),
      );
    }

    if (userWords.isEmpty) {
      return Scaffold(
        backgroundColor: ts.scaffoldBg,
        appBar: AppBar(
            title:
                Text('Kelime Zinciri', style: TextStyle(color: ts.textColor)),
            leading: IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: ts.textColor),
                onPressed: () => Navigator.pop(context))),
        body: Center(
            child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.link_rounded, size: 60, color: ts.subTextColor),
                    const SizedBox(height: 16),
                    Text('Kelime listesi boş!',
                        style: TextStyle(
                            color: ts.textColor,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Önce kelime ekle veya Oxford kelimelerini yükle.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: ts.subTextColor)),
                  ],
                ))),
      );
    }

    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      appBar: AppBar(
        title: Text('Kelime Zinciri', style: TextStyle(color: ts.textColor)),
        centerTitle: true,
        leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: ts.textColor),
            onPressed: () => Navigator.pop(context)),
        actions: [
          // Geçmiş hikayeler
          IconButton(
            icon: Icon(Icons.history_rounded, color: ts.subTextColor),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const StoryHistoryScreen())),
            tooltip: 'Geçmiş Hikayeler',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
                child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: ThemeService.yellow.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12)),
              child: Text('⭐ $score',
                  style: const TextStyle(
                      color: ThemeService.yellow, fontWeight: FontWeight.bold)),
            )),
          ),
        ],
      ),
      body: Column(children: [
        // Stat kartı
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: ts.cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ts.borderColor)),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statItem(
                      '${chain.length}', 'Kelime', ThemeService.accent, ts),
                  _statItem(lastWord.isNotEmpty ? nextLetter : '-', 'Sonraki',
                      ThemeService.yellow, ts),
                  _statItem('$score', 'Puan', ThemeService.green, ts),
                ]),
          ),
        ),

        // Sıradaki harf
        if (lastWord.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: ThemeService.accent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ThemeService.accent.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.arrow_forward_rounded,
                    color: ThemeService.accent, size: 18),
                const SizedBox(width: 8),
                Text('Sıradaki harf: "$nextLetter"',
                    style: const TextStyle(
                        color: ThemeService.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        const SizedBox(height: 10),

        // Zincir listesi
        Expanded(
            child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: chain.isEmpty
              ? Center(
                  child: Text('Başlamak için kelime gir!',
                      style: TextStyle(color: ts.subTextColor)))
              : ListView.builder(
                  controller: _scrollCtrl,
                  itemCount: chain.length,
                  itemBuilder: (ctx, i) {
                    final word = chain[i];
                    final meaning = _getMeaning(word);
                    final isLast = i == chain.length - 1;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isLast
                            ? ThemeService.accent.withOpacity(0.12)
                            : ts.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color:
                                isLast ? ThemeService.accent : ts.borderColor,
                            width: isLast ? 1.5 : 1),
                      ),
                      child: Row(children: [
                        Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                                color: ThemeService.accent.withOpacity(0.2),
                                shape: BoxShape.circle),
                            child: Center(
                                child: Text('${i + 1}',
                                    style: const TextStyle(
                                        color: ThemeService.accent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold)))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(word.toUpperCase(),
                                  style: TextStyle(
                                      color: ts.textColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15)),
                              if (meaning.isNotEmpty)
                                Text(meaning,
                                    style: TextStyle(
                                        color: ts.subTextColor, fontSize: 12)),
                            ])),
                        if (i > 0)
                          Text('+${word.length}',
                              style: const TextStyle(
                                  color: ThemeService.green,
                                  fontWeight: FontWeight.bold)),
                      ]),
                    );
                  },
                ),
        )),

        if (errorMessage != null)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
              child: Text(errorMessage!,
                  style: const TextStyle(color: ThemeService.red, fontSize: 13),
                  textAlign: TextAlign.center)),

        // Giriş
        Padding(
          padding: EdgeInsets.fromLTRB(
              22, 8, 22, MediaQuery.of(context).viewInsets.bottom + 10),
          child: Row(children: [
            if (lastWord.isNotEmpty)
              Container(
                width: 42,
                height: 52,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: ThemeService.yellow.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: ThemeService.yellow.withOpacity(0.5)),
                ),
                child: Center(
                    child: Text(nextLetter,
                        style: const TextStyle(
                            color: ThemeService.yellow,
                            fontWeight: FontWeight.bold,
                            fontSize: 18))),
              ),
            Expanded(
                child: TextField(
              controller: _ctrl,
              onSubmitted: (_) => _submitWord(),
              style: TextStyle(color: ts.textColor),
              decoration: InputDecoration(
                  hintText: lastWord.isEmpty
                      ? 'İlk kelimeyi gir...'
                      : '"$nextLetter" ile başlayan kelime...'),
            )),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _submitWord,
              child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                      color: ThemeService.accent,
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.send_rounded, color: Colors.white)),
            ),
          ]),
        ),

        // Hikaye Oluştur / Pes Et
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
          child: Row(children: [
            Expanded(
                child: OutlinedButton(
              onPressed: () => setState(() {
                chain = [];
                usedWords = [];
                score = 0;
                gameOver = false;
                _loadWords();
              }),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: ts.borderColor),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Sıfırla', style: TextStyle(color: ts.subTextColor)),
            )),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: chain.length >= 2 ? _finishGame : null,
                icon: const Icon(Icons.auto_stories_rounded, size: 18),
                label: const Text('Hikaye Oluştur'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeService.accent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _statItem(String value, String label, Color color, ThemeService ts) {
    return Column(children: [
      Text(value,
          style: TextStyle(
              color: color, fontSize: 22, fontWeight: FontWeight.bold)),
      Text(label, style: TextStyle(color: ts.subTextColor, fontSize: 12)),
    ]);
  }
}
