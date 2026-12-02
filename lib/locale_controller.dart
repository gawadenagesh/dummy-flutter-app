import 'package:flutter/material.dart';

/// Holds the app-wide UI locale so any screen can switch it without plumbing
/// state through the widget tree.
class LocaleController {
  LocaleController._();

  static final ValueNotifier<Locale> locale = ValueNotifier(const Locale('en'));
}
