import 'package:flutter/material.dart';

class ThemeService extends ChangeNotifier {
  // Singleton - ChangeNotifier ile uyumlu
  static ThemeService? _inst;
  static ThemeService get instance => _inst ??= ThemeService._();
  factory ThemeService() => instance;
  ThemeService._();

  bool _isDark = true;
  bool get isDark => _isDark;

  void toggleDark() {
    _isDark = !_isDark;
    notifyListeners();
  }

  // Sabit vurgu renkleri
  static const Color accent = Color(0xFF7C6FFF);
  static const Color green = Color(0xFF4CAF50);
  static const Color yellow = Color(0xFFFFC107);
  static const Color red = Color(0xFFCF6679);

  // Dinamik renkler
  Color get scaffoldBg =>
      _isDark ? const Color(0xFF0D0D0D) : const Color(0xFFF2F2F7);
  Color get cardBg => _isDark ? const Color(0xFF1A1A2E) : Colors.white;
  Color get borderColor =>
      _isDark ? const Color(0xFF2A2A3E) : const Color(0xFFE0E0E0);
  Color get navBg => _isDark ? const Color(0xFF121218) : Colors.white;
  Color get textColor => _isDark ? Colors.white : const Color(0xFF1A1A2E);
  Color get subTextColor =>
      _isDark ? const Color(0xFF9090A0) : const Color(0xFF808090);

  ThemeData get themeData {
    final bg = scaffoldBg;
    final card = cardBg;
    final border = borderColor;
    final txt = textColor;
    final sub = subTextColor;
    final hint = _isDark ? const Color(0xFF606070) : const Color(0xFFAAAAAA);
    final bright = _isDark ? Brightness.dark : Brightness.light;

    return ThemeData(
      brightness: bright,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme(
        brightness: bright,
        primary: accent,
        onPrimary: Colors.white,
        secondary: green,
        onSecondary: Colors.white,
        error: red,
        onError: Colors.white,
        surface: card,
        onSurface: txt,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: IconThemeData(color: txt),
        titleTextStyle:
            TextStyle(color: txt, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: accent, width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: red, width: 1.5)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: red, width: 2)),
        hintStyle: TextStyle(color: hint),
        prefixIconColor: sub,
        suffixIconColor: sub,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: border,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          elevation: 0,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: txt,
          side: BorderSide(color: border),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: accent)),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: border)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? accent : Colors.grey),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? const Color(0xFF4A3FCC)
                : border),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: border,
        thumbColor: accent,
        overlayColor: accent.withOpacity(0.15),
        trackHeight: 5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      dialogTheme: DialogThemeData(
          backgroundColor: card,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: card,
        contentTextStyle: TextStyle(color: txt),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
