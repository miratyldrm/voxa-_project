import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'secrets.dart';

class LLMService {
  static final LLMService _instance = LLMService._internal();
  factory LLMService() => _instance;
  LLMService._internal();

  // Groq API Anahtarı
// Groq API Anahtarı
  static const String _groqApiKey = groqApiKey;

  // 🔥 DÜZELTME 1: URL birleşiminde çift slash (//) hatası olmaması için temizlendi
  static const String _pollinationsBase =
      'https://image.pollinations.ai/prompt';

  /// İngilizce hikaye + Türkçe çeviri (Groq - Güncel LLaMA 3.3 Versatile)
  Future<Map<String, String>> generateStoryWithTranslation(
      List<String> words) async {
    final wordList = words.join(', ');

    try {
      final response = await http
          .post(
            Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
            headers: {
              'Authorization': 'Bearer $_groqApiKey',
              'Content-Type': 'application/json',
            },
            body: json.encode({
              'model': 'llama-3.3-70b-versatile',
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You are a professional language teacher. You create natural, engaging stories for students. You NEVER leave English words inside Turkish translations.',
                },
                {
                  'role': 'user',
                  'content': 'Write a short story (4-5 sentences) in English using these exact words naturally: $wordList.\n'
                      'Then, provide a natural and complete Turkish translation of the story.\n\n'
                      'CRITICAL RULE: In the Turkish translation, you MUST translate the words ($wordList) into their real Turkish meanings (e.g. SKY to gökyüzü, STAR to yıldız, NIGHT to gece). Do NOT keep them as English words in the Turkish text.\n\n'
                      'Provide your response exactly in this format without any extra notes:\n'
                      'ENGLISH: [story here]\n'
                      'TURKISH: [translation here]',
                }
              ],
              'temperature': 0.85,
              'max_tokens': 500,
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final text =
            (data['choices'][0]['message']['content'] as String).trim();
        debugPrint('Groq Success Response: $text');

        final engMatch = RegExp(r'ENGLISH:\s*(.+?)(?=TURKISH:|$)', dotAll: true)
            .firstMatch(text);
        final turMatch =
            RegExp(r'TURKISH:\s*(.+?)$', dotAll: true).firstMatch(text);

        if (engMatch != null && turMatch != null) {
          return {
            'english': engMatch.group(1)!.trim(),
            'turkish': turMatch.group(1)!.trim(),
          };
        }
      }
    } catch (e) {
      debugPrint('Groq API Hatası: $e');
    }

    return {
      'english': _fallbackStory(words),
      'turkish': _fallbackStoryTR(words),
    };
  }

  /// Quiz ekranında çalışan eksik örnek cümle oluşturma metodu
  Future<String> generateExampleSentence(String word, String meaning) async {
    try {
      final response = await http
          .post(
            Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
            headers: {
              'Authorization': 'Bearer $_groqApiKey',
              'Content-Type': 'application/json',
            },
            body: json.encode({
              'model': 'llama-3.3-70b-versatile',
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You are a helpful English teacher. Provide short, clear example sentences.',
                },
                {
                  'role': 'user',
                  'content':
                      'Write a simple one-sentence example in English using the word "$word" (meaning "$meaning"). Do not add any extra labels, just give the sentence.',
                }
              ],
              'temperature': 0.7,
              'max_tokens': 100,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return (data['choices'][0]['message']['content'] as String).trim();
      }
    } catch (e) {
      debugPrint('Error generating example sentence: $e');
    }
    return "Can you see the $word over there?";
  }

