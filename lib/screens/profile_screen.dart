import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/database_helper.dart';
import '../services/user_session.dart';
import '../services/theme_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  int _dailyGoal = 10;
  List<int> _intervals = [1, 7, 30, 90, 180, 365];

  final ts = ThemeService();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() => setState(() {}));
    final s = UserSession();
    _soundEnabled = s.soundEnabled;
    _vibrationEnabled = s.vibrationEnabled;
    _dailyGoal = s.dailyWordGoal;
    _intervals = [
      s.interval1,
      s.interval2,
      s.interval3,
      s.interval4,
      s.interval5,
      s.interval6
    ];
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSetting(Map<String, dynamic> settings) async {
    final userId = UserSession().userId ?? 1;
    await DatabaseHelper().updateUserSettings(userId, settings);
    final updated = await DatabaseHelper().getUserById(userId);
    if (updated != null && mounted) {
      UserSession().setUser(updated);
      setState(() {});
    }
  }

  Future<void> _pickProfilePhoto() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    await _saveSetting({'ProfilePicture': picked.path});
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = UserSession();
    return Scaffold(
      backgroundColor: ts.scaffoldBg,
      body: SafeArea(
          child: Column(children: [
        _buildHeader(s),
        const SizedBox(height: 14),
        _buildTabBar(),
        const SizedBox(height: 12),
        Expanded(
            child: TabBarView(
          controller: _tabCtrl,
          children: [_buildSettings(), _buildAccount(s)],
        )),
      ])),
    );
  }

  // ── PROFİL BAŞLIK ─────────────────────────────────────────────────────────
  Widget _buildHeader(UserSession s) {
    final picPath = s.profilePicture ?? '';
    final hasPic = picPath.isNotEmpty && File(picPath).existsSync();

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
      child: Row(children: [
        GestureDetector(
          onTap: _pickProfilePhoto,
          child: Stack(children: [
            Container(
              width: 64,
              height: 64,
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
                border: Border.all(color: ThemeService.accent, width: 2),
              ),
              child: hasPic
                  ? null
                  : Center(
                      child: Text(s.initial,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold)),
                    ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: ThemeService.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: ts.scaffoldBg, width: 2),
                ),
                child: const Icon(Icons.camera_alt_rounded,
                    color: Colors.white, size: 12),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.displayLabel,
              style: TextStyle(
                  color: ts.textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(
            s.email?.isNotEmpty == true ? s.email! : ('@' + (s.userName ?? '')),
            style: TextStyle(color: ts.subTextColor, fontSize: 13),
          ),
        ])),
        const SizedBox(width: 10),
        // Dark / Light mode toggle
        GestureDetector(
          onTap: () {
            ts.toggleDark();
            setState(() {});
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color:
                  ts.isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF0EDFF),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: ts.isDark
                    ? ThemeService.accent.withOpacity(0.4)
                    : ThemeService.accent.withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Text(
                ts.isDark ? '🌙' : '☀️',
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // ── TAB BAR ───────────────────────────────────────────────────────────────
  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: ts.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ts.borderColor),
        ),
        child: TabBar(
          controller: _tabCtrl,
          indicator: BoxDecoration(
              color: ThemeService.accent,
              borderRadius: BorderRadius.circular(10)),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: Colors.white,
          unselectedLabelColor: ts.subTextColor,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          padding: const EdgeInsets.all(4),
          tabs: const [Tab(text: '⚙️  Ayarlar'), Tab(text: '👤  Hesap')],
        ),
      ),
    );
  }

  // ── AYARLAR SEKMESİ ───────────────────────────────────────────────────────
  Widget _buildSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('🔊  SES & TİTREŞİM'),
        _toggle(Icons.volume_up_outlined, 'Ses Efektleri', null, _soundEnabled,
            (v) {
          setState(() => _soundEnabled = v);
          _saveSetting({'SoundEnabled': v ? 1 : 0});
        }),
        _toggle(Icons.vibration_outlined, 'Titreşim', null, _vibrationEnabled,
            (v) {
          setState(() => _vibrationEnabled = v);
          _saveSetting({'VibrationEnabled': v ? 1 : 0});
        }),
        const SizedBox(height: 16),
        _label('🎯  GÜNLÜK HEDEF'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: ts.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ts.borderColor)),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('$_dailyGoal Kelime / Gün',
                  style: TextStyle(
                      color: ts.textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              Text('$_dailyGoal',
                  style: const TextStyle(
                      color: ThemeService.accent, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 6),
            Slider(
              value: _dailyGoal.toDouble(),
              min: 5,
              max: 50,
              divisions: 9,
              onChanged: (v) => setState(() => _dailyGoal = v.round()),
              onChangeEnd: (v) {
                UserSession().dailyWordGoal = v.round();
                _saveSetting({'DailyWordGoal': v.round()});
              },
            ),
          ]),
        ),
        const SizedBox(height: 16),
        _label('🔁  TEKRAR ARALIĞI (Gün)'),
        _intervalSettings(ts),
        const SizedBox(height: 16),
        _label('👤  HESAP İŞLEMLERİ'),
        _arrow(Icons.logout_rounded, 'Çıkış Yap', null, _logout, danger: true),
        const SizedBox(height: 24),
      ]),
    );
  }

  // ── HESAP SEKMESİ ─────────────────────────────────────────────────────────
  Widget _buildAccount(UserSession s) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('✏️  PROFİL BİLGİLERİ'),
        _arrow(
            Icons.person_outline_rounded,
            'Görünen Ad',
            s.displayLabel,
            () => _editField(
                title: 'Görünen Ad',
                current: s.displayName ?? '',
                hint: 'Adın nasıl görünsün?',
                onSave: (v) => _saveSetting({'DisplayName': v}))),
        _arrow(
            Icons.email_outlined,
            'E-posta',
            s.email?.isNotEmpty == true ? s.email! : 'Eklenmemiş',
            () => _editField(
                title: 'E-posta Adresi',
                current: s.email ?? '',
                hint: 'ornek@email.com',
                keyboard: TextInputType.emailAddress,
                validator: (v) {
                  if (v.isEmpty) return null;
                  if (!RegExp(r'^[\w\-.]+@[\w\-.]+\.[a-z]{2,}$').hasMatch(v))
                    return 'Geçerli e-posta girin';
                  return null;
                },
                onSave: (v) => _saveSetting({'Email': v}))),
        _arrow(Icons.photo_camera_outlined, 'Profil Fotoğrafı', 'Galeriden seç',
            _pickProfilePhoto),
        const SizedBox(height: 16),
        _label('🔐  GÜVENLİK'),
        _arrow(Icons.lock_outline_rounded, 'Şifre Değiştir', null,
            _showChangePassword),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ThemeService.accent.withOpacity(0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ThemeService.accent.withOpacity(0.2)),
          ),
          child: Row(children: [
            const Icon(Icons.info_outline_rounded,
                color: ThemeService.accent, size: 18),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Kullanıcı Adı: @${s.userName}',
                      style: const TextStyle(
                          color: ThemeService.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                  Text('Kullanıcı adı değiştirilemez.',
                      style: TextStyle(color: ts.subTextColor, fontSize: 11)),
                ])),
          ]),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  // ── YARDIMCI WİDGETLER ────────────────────────────────────────────────────
  Widget _intervalSettings(ThemeService ts) {
    final labels = [
      '1. Tekrar',
      '2. Tekrar',
      '3. Tekrar',
      '4. Tekrar',
      '5. Tekrar',
      '6. Tekrar'
    ];
    final defaults = [1, 7, 30, 90, 180, 365];
    final maxVals = [7, 30, 90, 180, 365, 730];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ts.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ts.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Tekrar aralıklarını özelleştir',
                style: TextStyle(color: ts.subTextColor, fontSize: 12)),
            GestureDetector(
              onTap: () {
                setState(() => _intervals = [1, 7, 30, 90, 180, 365]);
                _saveIntervals();
              },
              child: const Text('Varsayılan',
                  style: TextStyle(
                      color: ThemeService.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 12),
          ...List.generate(6, (i) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(labels[i],
                            style: TextStyle(
                                color: ts.textColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w500)),
                        Text('${_intervals[i]} gün',
                            style: const TextStyle(
                                color: ThemeService.accent,
                                fontSize: 13,
                                fontWeight: FontWeight.bold)),
                      ]),
                  SliderTheme(
                    data: SliderThemeData(
                      activeTrackColor: ThemeService.accent,
                      inactiveTrackColor: ts.borderColor,
                      thumbColor: ThemeService.accent,
                      overlayColor: ThemeService.accent.withOpacity(0.15),
                      trackHeight: 4,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 8),
                    ),
                    child: Slider(
                      value: _intervals[i].toDouble(),
                      min: 1,
                      max: maxVals[i].toDouble(),
                      divisions: maxVals[i] - 1,
                      onChanged: (v) {
                        setState(() {
                          _intervals[i] = v.round();
                          // Sonraki aralık öncekinden küçük olamaz
                          for (int j = i + 1; j < 6; j++) {
                            if (_intervals[j] <= _intervals[j - 1]) {
                              _intervals[j] = _intervals[j - 1] + 1;
                            }
                          }
                        });
                      },
                      onChangeEnd: (_) => _saveIntervals(),
                    ),
                  ),
                  if (i < 5) const SizedBox(height: 4),
                ]);
          }),
        ],
      ),
    );
  }

  Future<void> _saveIntervals() async {
    final userId = UserSession().userId ?? 1;
    await _saveSetting({
      'Interval1': _intervals[0],
      'Interval2': _intervals[1],
      'Interval3': _intervals[2],
      'Interval4': _intervals[3],
      'Interval5': _intervals[4],
      'Interval6': _intervals[5],
    });
    final s = UserSession();
    s.interval1 = _intervals[0];
    s.interval2 = _intervals[1];
    s.interval3 = _intervals[2];
    s.interval4 = _intervals[3];
    s.interval5 = _intervals[4];
    s.interval6 = _intervals[5];
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(text,
            style: TextStyle(
                color: ts.subTextColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6)),
      );

  Widget _toggle(IconData icon, String title, String? sub, bool val,
      ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
          color: ts.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ts.borderColor)),
      child: Row(children: [
        Icon(icon, color: ThemeService.accent, size: 20),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(color: ts.textColor, fontSize: 14)),
          if (sub != null)
            Text(sub, style: TextStyle(color: ts.subTextColor, fontSize: 12)),
        ])),
        Switch(value: val, onChanged: onChanged),
      ]),
    );
  }

  Widget _arrow(IconData icon, String title, String? sub, VoidCallback onTap,
      {bool danger = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
            color: ts.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ts.borderColor)),
        child: Row(children: [
          Icon(icon,
              color: danger ? ThemeService.red : ThemeService.accent, size: 20),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: TextStyle(
                        color: danger ? ThemeService.red : ts.textColor,
                        fontSize: 14)),
                if (sub != null)
                  Text(sub,
                      style: TextStyle(color: ts.subTextColor, fontSize: 12),
                      overflow: TextOverflow.ellipsis),
              ])),
          Icon(Icons.chevron_right_rounded, color: ts.subTextColor, size: 20),
        ]),
      ),
    );
  }

  void _editField({
    required String title,
    required String current,
    required String hint,
    required Function(String) onSave,
    TextInputType keyboard = TextInputType.text,
    String? Function(String)? validator,
  }) {
    final ctrl = TextEditingController(text: current);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ts.cardBg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      color: ts.textColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                  controller: ctrl,
                  keyboardType: keyboard,
                  autofocus: true,
                  style: TextStyle(color: ts.textColor),
                  decoration: InputDecoration(hintText: hint)),
              const SizedBox(height: 16),
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final err = validator?.call(ctrl.text.trim());
                      if (err != null) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(err)));
                        return;
                      }
                      onSave(ctrl.text.trim());
                      Navigator.pop(context);
                      setState(() {});
                    },
                    child: const Text('Kaydet'),
                  )),
            ]),
      ),
    );
  }

  void _showChangePassword() {
    final currCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ts.cardBg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24),
        child: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Şifre Değiştir',
                  style: TextStyle(
                      color: ts.textColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextFormField(
                  controller: currCtrl,
                  obscureText: true,
                  style: TextStyle(color: ts.textColor),
                  decoration: const InputDecoration(hintText: 'Mevcut Şifre'),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Boş olamaz' : null),
              const SizedBox(height: 10),
              TextFormField(
                  controller: newCtrl,
                  obscureText: true,
                  style: TextStyle(color: ts.textColor),
                  decoration: const InputDecoration(
                      hintText: 'Yeni Şifre (min 6 karakter)'),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Boş olamaz';
                    if (v.length < 6) return 'Min 6 karakter';
                    return null;
                  }),
              const SizedBox(height: 10),
              TextFormField(
                  controller: confCtrl,
                  obscureText: true,
                  style: TextStyle(color: ts.textColor),
                  decoration:
                      const InputDecoration(hintText: 'Yeni Şifre Tekrar'),
                  validator: (v) =>
                      v != newCtrl.text ? 'Şifreler eşleşmiyor' : null),
              const SizedBox(height: 16),
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final user = await DatabaseHelper().loginUser(
                          UserSession().userName ?? '', currCtrl.text);
                      if (user == null) {
                        if (mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Mevcut şifre yanlış!')));
                        return;
                      }
                      await DatabaseHelper().updatePassword(
                          UserSession().userId ?? 1, newCtrl.text);
                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Şifre güncellendi ✓'),
                                backgroundColor: ThemeService.green));
                      }
                    },
                    child: const Text('Güncelle'),
                  )),
            ])),
      ),
    );
  }

  void _logout() {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              backgroundColor: ts.cardBg,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: Text('Çıkış Yap', style: TextStyle(color: ts.textColor)),
              content: Text('Hesabından çıkmak istiyor musunuz?',
                  style: TextStyle(color: ts.subTextColor)),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('İptal',
                        style: TextStyle(color: ts.subTextColor))),
                TextButton(
                  onPressed: () {
                    UserSession().clear();
                    Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (_) => false);
                  },
                  child: const Text('Çıkış Yap',
                      style: TextStyle(color: ThemeService.red)),
                ),
              ],
            ));
  }
}
