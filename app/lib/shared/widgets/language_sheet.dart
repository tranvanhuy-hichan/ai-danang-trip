import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/locale_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Bottom sheet chọn 1 trong 10 ngôn ngữ (F17).
Future<void> showLanguageSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    builder: (_) => const _LanguageSheet(),
  );
}

class _LanguageSheet extends ConsumerWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = Localizations.localeOf(context).languageCode;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text(l10n.chooseLanguage, style: Theme.of(context).textTheme.titleLarge)),
          for (final lang in supportedLanguages)
            ListTile(
              title: Text(lang.nativeName, style: TextStyle(fontWeight: lang.locale.languageCode == current ? FontWeight.w700 : FontWeight.w500)),
              trailing: lang.locale.languageCode == current ? const Icon(Icons.check_rounded, color: AppColors.accent) : null,
              onTap: () {
                ref.read(localeProvider.notifier).setLocale(lang.locale);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    );
  }
}
