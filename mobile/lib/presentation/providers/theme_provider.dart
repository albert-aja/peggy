import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';

class ThemeProvider extends ChangeNotifier {
  static final ThemeProvider _instance = ThemeProvider._internal();
  late final FlutterSecureStorage _secureStorage;

  bool _isDarkMode = false;
  String _locale = 'en';
  String _currency = 'IDR';

  factory ThemeProvider() {
    return _instance;
  }

  ThemeProvider._internal() {
    _secureStorage = const FlutterSecureStorage();
    _initSettings();
  }

  bool get isDarkMode => _isDarkMode;
  String get locale => _locale;
  String get currency => _currency;

  String get currencySymbol {
    switch (_currency) {
      case 'USD':
        return r'$';
      case 'EUR':
        return '€';
      case 'SGD':
        return 'S\$';
      case 'MYR':
        return 'RM';
      case 'JPY':
        return '¥';
      default:
        return 'Rp';
    }
  }

  void _initSettings() async {
    final savedTheme = await _secureStorage.read(key: 'theme_mode');
    final savedLocale = await _secureStorage.read(key: 'app_locale');
    final savedCurrency = await _secureStorage.read(key: 'app_currency');

    _isDarkMode = savedTheme == 'dark';
    _locale = savedLocale ?? 'en';
    _currency = savedCurrency ?? 'IDR';
    notifyListeners();
  }

  Future<void> loadSettings() async {
    final savedTheme = await _secureStorage.read(key: 'theme_mode');
    final savedLocale = await _secureStorage.read(key: 'app_locale');
    final savedCurrency = await _secureStorage.read(key: 'app_currency');

    _isDarkMode = savedTheme == 'dark';
    _locale = savedLocale ?? 'en';
    _currency = savedCurrency ?? 'IDR';
    notifyListeners();
  }

  Future<void> setCurrency(String currency) async {
    _currency = currency;
    await _secureStorage.write(key: 'app_currency', value: currency);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    await _secureStorage.write(
      key: 'theme_mode',
      value: _isDarkMode ? 'dark' : 'light',
    );
    notifyListeners();
  }

  Future<void> setLocale(String locale) async {
    _locale = locale;
    await _secureStorage.write(key: 'app_locale', value: locale);
    notifyListeners();
  }

  ThemeData getLightTheme() {
    return ThemeData(
      useMaterial3: true,
      textTheme: GoogleFonts.interTextTheme(),
      brightness: Brightness.light,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF0E323B),
        secondary: Color(0xFFE6C07B),
      ),
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0E323B),
        foregroundColor: Colors.white,
      ),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(48, 48)),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }

  ThemeData getDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
      brightness: Brightness.dark,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF0E323B),
        secondary: Color(0xFFE6C07B),
      ),
      scaffoldBackgroundColor: const Color(0xFF1a1a1a),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0E323B),
        foregroundColor: Colors.white,
      ),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(48, 48)),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }

  ThemeData getTheme() {
    return _isDarkMode ? getDarkTheme() : getLightTheme();
  }
}
