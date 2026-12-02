// Widget test for the SQLite-backed task list.
//
// sqflite_common_ffi performs real async I/O (native FFI calls), which does
// not progress inside the fake-async zone `testWidgets` normally runs in.
// `tester.runAsync` escapes that zone so those real futures actually resolve.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:sqlite_desktop_app/main.dart';
import 'package:sqlite_desktop_app/task_repository.dart';

void main() {
  testWidgets('can add a task and see it in the list', (WidgetTester tester) async {
    await TaskRepository.init();
    // In-memory DB keeps this test isolated from the real on-disk database.
    final repo = TaskRepository(dbPath: inMemoryDatabasePath);
    await tester.pumpWidget(MyApp(repository: repo));
    await _waitUntil(tester, () => find.byType(CircularProgressIndicator).evaluate().isEmpty);

    await tester.enterText(find.byType(TextField), 'Buy milk');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await _waitUntil(
      tester,
      () => find.widgetWithText(ListTile, 'Buy milk').evaluate().isNotEmpty,
    );

    expect(find.widgetWithText(ListTile, 'Buy milk'), findsOneWidget);
  });
}

/// Pumps real time so sqflite_common_ffi's native FFI futures (which don't
/// progress inside testWidgets' fake-async zone) get a chance to resolve,
/// until [condition] holds or we give up after ~2 seconds.
Future<void> _waitUntil(WidgetTester tester, bool Function() condition) async {
  for (var i = 0; i < 20; i++) {
    if (condition()) return;
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
  }
}
