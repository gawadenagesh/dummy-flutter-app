// Widget test for the policy design / quotation screen.
//
// Same rationale as policy_form_widget_test.dart: sqflite_common_ffi performs
// real async I/O, so we escape the fake-async zone with `tester.runAsync`.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:sqlite_desktop_app/design_repository.dart';
import 'package:sqlite_desktop_app/l10n/app_localizations.dart';
import 'package:sqlite_desktop_app/policy_design_page.dart';
import 'package:sqlite_desktop_app/task_repository.dart';

void main() {
  testWidgets('can fill the policy design form and save a plan', (WidgetTester tester) async {
    await TaskRepository.init();
    final repo = DesignRepository(dbPath: inMemoryDatabasePath);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: PolicyDesignPage(repository: repo),
      ),
    );
    await _waitUntil(tester, () => find.byType(CircularProgressIndicator).evaluate().isEmpty);

    await _enterText(tester, find.widgetWithText(TextFormField, 'Full Name').first, 'Axa Taro');
    await _enterText(tester, find.widgetWithText(TextFormField, 'Full Name').last, 'Axa Hanako');
    await _enterText(
      tester,
      find.widgetWithText(TextFormField, 'Date of Birth (YYYY-MM-DD)'),
      '1990-01-01',
    );

    // Products, Contract Details and Riders & Payment Options are currently
    // hidden from the form, so there's nothing to fill in for them here.

    // Unfocus the last text field first: a focused field re-asserts its own
    // scroll-into-view on every pump, fighting the scroll below.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Insured Amount'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'Contract Scheduled Date'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Calculate Premium'), findsNothing);

    final saveButton = find.widgetWithText(FilledButton, 'Save Design');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await _waitUntil(
      tester,
      () => find.text('Axa Taro — 1 product(s)').evaluate().isNotEmpty,
    );

    expect(find.text('Axa Taro — 1 product(s)'), findsOneWidget);
    expect(find.text('Insured: Axa Hanako · Total Premium: 0'), findsOneWidget);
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
