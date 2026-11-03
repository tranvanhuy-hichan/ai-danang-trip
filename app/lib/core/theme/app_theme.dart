import 'package:flutter/material.dart';

/// Bảng màu & token thiết kế. Phong cách: phẳng, nền trắng, chữ đen/xám, MỘT màu nhấn (xanh dương);
/// ảnh thật là nhân vật chính. Không đổ bóng, không gradient (trừ lớp phủ tối trên ảnh), góc bo nhỏ.
class AppColors {
  // Thương hiệu: xanh biển Đà Nẵng. Dùng cho nút, tab, liên kết, trạng thái đang chọn.
  static const accent = Color(0xFF0B80D9);
  static const accentSoft = Color(0xFFE6F3FD);
  static const accentDeep = Color(0xFF0A4F8F);
  // Chữ: navy thay cho đen thuần (tươi và dễ chịu hơn)
  static const ink = Color(0xFF0F2A43);
  static const muted = Color(0xFF5B7083);
  static const line = Color(0xFFE3EBF3);
  static const surface = Color(0xFFF2F7FC);
  static const danger = Color(0xFFD92D20);
  static const star = Color(0xFFF5A623);
  // Màu phụ theo chủ đề (dùng ở dạng pastel cho nền ô danh mục)
  static const sun = Color(0xFFFF7A2F);
  static const sunSoft = Color(0xFFFFF0E5);
  static const teal = Color(0xFF0F9D8A);
  static const tealSoft = Color(0xFFE2F6F2);
  static const indigo = Color(0xFF4A56D6);
  static const indigoSoft = Color(0xFFEAECFC);
}

class AppRadius {
  static const small = 6.0;
  static const medium = 8.0;
}

class AppTheme {
  static const fontFamily = 'BeVietnamPro';

  /// Ứng dụng chỉ dùng giao diện sáng (xem main.dart). `dark()` giữ lại để bật sau.
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.accent, brightness: brightness).copyWith(
      primary: isLight ? AppColors.accent : const Color(0xFF7BA2FF),
      onPrimary: isLight ? Colors.white : AppColors.ink,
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
        headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.medium), borderSide: const BorderSide(color: AppColors.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.medium), borderSide: const BorderSide(color: AppColors.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.medium), borderSide: const BorderSide(color: AppColors.accent, width: 1.6)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), textStyle: btnText, shape: shape, elevation: 0),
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
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.accent : const Color(0xFFD1D5DB)),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: AppColors.ink, shape: shape),
    );
  }
}
