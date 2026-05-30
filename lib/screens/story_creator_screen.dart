import 'dart:io';
import 'package:flutter/material.dart';
import '../services/theme_service.dart';
import '../services/llm_service.dart';
import 'story_result_screen.dart';

class StoryCreatorScreen extends StatefulWidget {
  const StoryCreatorScreen({super.key});
  @override
  State<StoryCreatorScreen> createState() => _StoryCreatorScreenState();
}

class _StoryCreatorScreenState extends State<StoryCreatorScreen> {
  final List<TextEditingController> _ctrls =
      List.generate(5, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(5, (_) => FocusNode());
  bool isGenerating = false;
  String _genStep = '';

  @override
  void dispose() {
    for (final c in _ctrls) c.dispose();
    for (final f in _focusNodes) f.dispose();
    super.dispose();
  }

  List<String> get _words =>
      _ctrls.map((c) => c.text.trim()).where((w) => w.isNotEmpty).toList();

  Future<void> _generate() async {
    final words = _words;
    if (words.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('En az 2 kelime gir!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      isGenerating = true;
      _genStep = 'İngilizce hikaye yazılıyor...';
    });

    try {
      // İngilizce hikaye + Türkçe çeviri birlikte üret
      setState(() => _genStep = 'Hikaye oluşturuluyor...');
      final result = await LLMService().generateStoryWithTranslation(words);

      setState(() => _genStep = 'Görsel oluşturuluyor...');
      final imagePath =
          await LLMService().generateImage(words, result['english']!);

      setState(() => _genStep = 'Kaydediliyor...');
      final record = StoryRecord(
        words: words.join(', '),
        story: result['english']!,
        turkishStory: result['turkish'],
        imagePath: imagePath,
        date: DateTime.now(),
      );
      await LLMService().saveStoryRecord(record);

      if (!mounted) return;
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => StoryResultScreen(record: record, chain: words),
          ));
    } catch (_) {
      if (mounted) {
        setState(() => isGenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Hata oluştu. API token\'ını llm_service.dart\'a ekle.'),
            backgroundColor: ThemeService.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();

    // Üretim ekranı
    if (isGenerating) {
      return Scaffold(
        backgroundColor: ts.scaffoldBg,
        body: Center(
            child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            // Dönen yıldız
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 6.28),
              duration: const Duration(seconds: 3),
              onEnd: () => setState(() {}),
              builder: (_, v, child) =>
                  Transform.rotate(angle: v, child: child),
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      ThemeService.accent,
                      ThemeService.accent.withOpacity(0.3)
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: ThemeService.accent.withOpacity(0.4),
                        blurRadius: 24)
                  ],
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: Colors.white, size: 40),
              ),
            ),
            const SizedBox(height: 32),
            Text('Hikaye Oluşturuluyor',
                style: TextStyle(
                    color: ts.textColor,
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(_genStep,
                style:
                    const TextStyle(color: ThemeService.accent, fontSize: 14)),
            const SizedBox(height: 28),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _words
                  .map((w) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: ThemeService.accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: ThemeService.accent.withOpacity(0.4)),
                        ),
                        child: Text(w.toUpperCase(),
                            style: const TextStyle(
                                color: ThemeService.accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12)),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                color: ThemeService.accent,
                backgroundColor: ts.borderColor,
                minHeight: 6,
              ),
            ),
          ]),
        )),
      );
    }

    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      appBar: AppBar(
        title: const Text('Hikaye Oluşturucu',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: ThemeService().textColor),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon:
                Icon(Icons.history_rounded, color: ThemeService().subTextColor),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const StoryHistoryScreen())),
            tooltip: 'Geçmiş',
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Bilgi kutusu
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ThemeService.accent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ThemeService.accent.withOpacity(0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.lightbulb_outline_rounded,
                    color: ThemeService.accent, size: 18),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(
                  '5 İngilizce kelime gir. AI bu kelimelerle bir paragraf hikaye yazacak, Türkçeye çevirecek ve görsel oluşturacak.',
                  style: TextStyle(
                      color: ts.subTextColor, fontSize: 12, height: 1.5),
                )),
              ]),
            ),
            const SizedBox(height: 24),

            // 5 kelime input
            ...List.generate(
                5,
                (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: TextFormField(
                        controller: _ctrls[i],
                        focusNode: _focusNodes[i],
                        style: TextStyle(color: ts.textColor, fontSize: 16),
                        textInputAction:
                            i < 4 ? TextInputAction.next : TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (i < 4)
                            _focusNodes[i + 1].requestFocus();
                          else
                            FocusScope.of(context).unfocus();
                        },
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Kelime ${i + 1}',
                          hintStyle: TextStyle(color: ts.subTextColor),
                          filled: true,
                          fillColor: ts.cardBg,
                          prefixIcon: Container(
                            margin: const EdgeInsets.all(10),
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: _ctrls[i].text.isNotEmpty
                                  ? ThemeService.accent.withOpacity(0.2)
                                  : ts.borderColor.withOpacity(0.5),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text('${i + 1}',
                                  style: TextStyle(
                                    color: _ctrls[i].text.isNotEmpty
                                        ? ThemeService.accent
                                        : ts.subTextColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  )),
                            ),
                          ),
                          suffixIcon: _ctrls[i].text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(Icons.close_rounded,
                                      color: ts.subTextColor, size: 18),
                                  onPressed: () {
                                    _ctrls[i].clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide:
                                BorderSide(color: ts.borderColor, width: 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                                color: ThemeService.accent, width: 2),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 18),
                        ),
                      ),
                    )),

            // Dolu kelime sayısı
            if (_words.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  children: _words
                      .map((w) => Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: ThemeService.accent.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: ThemeService.accent.withOpacity(0.3)),
                            ),
                            child: Text(w.toUpperCase(),
                                style: const TextStyle(
                                    color: ThemeService.accent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold)),
                          ))
                      .toList(),
                ),
              ),
            ],

            const SizedBox(height: 8),

            // Ana buton
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: _words.length >= 2 ? _generate : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeService.accent,
                  disabledBackgroundColor: ts.borderColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  elevation: 0,
                ),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.auto_awesome_rounded,
                      color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    _words.length < 2
                        ? 'En az 2 kelime gir (${_words.length}/5)'
                        : 'HİKAYEYİ VE GÖRSELİ OLUŞTUR',
                    style: TextStyle(
                      color:
                          _words.length >= 2 ? Colors.white : ts.subTextColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── Geçmiş Hikayeler ─────────────────────────────────────────────────────
class StoryHistoryScreen extends StatefulWidget {
  const StoryHistoryScreen({super.key});
  @override
  State<StoryHistoryScreen> createState() => _StoryHistoryScreenState();
}

class _StoryHistoryScreenState extends State<StoryHistoryScreen> {
  List<StoryRecord> stories = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await LLMService().getSavedStories();
    if (mounted)
      setState(() {
        stories = s;
        isLoading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();
    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      appBar: AppBar(
        title: Text('Hikaye Arşivi', style: TextStyle(color: ts.textColor)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: ts.textColor),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: ThemeService.accent))
          : stories.isEmpty
              ? Center(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                      Icon(Icons.auto_stories_outlined,
                          size: 60, color: ts.subTextColor),
                      const SizedBox(height: 16),
                      Text('Henüz hikaye yok',
                          style:
                              TextStyle(color: ts.subTextColor, fontSize: 16)),
                    ]))
              : ListView.builder(
                  padding: const EdgeInsets.all(22),
                  itemCount: stories.length,
                  itemBuilder: (ctx, i) {
                    final s = stories[i];
                    final hasImg =
                        s.imagePath != null && File(s.imagePath!).existsSync();
                    return GestureDetector(
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => StoryResultScreen(
                                  record: s, chain: s.words.split(', ')))),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: ts.cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: ts.borderColor),
                        ),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (hasImg)
                                ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(18)),
                                  child: Image.file(File(s.imagePath!),
                                      height: 130,
                                      width: double.infinity,
                                      fit: BoxFit.cover),
                                ),
                              Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(s.words.toUpperCase(),
                                            style: const TextStyle(
                                                color: ThemeService.accent,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5)),
                                        const SizedBox(height: 6),
                                        Text(s.story,
                                            style: TextStyle(
                                                color: ts.textColor,
                                                fontSize: 13),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 8),
                                        Row(children: [
                                          Icon(Icons.calendar_today_outlined,
                                              size: 12, color: ts.subTextColor),
                                          const SizedBox(width: 4),
                                          Text(
                                              '${s.date.day}.${s.date.month}.${s.date.year}',
                                              style: TextStyle(
                                                  color: ts.subTextColor,
                                                  fontSize: 11)),
                                          const Spacer(),
                                          Icon(Icons.image_outlined,
                                              size: 12,
                                              color: hasImg
                                                  ? ThemeService.green
                                                  : ts.subTextColor),
                                          const SizedBox(width: 4),
                                          Text(
                                              hasImg
                                                  ? 'Görsel var'
                                                  : 'Görsel yok',
                                              style: TextStyle(
                                                  color: hasImg
                                                      ? ThemeService.green
                                                      : ts.subTextColor,
                                                  fontSize: 11)),
                                        ]),
                                      ])),
                            ]),
                      ),
                    );
                  },
                ),
    );
  }
}
