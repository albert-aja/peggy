/// Supabase configuration
///
/// Values may be provided at build/runtime via Dart defines:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// This keeps keys out of source. Defaults are retained for local convenience
/// but you should rotate the exposed anon key and use defines in CI/CD.
library;

import 'package:flutter_dotenv/flutter_dotenv.dart';

String getSupabaseUrl() {
  if (dotenv.isInitialized) {
    return dotenv.env['SUPABASE_URL'] ??
        const String.fromEnvironment(
          'SUPABASE_URL',
          defaultValue: 'https://bhdefishdgnflmumrbzr.supabase.co',
        );
  }
  return const String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://bhdefishdgnflmumrbzr.supabase.co',
  );
}

String getSupabaseAnonKey() {
  if (dotenv.isInitialized) {
    return dotenv.env['SUPABASE_ANON_KEY'] ??
        const String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
  }
  return const String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
}

String getApiBaseUrl() {
  if (dotenv.isInitialized) {
    return dotenv.env['API_BASE_URL'] ??
        const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'http://localhost:8080',
        );
  }
  return const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );
}

/// Example local run using `.env` (create `mobile/.env` from `.env.example`):
/// SUPABASE_URL=https://your.supabase.co
/// SUPABASE_ANON_KEY=eyJ...
/// API_BASE_URL=http://localhost:8080
///
/// Or provide via Dart defines as a fallback:
/// flutter run --dart-define=SUPABASE_URL=https://your.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
