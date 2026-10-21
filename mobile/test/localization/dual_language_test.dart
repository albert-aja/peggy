import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/gen_l10n/app_localizations_en.dart';
import 'package:peggy/gen_l10n/app_localizations_id.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage.setMockInitialValues({});

  group('Dual Language Support Tests (English & Bahasa Indonesia)', () {
    late AppLocalizations en;
    late AppLocalizations id;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      en = AppLocalizationsEn();
      id = AppLocalizationsId();
    });

    test('Supported locales include English and Indonesian', () {
      const supported = AppLocalizations.supportedLocales;
      expect(supported, contains(const Locale('en')));
      expect(supported, contains(const Locale('id')));
    });

    test('Navigation tab translations exist in both languages', () {
      expect(en.homeNav, 'Home');
      expect(id.homeNav, 'Beranda');

      expect(en.pocketNav, 'Pocket');
      expect(id.pocketNav, 'Dompet');

      expect(en.calendarNav, 'Calendar');
      expect(id.calendarNav, 'Kalender');

      expect(en.insightsNav, 'Insights');
      expect(id.insightsNav, 'Wawasan');
    });

    test('Auth and quick login translations exist in both languages', () {
      expect(en.welcomeBack, 'Welcome back');
      expect(id.welcomeBack, 'Selamat datang kembali');

      expect(en.biometricLogin, 'Biometric Login');
      expect(id.biometricLogin, 'Masuk dengan Biometrik');

      expect(en.pinLogin, 'PIN Login');
      expect(id.pinLogin, 'Masuk dengan PIN');

      expect(en.passwordLogin, 'Password Login');
      expect(id.passwordLogin, 'Masuk dengan Kata Sandi');

      expect(en.useDifferentAccount, 'Use different account');
      expect(id.useDifferentAccount, 'Gunakan akun lain');

      expect(en.setupPinTitle, 'Setup PIN');
      expect(id.setupPinTitle, 'Atur PIN');

      expect(en.skip, 'Skip');
      expect(id.skip, 'Lewati');

      expect(en.setPin, 'Set PIN');
      expect(id.setPin, 'Atur PIN');
    });

    test('Settings options translations exist in both languages', () {
      expect(en.appearance, 'Appearance');
      expect(id.appearance, 'Tampilan');

      expect(en.darkMode, 'Dark Mode');
      expect(id.darkMode, 'Mode Gelap');

      expect(en.language, 'Language');
      expect(id.language, 'Bahasa');

      expect(en.languageEnglish, 'English');
      expect(id.languageEnglish, 'English');

      expect(en.languageIndonesian, 'Bahasa Indonesia');
      expect(id.languageIndonesian, 'Bahasa Indonesia');

      expect(en.accountSection, 'Account');
      expect(id.accountSection, 'Akun');

      expect(en.signOut, 'Sign Out');
      expect(id.signOut, 'Keluar');
    });

    test('Category localized names resolve properly in both languages', () {
      final investmentCat = Category(
        id: 'investment',
        icon: Icons.trending_up,
        color: Colors.teal,
        type: 'income',
      );
      expect(investmentCat.getName(en), 'Investment');
      expect(investmentCat.getName(id), 'Investasi');

      final foodCat = Category(
        id: 'food',
        icon: Icons.restaurant,
        color: Colors.orange,
        type: 'expense',
      );
      expect(foodCat.getName(en), 'Food');
      expect(foodCat.getName(id), 'Makanan');

      final transportCat = Category(
        id: 'transport',
        icon: Icons.directions_car,
        color: Colors.blue,
        type: 'expense',
      );
      expect(transportCat.getName(en), 'Transport');
      expect(transportCat.getName(id), 'Transportasi');
    });

    test('ThemeProvider locale switching updates correctly', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final provider = ThemeProvider();
      await provider.setLocale('id');
      expect(provider.locale, 'id');

      await provider.setLocale('en');
      expect(provider.locale, 'en');
    });
  });
}
