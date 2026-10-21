import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_error.dart';

class ErrorMapper {
  static AppError map(Object error) {
    // 🔐 Auth errors
    if (error is AuthException) {
      final msg = error.message.toLowerCase();

      if (msg.contains('already registered')) {
        return const EmailAlreadyExistsError();
      }

      if (msg.contains('invalid login credentials')) {
        return const InvalidCredentialsError();
      }

      return UnknownError(rawMessage: error.message);
    }

    // 🗄️ Postgrest (DB)
    if (error is PostgrestException) {
      return UnknownError(rawMessage: error.message);
    }

    // 🌐 Network (very important)
    if (error is SocketException) {
      return const NetworkError();
    }

    // fallback
    return const UnknownError();
  }
}