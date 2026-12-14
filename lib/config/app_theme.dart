import 'package:flutter/material.dart';

/// Yellow Dot 브랜드 컬러 및 r15_addressbook 스타일 카드 UI 테마
class AppColors {
  static const Color primaryInk = Color(0xFF1E293B);
  static const Color primaryInkDark = Color(0xFF0F172A);
  static const Color yolkGold = Color(0xFFFFB300);
  static const Color yolkLight = Color(0xFFFFE57F);
  static const Color yolkDark = Color(0xFFFF8F00);
  static const Color yolkDeep = Color(0xFFFF6F00);
  static const Color softIvory = Color(0xFFFFFDF5);
  static const Color bgColor = Color(0xFFF8F9FA);
  static const Color badgeBg = Color(0xFFFFF8E1);
  static const Color badgeText = Color(0xFFB45309);
  static const Color badgeBorder = Color(0xFFFDE68A);
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.yolkGold,
        primary: AppColors.primaryInk,
        secondary: AppColors.yolkGold,
        surface: Colors.white,
      ),
      primaryColor: AppColors.primaryInk,
      scaffoldBackgroundColor: AppColors.bgColor,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primaryInk,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.primaryInk),
        titleTextStyle: TextStyle(
          color: AppColors.primaryInk,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1.5,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.yolkDark, width: 2),
        ),
      ),
    );
  }
}

/// Yellow Dot 메인 아이콘 위젯
class YellowDotLogo extends StatelessWidget {
  final double size;

  const YellowDotLogo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: size * 0.14,
            offset: Offset(0, size * 0.04),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(
          'assets/images/yellowdot_icon.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
