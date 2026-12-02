import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';
import 'language_menu_button.dart';

/// Branded app bar shared by every portal screen: company name, a
/// page-specific subtitle, and the language switcher.
AppBar portalHeader(
  BuildContext context, {
  required String subtitle,
  IconData icon = Icons.shield_outlined,
}) {
  final loc = AppLocalizations.of(context)!;
  return AppBar(
    backgroundColor: Theme.of(context).colorScheme.primary,
    foregroundColor: Theme.of(context).colorScheme.onPrimary,
    titleSpacing: 16,
    actions: const [LanguageMenuButton()],
    title: Row(
      children: [
        Icon(icon, size: 28),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              loc.companyName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Lays [fields] out side by side, falling back to a stacked column on
/// narrow (mobile-width) screens. Shared by every form-style portal screen.
Widget responsiveFormRow(List<Widget> fields) {
  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 600) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < fields.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              fields[i],
            ],
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) const SizedBox(width: 16),
            Expanded(child: fields[i]),
          ],
        ],
      );
    },
  );
}

/// Branded footer (contact info + disclaimer) shared by every portal screen.
Widget portalFooter(BuildContext context) {
  final theme = Theme.of(context);
  final loc = AppLocalizations.of(context)!;
  return Material(
    color: theme.colorScheme.surfaceContainerHighest,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              loc.footerContact,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 2),
            Text(
              loc.footerDisclaimer(DateTime.now().year),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
