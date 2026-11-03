import 'package:flutter/widgets.dart';

/// Nội dung song ngữ cho DỮ LIỆU MẪU (địa điểm, câu chuyện văn hoá, chat...).
/// Khi có API, nội dung sẽ đến từ bảng `*_translations` theo 10 ngôn ngữ; ở đây chỉ có vi/en (ngôn ngữ khác dùng en).
class LText {
  const LText(this.en, [this.vi]);
  final String en;
  final String? vi;
  String of(String lang) => lang == 'vi' ? (vi ?? en) : en;
}

extension LangContext on BuildContext {
  String get lang => Localizations.localeOf(this).languageCode;
  String t(LText x) => x.of(lang);
}