  /// 📌 GÖRSEL ÜRETME FONKSİYONO (YÖNLENDİRME DESTEKLİ VE GARANTİLİ)
  Future<String?> generateImage(List<String> words, String story) async {
    // Çocuk kitabı tarzında harika bir prompt hazırlıyoruz
    final cleanPrompt =
        '${words.take(3).join(" and ")}, storybook illustration, digital art, vivid colors, highly detailed';
    final encodedPrompt = Uri.encodeComponent(cleanPrompt);

    // 🔥 DÜZELTME 2: URL birleşimi temizlendi (Fazla slash kaldırıldı)
    final url =
        '$_pollinationsBase/$encodedPrompt?width=512&height=512&nologo=true&enhance=true';
    debugPrint('Görsel İsteği Atılıyor: $url');

    // 🔥 DÜZELTME 3: Yönlendirmeleri (302) kayıpsız izlemek için Özel HTTP Client kuruldu
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url))
        ..headers.addAll({
          'Accept': 'image/jpeg, image/png, image/*',
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
        });

      // İsteği gönder ve yönlendirmeleri otomatik takip et
      final streamedResponse =
          await client.send(request).timeout(const Duration(seconds: 40));
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('Görsel Yanıt Kodu: ${response.statusCode}');

      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;

        // Gelen verinin gerçekten bir resim olduğunu doğrula (Metin dosyası olmasın)
        if (bytes.length > 2000) {
          final savedPath = await _saveImage(bytes, 'jpg');
          debugPrint('Görsel başarıyla kaydedildi: $savedPath');
          return savedPath;
        } else {
          debugPrint(
              'Gelen imaj verisi çok küçük veya bozuk: ${bytes.length} bytes');
        }
      }
    } catch (e) {
      debugPrint('Pollinations Image Error: $e');
    } finally {
      client.close(); // Hafıza sızıntısını önlemek için client kapatılıyor
    }
    return null;
  }

  Future<String> _saveImage(List<int> bytes, String ext) async {
    final dir = await getApplicationDocumentsDirectory();
    final d = Directory('${dir.path}/stories');
    if (!await d.exists()) await d.create(recursive: true);
    final f =
        File('${d.path}/story_${DateTime.now().millisecondsSinceEpoch}.$ext');
    await f.writeAsBytes(bytes);
    return f.path;
  }

  String _fallbackStory(List<String> words) {
    final w = words.map((e) => e.toUpperCase()).toList();
    return "Look at the ${w.isNotEmpty ? w[0] : 'sky'}. It reminds us of a great power in the universe.";
  }

  String _fallbackStoryTR(List<String> words) {
    final Map<String, String> dict = {
      'sky': 'gökyüzü',
      'star': 'yıldız',
      'night': 'gece',
      'man': 'adam',
      'woman': 'kadın',
      'forest': 'orman',
      'computer': 'bilgisayar',
      'teacher': 'öğretmen'
    };

    final translated = words.map((e) {
      final k = e.trim().toLowerCase();
      return dict[k] ?? k;
    }).join(' ve ');

    return "$translated ile ilgili harika bir gün başladı. Her şey olması gerektiği gibi ilerliyordu.";
  }

  Future<List<StoryRecord>> getSavedStories() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/stories/stories.json');
      if (!await f.exists()) return [];
      return (json.decode(await f.readAsString()) as List)
          .map((e) => StoryRecord.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {
      return [];
    }
  }

  Future<void> saveStoryRecord(StoryRecord record) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final d = Directory('${dir.path}/stories');
      if (!await d.exists()) await d.create(recursive: true);
      final f = File('${d.path}/stories.json');
      List existing = [];
      if (await f.exists())
        existing = json.decode(await f.readAsString()) as List;
      existing.insert(0, record.toJson());
      if (existing.length > 30) existing = existing.sublist(0, 30);
      await f.writeAsString(json.encode(existing));
    } catch (_) {}
  }
}

class StoryRecord {
  final String words;
  final String story;
  final String? turkishStory;
  final String? imagePath;
  final DateTime date;

  StoryRecord(
      {required this.words,
      required this.story,
      this.turkishStory,
      this.imagePath,
      required this.date});

  factory StoryRecord.fromJson(Map<String, dynamic> j) => StoryRecord(
        words: j['words'] as String? ?? '',
        story: j['story'] as String? ?? '',
        turkishStory: j['turkishStory'] as String?,
        imagePath: j['imagePath'] as String?,
        date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'words': words,
        'story': story,
        'turkishStory': turkishStory,
        'imagePath': imagePath,
        'date': date.toIso8601String(),
      };
}
