import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/bank_launcher_service.dart';

void main() {
  group('BankLauncherService', () {
    final service = BankLauncherService();

    test('Provides curated Indonesian banking and e-wallet registry', () {
      expect(BankLauncherService.registeredApps.containsKey('inst_bca'), isTrue);
      expect(BankLauncherService.registeredApps.containsKey('inst_mandiri'), isTrue);
      expect(BankLauncherService.registeredApps.containsKey('inst_bri'), isTrue);
      expect(BankLauncherService.registeredApps.containsKey('inst_bni'), isTrue);
      expect(BankLauncherService.registeredApps.containsKey('inst_bsi'), isTrue);
      expect(BankLauncherService.registeredApps.containsKey('inst_gopay'), isTrue);
      expect(BankLauncherService.registeredApps.containsKey('inst_ovo'), isTrue);
      expect(BankLauncherService.registeredApps.containsKey('inst_dana'), isTrue);
      expect(BankLauncherService.registeredApps.containsKey('inst_shopee'), isTrue);
    });

    test('Finds bank app by exact institutionId with or without prefix', () {
      final bcaApp = service.getAppForInstitution('inst_bca');
      expect(bcaApp, isNotNull);
      expect(bcaApp!.shortName, 'BCA');
      expect(bcaApp.androidPackage, 'id.co.bca.mobile.banking');

      final mandiriApp = service.getAppForInstitution('mandiri');
      expect(mandiriApp, isNotNull);
      expect(mandiriApp!.shortName, 'Mandiri');
      expect(mandiriApp.androidPackage, 'id.co.bankmandiri.livin');
    });

    test('Fuzzy matches bank app by keyword or pocket name', () {
      final gopayApp = service.findAppByKeyword('My GoPay Wallet');
      expect(gopayApp, isNotNull);
      expect(gopayApp!.shortName, 'GoPay');

      final bniApp = service.findAppByKeyword('Tabungan BNI Bisnis');
      expect(bniApp, isNotNull);
      expect(bniApp!.shortName, 'BNI');
    });

    test('Generates correct Play Store URL', () {
      final briApp = service.getAppForInstitution('inst_bri');
      expect(briApp, isNotNull);
      expect(briApp!.playStoreUrl, 'https://play.google.com/store/apps/details?id=id.co.bri.brimo');
    });
  });
}
