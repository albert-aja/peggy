import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/main.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async => null,
    );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await AppDatabase().initInMemory();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString: 'SUPABASE_URL=https://placeholder.supabase.co\nSUPABASE_ANON_KEY=placeholder-anon-key-placeholder-anon-key\nAPI_BASE_URL=http://localhost:8080\n',
    );
    try {
      await Supabase.initialize(
        url: 'https://placeholder.supabase.co',
        anonKey: 'placeholder-anon-key-placeholder-anon-key',
      );
    } catch (_) {}
  });

  tearDownAll(() async {
    await AppDatabase().close();
  });

  testWidgets('App smoke test - mounts successfully', (WidgetTester tester) async {
    final themeProvider = ThemeProvider();
    await tester.pumpWidget(MyApp(themeProvider: themeProvider));
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
