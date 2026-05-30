import 'dart:io';
import 'package:flutter/material.dart';
import '../services/theme_service.dart';
import '../services/llm_service.dart';

class StoryResultScreen extends StatelessWidget {
  final StoryRecord record;
  final List<String> chain;

  const StoryResultScreen(
      {super.key, required this.record, required this.chain});

  @override
  Widget build(BuildContext context) {
    final ts = ThemeService();
    final hasImage =
        record.imagePath != null && File(record.imagePath!).existsSync();
    final hasTurkish =
        record.turkishStory != null && record.turkishStory!.isNotEmpty;

    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      body: CustomScrollView(
        slivers: [
          // Header - görsel veya gradient
          SliverAppBar(
            expandedHeight: hasImage ? 260 : 180,
            pinned: true,
            backgroundColor: ts.scaffoldBg,
            leading: IconButton(
              icon: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.35),
                    shape: BoxShape.circle),
                child: const Icon(Icons.arrow_back_rounded,
                    color: Colors.white, size: 20),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              // Yeni hikaye butonu
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton(
                  icon: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.add_rounded, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text('Yeni',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                    ]),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: hasImage
                  ? Stack(fit: StackFit.expand, children: [
                      Image.file(File(record.imagePath!), fit: BoxFit.cover),
                      // Alt fade
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, ts.scaffoldBg],
                            stops: const [0.5, 1.0],
                          ),
                        ),
                      ),
                      // AI badge
                      Positioned(
                        top: 56,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(children: [
                            Icon(Icons.auto_awesome,
                                color: ThemeService.yellow, size: 13),
                            SizedBox(width: 5),
                            Text('AI Görseli',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 11)),
                          ]),
                        ),
                      ),
                    ])
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF7C6FFF), Color(0xFF4A3FCC)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: const Center(
                        child: Icon(Icons.auto_stories_rounded,
                            color: Colors.white38, size: 80),
                      ),
                    ),
            ),
          ),

          SliverToBoxAdapter(
              child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // AI badge
              Row(children: [
                const Icon(Icons.auto_awesome_rounded,
                    color: ThemeService.yellow, size: 16),
                const SizedBox(width: 6),
                Text('AI Tarafından Oluşturuldu',
                    style: TextStyle(color: ts.subTextColor, fontSize: 12)),
                const Spacer(),
                Text(
                    '${record.date.day}.${record.date.month}.${record.date.year}',
                    style: TextStyle(color: ts.subTextColor, fontSize: 12)),
              ]),
              const SizedBox(height: 18),

              // Kelimeler
              Text('Kullanılan Kelimeler',
                  style: TextStyle(
                      color: ts.subTextColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: chain
                    .map((w) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: ThemeService.accent.withOpacity(0.12),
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
              const SizedBox(height: 22),

              // İngilizce hikaye
              _storyCard(
                icon: Icons.flag_outlined,
                iconColor: const Color(0xFF4285F4),
                label: 'İngilizce',
                text: record.story,
                ts: ts,
              ),
              const SizedBox(height: 14),

              // Türkçe çeviri
              if (hasTurkish)
                _storyCard(
                  icon: Icons.translate_rounded,
                  iconColor: const Color(0xFF34A853),
                  label: 'Türkçe Çeviri',
                  text: record.turkishStory!,
                  ts: ts,
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ts.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: ts.borderColor),
                  ),
                  child: Row(children: [
                    Icon(Icons.info_outline_rounded,
                        color: ts.subTextColor, size: 16),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(
                      'Türkçe çeviri oluşturulamadı. API token\'ını kontrol et.',
                      style: TextStyle(color: ts.subTextColor, fontSize: 12),
                    )),
                  ]),
                ),

              const SizedBox(height: 22),

              // Görsel yoksa uyarı
              if (!hasImage)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ThemeService.yellow.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: ThemeService.yellow.withOpacity(0.25)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.image_not_supported_outlined,
                        color: ThemeService.yellow, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(
                      'Görsel oluşturulamadı. Hugging Face API token\'ını llm_service.dart\'a ekle.',
                      style: TextStyle(color: ts.subTextColor, fontSize: 12),
                    )),
                  ]),
                ),

              const SizedBox(height: 24),

              // Tekrar buton
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Yeni Hikaye Oluştur'),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ]),
          )),
        ],
      ),
    );
  }

  Widget _storyCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String text,
    required ThemeService ts,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ts.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ts.borderColor),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  color: ts.textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 12),
        Text(text,
            style: TextStyle(color: ts.textColor, fontSize: 15, height: 1.7)),
      ]),
    );
  }
}
