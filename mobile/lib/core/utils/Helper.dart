import 'package:bcrypt/bcrypt.dart';
import 'package:flutter/cupertino.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../gen_l10n/app_localizations.dart';
import '../enums/error_key.dart';
import '../errors/app_error.dart';

class Helper {
  static Future<PackageInfo> getInfo() async {
    return await PackageInfo.fromPlatform();
  }

  static String hashText(String text) {
    return BCrypt.hashpw(text, BCrypt.gensalt(logRounds: 8));
  }

  static String getErrorMessage(BuildContext context, AppError error) {
    final l10n = AppLocalizations.of(context)!;

    switch (error.key) {
      case ErrorKey.emailAlreadyExists:
        return l10n.emailAlreadyExists;

      case ErrorKey.invalidCredentials:
        return l10n.invalidCredentials;

      case ErrorKey.networkError:
        return l10n.networkError;

      case ErrorKey.serverError:
        throw l10n.serverError;

      case ErrorKey.unknown:
      // 👇 optional fallback for debugging/dev
        return error.rawMessage ?? l10n.genericError;
    }
  }
}
