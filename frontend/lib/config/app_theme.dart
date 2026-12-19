import 'package:flutter/material.dart';

class AppTheme {
  // Fresh Campus Design Tokens
  static const Color bgLight = Color(0xFFF8FAFC);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color inputFill = Color(0xFFF1F5F9);

  // Dark Mode Tokens
  static const Color bgDark = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF1E293B);
  static const Color borderDark = Color(0xFF334155);

  // Role Accent Colors
  static const Color userPrimary = Color(0xFF059669); // Emerald
  static const Color userSoft = Color(0xFFECFDF5);
  static const Color modPrimary = Color(0xFF0284C7); // Sky/Cyan
  static const Color modSoft = Color(0xFFF0F9FF);
  static const Color adminPrimary = Color(0xFF0F172A); // Slate Navy
  static const Color adminAccent = Color(0xFF10B981); // Finance Green
  static const Color adminAccentBright = Color(0xFF34D399);

  // Backwards-compatible aliases
  static const Color primaryColor = userPrimary;
  static const Color secondaryColor = modPrimary;
  static const Color accentAmber = Color(0xFFD97706);
  static const Color accentRose = Color(0xFFDC2626);
  static const Color scaffoldBg = bgLight;

  static const List<String> banks = [
    'MB Bank',
    'Vietcombank',
    'Techcombank',
    'BIDV',
    'ACB',
    'VietinBank',
    'TPBank',
    'VPBank',
    'Sacombank',
    'MoMo',
  ];

  static const List<String> universities = [
    'ĐH Bách Khoa TP.HCM',
    'ĐH Khoa học Tự nhiên',
    'ĐH Công nghệ Thông tin (UIT)',
    'ĐH Kinh tế TP.HCM (UEH)',
    'ĐH HUTECH',
    'ĐH Sư phạm Kỹ thuật',
    'ĐH Bách Khoa Hà Nội',
    'ĐH Quốc gia Hà Nội',
    'ĐH FPT',
    'Khác',
  ];

  static const List<String> areas = [
    'Quận 1',
    'Quận 3',
    'Quận 5',
    'Quận 7',
    'Quận 10',
    'Bình Thạnh',
    'Thủ Đức',
    'Gò Vấp',
    'Phú Nhuận',
    'Tân Bình',
    'Cầu Giấy (HN)',
    'Hai Bà Trưng (HN)',
    'Đống Đa (HN)',
    'Khác',
  ];

  static ThemeData buildTheme({
    Color seed = userPrimary,
    Brightness brightness = Brightness.light,
  }) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? bgDark : bgLight;
    final surface = isDark ? surfaceDark : surfaceLight;
    final border = isDark ? borderDark : borderLight;
    final onBg = isDark ? const Color(0xFFF8FAFC) : textPrimary;
    final sub = isDark ? const Color(0xFF94A3B8) : textSecondary;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      primary: seed,
      brightness: brightness,
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: onBg,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        shape: Border(bottom: BorderSide(color: border, width: 1)),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF0F172A) : inputFill,
        hintStyle: TextStyle(color: sub, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: seed, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: seed,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(48),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onBg,
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: border, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        height: 66,
        indicatorColor: seed.withValues(alpha: isDark ? 0.25 : 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              color: seed,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            );
          }
          return TextStyle(color: sub, fontSize: 11.5);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: seed);
          }
          return IconThemeData(color: sub);
        }),
      ),
    );
  }

  static ThemeData get lightTheme => buildTheme(seed: userPrimary);
}
