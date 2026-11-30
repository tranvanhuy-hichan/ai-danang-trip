import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../auth/auth_controller.dart';

/// Một ngôn ngữ được hỗ trợ. [apiCode] là mã dùng với backend (bảng `languages`).
class AppLanguage {
  const AppLanguage(this.locale, this.apiCode, this.nativeName);
  final Locale locale;
  final String apiCode;
  final String nativeName;
}

/// 10 ngôn ngữ bắt buộc (xem docs/features/F17).
const supportedLanguages = <AppLanguage>[
  AppLanguage(Locale('vi'), 'vi', 'Tiếng Việt'),
  AppLanguage(Locale('en'), 'en', 'English'),
  AppLanguage(Locale('ko'), 'ko', '한국어'),
  AppLanguage(Locale('zh'), 'zh-Hans', '简体中文'),
  AppLanguage(Locale('ja'), 'ja', '日本語'),
  AppLanguage(Locale('ru'), 'ru', 'Русский'),
  AppLanguage(Locale('fr'), 'fr', 'Français'),
  AppLanguage(Locale('de'), 'de', 'Deutsch'),
  AppLanguage(Locale('es'), 'es', 'Español'),
  AppLanguage(Locale('th'), 'th', 'ไทย'),
];

final supportedLocales = [for (final l in supportedLanguages) l.locale];

final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider phải được override trong main()'),
);

const _prefKey = 'locale';

/// Ngôn ngữ giao diện. `null` = theo hệ thống (nếu hệ thống không nằm trong danh sách → en).
class LocaleController extends Notifier<Locale?> {
  @override
  Locale? build() {
    final code = ref.read(sharedPrefsProvider).getString(_prefKey);
    if (code == null) return null;
    for (final l in supportedLanguages) {
      if (l.locale.languageCode == code) return l.locale;
    }
    return null;
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    await ref.read(sharedPrefsProvider).setString(_prefKey, locale.languageCode);
    final auth = ref.read(authProvider);
    if (auth.user != null) {
      try {
        await ref.read(dioProvider).patch<void>('/me', data: {'language': languageOf(locale).apiCode});
      } catch (_) {}
    }
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale?>(LocaleController.new);

/// Mã ngôn ngữ gửi cho backend (`vi`, `en`, `zh-Hans`...).
AppLanguage languageOf(Locale? locale) {
  return supportedLanguages.firstWhere(
    (l) => l.locale.languageCode == locale?.languageCode,
    orElse: () => supportedLanguages[1],
  );
}
