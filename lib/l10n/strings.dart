import 'package:elite_ring/data/settings.dart';
import 'package:elite_ring/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

export 'package:elite_ring/l10n/app_localizations.dart';

/// Resolves the primary system language with English as the fallback.
Locale displayLocale(AppLanguage language, Locale system) => switch (language) {
  AppLanguage.system => Locale(system.languageCode == 'ja' ? 'ja' : 'en'),
  AppLanguage.en => const Locale('en'),
  AppLanguage.ja => const Locale('ja'),
};

/// Allows standalone widgets to use the host's locale without app delegates.
extension LocalizedContext on BuildContext {
  /// Messages for the current locale.
  AppLocalizations get strings =>
      AppLocalizations.of(this) ??
      lookupAppLocalizations(
        displayLocale(AppLanguage.system, Localizations.localeOf(this)),
      );
}

/// Localizes known configuration errors and preserves diagnostic details.
String configMessage(AppLocalizations strings, String message) =>
    switch (message) {
      'Close distance must exceed the dead zone.' => strings.distanceError,
      'Could not monitor config.json.' => strings.monitorError,
      'Could not read config.json.' => strings.readError,
      'Invalid config.json.' => strings.invalidConfig,
      'config.json changed externally.' => strings.changed,
      'Invalid action in config.json.' => strings.invalidAction,
      'Invalid activationKeys.' => strings.invalidKeys,
      _ => message,
    };
