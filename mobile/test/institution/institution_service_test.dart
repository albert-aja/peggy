import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/institution_service.dart';
import 'package:peggy/presentation/widgets/institution_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late InstitutionService institutionService;

  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://localhost:8080\n');
  });

  setUp(() {
    institutionService = InstitutionService();
  });

  group('Institution System Tests', () {
    test('Country-based prioritization places ID institutions at top for ID country code', () {
      final idInstitutions = institutionService.getPrioritizedInstitutions(countryCode: 'ID');

      // Cash should always be first
      expect(idInstitutions.first.name, 'Cash');

      // Indonesian banks & e-wallets should come before US/foreign institutions
      final bcaIndex = idInstitutions.indexWhere((i) => i.name.contains('BCA'));
      final gopayIndex = idInstitutions.indexWhere((i) => i.name.contains('GoPay'));
      final chaseIndex = idInstitutions.indexWhere((i) => i.name.contains('Chase'));

      expect(bcaIndex, isNonNegative);
      expect(gopayIndex, isNonNegative);
      expect(chaseIndex, isNonNegative);

      expect(bcaIndex < chaseIndex, isTrue);
      expect(gopayIndex < chaseIndex, isTrue);
    });

    test('Country-based prioritization places US institutions at top for US country code', () {
      final usInstitutions = institutionService.getPrioritizedInstitutions(countryCode: 'US');

      expect(usInstitutions.first.name, 'Cash');
      final chaseIndex = usInstitutions.indexWhere((i) => i.name.contains('Chase'));
      final bcaIndex = usInstitutions.indexWhere((i) => i.name.contains('BCA'));

      expect(chaseIndex < bcaIndex, isTrue);
    });

    test('Filters institutions correctly by type', () {
      final banks = institutionService.getInstitutionsByType('bank');
      expect(banks.every((i) => i.type == 'bank' || i.type == 'other'), isTrue);

      final ewallets = institutionService.getInstitutionsByType('ewallet');
      expect(ewallets.every((i) => i.type == 'ewallet' || i.type == 'other'), isTrue);
    });

    test('Finds institution by name or code and provides brand colors/monogram', () {
      final bca = institutionService.findByName('Bank Central Asia (BCA)');
      expect(bca, isNotNull);
      expect(bca!.monogram, 'BCA');
      expect(bca.brandColor, const Color(0xFF005BAC));

      final gopay = institutionService.findByName('GoPay');
      expect(gopay, isNotNull);
      expect(gopay!.monogram, 'GPY');
    });

    testWidgets('InstitutionBadge widget renders brand color and label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: InstitutionBadge(
              institutionName: 'Bank Central Asia (BCA)',
              size: 32,
              showLabel: true,
            ),
          ),
        ),
      );

      expect(find.text('BCA'), findsOneWidget);
      expect(find.text('Bank Central Asia (BCA)'), findsOneWidget);
    });
  });
}
