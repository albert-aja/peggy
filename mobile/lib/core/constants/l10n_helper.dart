import 'package:flutter/material.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/gen_l10n/app_localizations_en.dart';

/// Extension to safely get AppLocalizations
extension AppLocalizationsExt on BuildContext {
  AppLocalizations get l10n {
    return AppLocalizations.of(this) ?? _defaultLocalizations();
  }
}

/// Default English localizations when context is null
AppLocalizations _defaultLocalizations() {
  return AppLocalizationsEn();
}

