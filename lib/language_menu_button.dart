import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';
import 'locale_controller.dart';

/// A globe icon with an English/Japanese picker, reused by every screen.
class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return PopupMenuButton<Locale>(
      icon: const Icon(Icons.language),
      tooltip: loc.languageMenuTooltip,
      onSelected: (locale) => LocaleController.locale.value = locale,
      itemBuilder: (context) => const [
        PopupMenuItem(value: Locale('en'), child: Text('English')),
        PopupMenuItem(value: Locale('ja'), child: Text('日本語')),
      ],
    );
  }
}
