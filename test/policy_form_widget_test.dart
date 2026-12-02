// Widget test for the policy holder / insured person form.
//
// Same rationale as widget_test.dart: sqflite_common_ffi performs real async
// I/O, so we escape the fake-async zone with `tester.runAsync`.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:sqlite_desktop_app/l10n/app_localizations.dart';
import 'package:sqlite_desktop_app/policy_form_page.dart';
import 'package:sqlite_desktop_app/policy_repository.dart';
import 'package:sqlite_desktop_app/task_repository.dart';

void main() {
  testWidgets('can fill the policy form and save a record', (WidgetTester tester) async {
    await TaskRepository.init();
    final repo = PolicyRepository(dbPath: inMemoryDatabasePath);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: PolicyFormPage(repository: repo),
      ),
    );
    await _waitUntil(tester, () => find.byType(CircularProgressIndicator).evaluate().isEmpty);

    await _enterText(tester, find.widgetWithText(TextFormField, 'Policy Number'), 'POL-1001');
    await _enterText(tester, find.widgetWithText(TextFormField, 'Full Name').first, 'Jane Doe');
    await _enterText(tester, find.widgetWithText(TextFormField, 'Email'), 'jane@example.com');
    await _enterText(tester, find.widgetWithText(TextFormField, 'Phone Number'), '5551234567');
    await _enterText(tester, find.widgetWithText(TextFormField, 'Address'), '1 Main St');
    await _enterText(
      tester,
      find.widgetWithText(TextFormField, 'Date of Birth (YYYY-MM-DD)').first,
      '1990-01-01',
    );
    await _enterText(tester, find.widgetWithText(TextFormField, 'Full Name').last, 'John Doe');
    await _enterText(
      tester,
      find.widgetWithText(TextFormField, 'Date of Birth (YYYY-MM-DD)').last,
      '2015-05-05',
    );

    final saveButton = find.widgetWithText(FilledButton, 'Save Policy Details');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await _waitUntil(
      tester,
      () => find.text('Jane Doe — Policy #POL-1001').evaluate().isNotEmpty,
    );

    expect(find.text('Jane Doe — Policy #POL-1001'), findsOneWidget);
    expect(find.text('Insured: John Doe (Self)'), findsOneWidget);
  });
}

Future<void> _enterText(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
}

Future<void> _waitUntil(WidgetTester tester, bool Function() condition) async {
  for (var i = 0; i < 20; i++) {
    if (condition()) return;
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
  }
}
