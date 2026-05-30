import 'dart:io';
import 'package:flutter/material.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';
import '../services/theme_service.dart';
import 'register_screen.dart';
import 'main_scaffold.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _isLoading = false;

  // Son giriş yapan kullanıcı bilgisi (SharedPreferences olmadan DB'den çek)
  Map<String, dynamic>? _lastUser;
  bool _showingLastUser = false;

  @override
  void initState() {
    super.initState();
    _loadLastUser();
  }

  // En son eklenen / en son giriş yapan kullanıcıyı DB'den bul
  Future<void> _loadLastUser() async {
    try {
      final db = await DatabaseHelper().database;
      final rows = await db.query('Users', orderBy: 'UserID DESC', limit: 1);
      if (rows.isNotEmpty && mounted) {
        setState(() {
          _lastUser = rows.first;
          _showingLastUser = true;
          _userCtrl.text = rows.first['UserName'] as String? ?? '';
        });
      }
    } catch (_) {}
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final user = await DatabaseHelper().loginUser(
        _userCtrl.text.trim(),
        _passCtrl.text,
      );
      if (!mounted) return;
      if (user != null) {
        UserSession().setUser(user);
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, a, __) => const MainScaffold(),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      } else {
        _showError('Kullanıcı adı veya şifre hatalı!');
      }
    } catch (_) {
      _showError('Bir hata oluştu, tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: ThemeService.red,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0D0D0D);
    const card = Color(0xFF1A1A2E);
    const border = Color(0xFF2A2A3E);
    const sub = Color(0xFF9090A0);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 48),

                // ── Önceki kullanıcı kartı VEYA sade başlık ──────────────
                if (_showingLastUser && _lastUser != null)
                  _buildProfileCard(_lastUser!, sub, card, border)
                else
                  _buildSimpleHeader(sub),

                const SizedBox(height: 36),

                // ── Kullanıcı adı alanı ─────────────────────────────────
                // Eğer son kullanıcı gösteriliyorsa farklı kullanıcı için
                if (_showingLastUser) ...[
                  GestureDetector(
                    onTap: () => setState(() {
                      _showingLastUser = false;
                      _userCtrl.clear();
                    }),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Icon(Icons.swap_horiz_rounded,
                              color: ThemeService.accent, size: 16),
                          const SizedBox(width: 4),
                          const Text('Farklı hesapla giriş yap',
                              style: TextStyle(
                                  color: ThemeService.accent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500)),
                        ]),
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  _inputField(
                    ctrl: _userCtrl,
                    hint: 'Kullanıcı Adı',
                    icon: Icons.person_outline_rounded,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Kullanıcı adı boş olamaz'
                        : null,
                    card: card,
                    border: border,
                  ),
                  const SizedBox(height: 14),
                ],

                // ── Şifre alanı ─────────────────────────────────────────
                _inputField(
                  ctrl: _passCtrl,
                  hint: 'Şifre',
                  icon: Icons.lock_outline_rounded,
                  obscure: _obscurePass,
                  onToggleObscure: () =>
                      setState(() => _obscurePass = !_obscurePass),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Şifre boş olamaz';
                    if (v.length < 6) return 'Şifre en az 6 karakter olmalıdır';
                    return null;
                  },
                  card: card,
                  border: border,
                ),
                const SizedBox(height: 28),

                // ── Giriş butonu ────────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ThemeService.accent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white))
                        : const Text('Giriş Yap',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.3)),
                  ),
                ),
                const SizedBox(height: 22),

                // ── Kayıt ol ────────────────────────────────────────────
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const RegisterScreen())),
                    child: RichText(
                      text: const TextSpan(
                        text: 'Hesabın yok mu? ',
                        style: TextStyle(color: sub, fontSize: 14),
                        children: [
                          TextSpan(
                            text: 'Kayıt Ol',
                            style: TextStyle(
                                color: ThemeService.accent,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Önceki kullanıcı profil kartı ─────────────────────────────────────────
  Widget _buildProfileCard(
      Map<String, dynamic> user, Color sub, Color card, Color border) {
    final picPath = (user['ProfilePicture'] as String?) ?? '';
    final displayName = (user['DisplayName'] as String?) ?? '';
    final userName = (user['UserName'] as String?) ?? '';
    final email = (user['Email'] as String?) ?? '';
    final label = displayName.isNotEmpty ? displayName : userName;
    final initial = label.isNotEmpty ? label[0].toUpperCase() : 'K';
    final hasPic = picPath.isNotEmpty && File(picPath).existsSync();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Tekrar\nHoş Geldin 👋',
          style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.2)),
      const SizedBox(height: 6),
      const Text('Öğrenmeye kaldığın yerden devam et.',
          style: TextStyle(color: Color(0xFF9090A0), fontSize: 14)),
      const SizedBox(height: 24),

      // Profil kartı
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border),
        ),
        child: Row(children: [
          // Avatar
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: hasPic
                  ? null
                  : const LinearGradient(
                      colors: [Color(0xFF7C6FFF), Color(0xFF5A4FCC)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              image: hasPic
                  ? DecorationImage(
                      image: FileImage(File(picPath)), fit: BoxFit.cover)
                  : null,
              border: Border.all(
                  color: ThemeService.accent.withOpacity(0.4), width: 2),
            ),
            child: hasPic
                ? null
                : Center(
                    child: Text(initial,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(
                  email.isNotEmpty ? email : '@$userName',
                  style: TextStyle(color: sub, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ])),
          // Devam butonu ikonu
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: ThemeService.accent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_forward_rounded,
                color: ThemeService.accent, size: 18),
          ),
        ]),
      ),
    ]);
  }

  // ── Sade başlık (önceki kullanıcı yoksa) ──────────────────────────────────
  Widget _buildSimpleHeader(Color sub) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Modern ikon - çince logo yerine LexiLearn harfi
      Container(
        width: 62,
        height: 62,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7C6FFF), Color(0xFF4A3FCC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF7C6FFF).withOpacity(0.35),
                blurRadius: 16,
                offset: const Offset(0, 6))
          ],
        ),
        child: const Center(
          child: Text('L',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -1)),
        ),
      ),
      const SizedBox(height: 28),
      const Text('Tekrar\nHoş Geldin 👋',
          style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.2)),
      const SizedBox(height: 6),
      Text('Öğrenmeye kaldığın yerden devam et.',
          style: TextStyle(color: sub, fontSize: 14)),
    ]);
  }

  // ── Input field yardımcı ───────────────────────────────────────────────────
  Widget _inputField({
    required TextEditingController ctrl,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    required Color card,
    required Color border,
    bool obscure = false,
    VoidCallback? onToggleObscure,
  }) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF606070)),
        filled: true,
        fillColor: card,
        prefixIcon: Icon(icon, color: const Color(0xFF9090A0), size: 20),
        suffixIcon: onToggleObscure != null
            ? IconButton(
                icon: Icon(
                    obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: const Color(0xFF9090A0),
                    size: 20),
                onPressed: onToggleObscure,
              )
            : null,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: border, width: 1)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: ThemeService.accent, width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: ThemeService.red, width: 1.5)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: ThemeService.red, width: 2)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      validator: validator,
    );
  }
}
