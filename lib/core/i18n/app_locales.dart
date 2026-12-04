import 'package:flutter/widgets.dart';

/// The two interface languages. Urdu is right-to-left; Flutter's
/// GlobalWidgetsLocalizations gives every screen RTL Directionality from it.
class AppLocales {
  AppLocales._();

  static const english = Locale('en', 'US');
  static const urdu = Locale('ur', 'PK');
  static const supported = [english, urdu];
}
