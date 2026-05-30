import 'dart:io';
import 'package:flutter/material.dart';
import '../services/theme_service.dart';
import 'package:image_picker/image_picker.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';

class AddWordScreen extends StatefulWidget {
  const AddWordScreen({super.key});
  @override
  State<AddWordScreen> createState() => _AddWordScreenState();
}

class _AddWordScreenState extends State<AddWordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _engCtrl = TextEditingController();
  final _trCtrl = TextEditingController();
  final _sampleCtrl = TextEditingController();
  File? _image;
  bool _isSaving = false;

  @override
  void dispose() {
    _engCtrl.dispose();
    _trCtrl.dispose();
    _sampleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null && mounted) setState(() => _image = File(picked.path));
  }

  Future<void> _saveWord() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final userId = UserSession().userId ?? 1;
      final wordId = await DatabaseHelper().insertWord(
        userId: userId,
        engWord: _engCtrl.text.trim(),
        turWord: _trCtrl.text.trim(),
        picture: _image?.path ?? '',
      );

      if (wordId == -1) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Bu kelime zaten eklenmiş!'),
              backgroundColor: Color(0xFFCF6679),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      if (_sampleCtrl.text.trim().isNotEmpty) {
        await DatabaseHelper()
            .insertWordSample(wordId, _sampleCtrl.text.trim());
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kelime başarıyla kaydedildi!'),
            backgroundColor: Color(0xFF4CAF50),
            behavior: SnackBarBehavior.floating,
          ),
        );
        _engCtrl.clear();
        _trCtrl.clear();
        _sampleCtrl.clear();
        setState(() => _image = null);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        title: const Text('Yeni Kelime Ekle'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Resim alanı
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 180,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A2E),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _image != null
                          ? const Color(0xFF7C6FFF)
                          : const Color(0xFF2A2A3E),
                      width: 1.5,
                    ),
                    image: _image != null
                        ? DecorationImage(
                            image: FileImage(_image!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _image == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined,
                                size: 48, color: Colors.grey[600]),
                            const SizedBox(height: 8),
                            Text(
                              'Resim ekle (isteğe bağlı)',
                              style: TextStyle(
                                  color: Colors.grey[600], fontSize: 14),
                            ),
                          ],
                        )
                      : Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: GestureDetector(
                              onTap: () => setState(() => _image = null),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFCF6679),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // İngilizce Kelime
              const _FieldLabel(text: 'İngilizce Kelime *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _engCtrl,
                style: const TextStyle(color: Colors.white),
                textCapitalization: TextCapitalization.none,
                decoration: const InputDecoration(
                  hintText: 'Örn: apple',
                  prefixIcon: Icon(Icons.abc_rounded),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty)
                    return 'İngilizce kelime boş olamaz';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Türkçe Karşılık
              const _FieldLabel(text: 'Türkçe Karşılığı *'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _trCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Örn: elma',
                  prefixIcon: Icon(Icons.translate_rounded),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty)
                    return 'Türkçe karşılık boş olamaz';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Örnek Cümle
              const _FieldLabel(text: 'Örnek Cümle (isteğe bağlı)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _sampleCtrl,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Örn: I ate an apple this morning.',
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 44),
                    child: Icon(Icons.format_quote_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveWord,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: const Text('Kelimeyi Kaydet'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel({required this.text});
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF9090A0),
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
