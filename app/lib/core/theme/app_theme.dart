import 'package:flutter/material.dart';

/// Bảng màu & token thiết kế chuẩn mực cao cấp theo phong cách các ứng dụng du lịch hàng đầu
/// (Airbnb, Klook, Apple Maps Guides, Hopper).
/// Tinh tế, thoáng đãng, sang trọng, tôn vinh hình ảnh và nội dung du lịch Đà Nẵng.
class AppColors {
  // Thương hiệu: Xanh biển sâu Đà Nẵng (Sapphire Azure) - sang trọng, tinh tế, hiện đại
  static const accent = Color(0xFF0077E6);
  static const accentSoft = Color(0xFFF0F7FF);
  static const accentDeep = Color(0xFF005BB5);

  // Chữ: Slate Navy đậm (sắc nét, hiện đại hơn đen thuần)
  static const ink = Color(0xFF0F172A);
  static const muted = Color(0xFF64748B);
  static const line = Color(0xFFE2E8F0);
  static const surface = Color(0xFFF8FAFC);
  static const danger = Color(0xFFEF4444);
  static const star = Color(0xFFF59E0B);

  // Màu phụ theo chủ đề (dùng ở dạng pastel cho nền ô danh mục)
  static const sun = Color(0xFFEA580C);
  static const sunSoft = Color(0xFFFFF7ED);
  static const teal = Color(0xFF0D9488);
  static const tealSoft = Color(0xFFF0FDFA);
  static const indigo = Color(0xFF4F46E5);
  static const indigoSoft = Color(0xFFEEF2FF);
}

class AppRadius {
  static const small = 8.0;
  static const medium = 14.0;
  static const large = 20.0;
}

class AppTheme {
  static const fontFamily = 'BeVietnamPro';

  /// Ứng dụng chỉ dùng giao diện sáng (xem main.dart). `dark()` giữ lại để bật sau.
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.accent, brightness: brightness).copyWith(
      primary: isLight ? AppColors.accent : const Color(0xFF60A5FA),
      onPrimary: Colors.white,
      secondary: AppColors.accent,
      surface: isLight ? Colors.white : null,
      onSurface: isLight ? AppColors.ink : null,
      onSurfaceVariant: isLight ? AppColors.muted : null,
      outlineVariant: isLight ? AppColors.line : null,
    );

    final base = ThemeData(useMaterial3: true, brightness: brightness, colorScheme: scheme, fontFamily: fontFamily);
    final text = base.textTheme.apply(
      fontFamily: fontFamily,
      bodyColor: isLight ? AppColors.ink : null,
      displayColor: isLight ? AppColors.ink : null,
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.medium));
    const btnText = TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 15);

    return base.copyWith(
      scaffoldBackgroundColor: isLight ? Colors.white : null,
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(elevation: 0, color: Colors.white, margin: EdgeInsets.zero, shape: shape),
      inputDecorationTheme: InputDecorationTheme(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.medium), borderSide: const BorderSide(color: AppColors.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.medium), borderSide: const BorderSide(color: AppColors.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.medium), borderSide: const BorderSide(color: AppColors.accent, width: 1.6)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          textStyle: btnText,
          shape: shape,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.line),
          textStyle: btnText,
          shape: shape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: AppColors.accent, textStyle: btnText.copyWith(fontSize: 14))),
      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.accent,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.accent,
        dividerColor: AppColors.line,
        labelStyle: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 14),
        unselectedLabelStyle: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w500, fontSize: 14),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, space: 1, thickness: 1),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.accent : const Color(0xFFCBD5E1)),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: AppColors.ink, shape: shape),
    );
  }
}
