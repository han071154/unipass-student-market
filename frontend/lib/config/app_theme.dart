import 'package:flutter/material.dart';

/// UniPass – Mint Campus Design Tokens (21/12/2026)
/// Cả 3 vai trò (User, Moderator, Admin) dùng chung bảng màu Mint Campus,
/// phân biệt bằng tiêu đề và nhãn vai trò.
class AppTheme {
  static const String fontFamily = 'BeVietnamPro';

  static const Color mint = Color(0xFF10B981); // Chính (mint)
  static const Color mintDark = Color(0xFF047857); // Mint đậm (giá, link, icon)
  static const Color mintLight = Color(0xFFD1FAE5); // Mint nhạt (nền tab/chip)
  static const Color onMint = Color(0xFF052E22); // Chữ trên nền mint
  static const Color accentYellow = Color(0xFFFBBF24); // Nhấn vàng (độ mới)

  static const Color bgLight = Color(0xFFF8FAF9); // Nền mọi màn hình
  static const Color surfaceLight = Color(0xFFFFFFFF); // Thẻ, BottomNav
  static const Color borderLight = Color(0xFFE2ECE8);
  static const Color textPrimary = Color(0xFF10231C); // Chữ chính
  static const Color textSecondary = Color(0xFF52635C); // Chữ phụ
  static const Color inputFill = Color(0xFFFFFFFF);

  // Dark Mode Tokens
  static const Color bgDark = Color(0xFF0B1612);
  static const Color surfaceDark = Color(0xFF13221C);
  static const Color borderDark = Color(0xFF233A31);

  // Semantic colors
  static const Color statusSuccessBg = Color(0xFFD1FAE5);
  static const Color statusSuccessFg = Color(0xFF065F46);
  static const Color statusWarningBg = Color(0xFFFEF3C7);
  static const Color statusWarningFg = Color(0xFF92400E);
  static const Color statusDangerBg = Color(0xFFFEE2E2);
  static const Color statusDangerFg = Color(0xFFB91C1C);
  static const Color statusMutedBg = Color(0xFFE5E7EB);
  static const Color statusMutedFg = Color(0xFF374151);

  // Aliases kept compatible across existing screens (all unified to Mint Campus)
  static const Color userPrimary = mintDark;
  static const Color userSoft = mintLight;
  static const Color modPrimary = mintDark;
  static const Color modSoft = mintLight;
  static const Color adminPrimary = mintDark;
  static const Color adminAccent = mint;
  static const Color adminAccentBright = mint;

  static const Color primaryColor = mintDark;
  static const Color secondaryColor = mint;
  static const Color accentAmber = Color(0xFFB45309);
  static const Color accentRose = Color(0xFFB91C1C);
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
    Color seed = mint,
    Brightness brightness = Brightness.light,
  }) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? bgDark : bgLight;
    final surface = isDark ? surfaceDark : surfaceLight;
    final border = isDark ? borderDark : borderLight;
    final onBg = isDark ? const Color(0xFFECFDF5) : textPrimary;
    final sub = isDark ? const Color(0xFF9FB5AC) : textSecondary;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: mint,
      primary: mint,
      onPrimary: onMint,
      secondary: mintDark,
      brightness: brightness,
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: onBg,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 2,
        shadowColor: textPrimary.withValues(alpha: 0.15),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF0E1B16) : const Color(0xFFF1F5F3),
        hintStyle: TextStyle(color: sub, fontSize: 13.5),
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
          borderSide: const BorderSide(color: mint, width: 1.6),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: mint,
          foregroundColor: onMint,
          elevation: 0,
          minimumSize: const Size.fromHeight(48),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onBg,
          minimumSize: const Size.fromHeight(46),
          side: BorderSide(color: border, width: 1.2),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        selectedColor: mintLight,
        side: BorderSide(color: border),
        labelStyle:
            TextStyle(fontFamily: fontFamily, fontSize: 12.5, color: onBg),
        secondaryLabelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 12.5,
          color: onMint,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        height: 68,
        indicatorColor: isDark ? mintDark.withValues(alpha: 0.35) : mintLight,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontFamily: fontFamily,
              color: isDark ? mintLight : mintDark,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            );
          }
          return TextStyle(fontFamily: fontFamily, color: sub, fontSize: 11.5);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: isDark ? mintLight : mintDark);
          }
          return IconThemeData(color: sub);
        }),
      ),
    );
  }

  static ThemeData get lightTheme => buildTheme(seed: mint);
}
