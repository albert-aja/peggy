import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/ewallet_deep_link_service.dart';
import 'package:peggy/presentation/widgets/ewallet_pay_sheet.dart';

class _Harness {
  final Set<String> installedSchemes;
  final bool storeWorks;
  final launched = <Uri>[];
  final copied = <String>[];

  _Harness({this.installedSchemes = const {}, this.storeWorks = true});

  EWalletDeepLinkService get service => EWalletDeepLinkService(
        canLaunch: (uri) async => installedSchemes.contains(uri.scheme),
        launch: (uri) async {
          if (uri.scheme == 'https' && !storeWorks) return false;
          launched.add(uri);
          return true;
        },
        copy: (text) async => copied.add(text),
      );
}

void main() {
  group('phone / VPA parsing', () {
    test('normalizes Indonesian phone formats to 08…', () {
      expect(EWalletDeepLinkService.normalizePhone('+62 812-3456-7890'), '081234567890');
      expect(EWalletDeepLinkService.normalizePhone('6281234567890'), '081234567890');
      expect(EWalletDeepLinkService.normalizePhone('081234567890'), '081234567890');
      expect(EWalletDeepLinkService.normalizePhone('81234567890'), '081234567890');
    });

    test('rejects invalid phones', () {
      expect(EWalletDeepLinkService.normalizePhone(null), isNull);
      expect(EWalletDeepLinkService.normalizePhone(''), isNull);
      expect(EWalletDeepLinkService.normalizePhone('12345'), isNull);
      expect(EWalletDeepLinkService.normalizePhone('0212345678'), isNull);
      expect(EWalletDeepLinkService.normalizePhone('08123456789012345'), isNull);
    });

    test('parseRecipient distinguishes VPA from phone', () {
      expect(EWalletDeepLinkService.parseRecipient('budi@oyi').vpa, 'budi@oyi');
      expect(EWalletDeepLinkService.parseRecipient('budi@oyi').phone, isNull);
      expect(EWalletDeepLinkService.parseRecipient('+6281234567890').phone, '081234567890');
      expect(EWalletDeepLinkService.parseRecipient('not valid').phone, isNull);
      expect(EWalletDeepLinkService.parseRecipient('   ').phone, isNull);
    });

    test('toInternational drops the leading zero', () {
      expect(EWalletDeepLinkService.toInternational('081234567890'), '6281234567890');
    });
  });

  group('buildTransferUri', () {
    final gopay = EWalletDeepLinkService.providers[EWalletProvider.gopay]!;

    test('carries phone and whole-rupiah nominal', () {
      final uri = EWalletDeepLinkService.buildTransferUri(
        gopay,
        amount: 125000.4,
        recipient: '+62 812 3456 7890',
        note: 'Bill split',
      )!;
      expect(uri.scheme, 'gojek');
      expect(uri.queryParameters['phone'], '081234567890');
      expect(uri.queryParameters['amount'], '125000');
      expect(uri.queryParameters['note'], 'Bill split');
    });

    test('drops blank note instead of sending an empty value', () {
      final uri = EWalletDeepLinkService.buildTransferUri(gopay, amount: 5000, recipient: '081234567890')!;
      expect(uri.queryParameters.containsKey('note'), isFalse);
    });

    test('returns null without a usable phone (VPA unsupported by phone templates)', () {
      expect(EWalletDeepLinkService.buildTransferUri(gopay, amount: 5000, recipient: null), isNull);
      expect(EWalletDeepLinkService.buildTransferUri(gopay, amount: 5000, recipient: 'bad'), isNull);
      expect(EWalletDeepLinkService.buildTransferUri(gopay, amount: 5000, recipient: 'budi@oyi'), isNull);
    });

    test('every provider builds a link with its own scheme', () {
      const expected = {
        EWalletProvider.gopay: 'gojek',
        EWalletProvider.ovo: 'ovo',
        EWalletProvider.dana: 'dana',
        EWalletProvider.shopeepay: 'shopeeid',
      };
      for (final p in EWalletProvider.values) {
        final uri = EWalletDeepLinkService.buildTransferUri(
          EWalletDeepLinkService.providers[p]!,
          amount: 10000,
          recipient: '081234567890',
        );
        expect(uri?.scheme, expected[p], reason: p.name);
        expect(uri?.queryParameters['amount'], '10000');
      }
    });
  });

  group('dispatch', () {
    test('installed app + phone -> direct link, phone copied', () async {
      final h = _Harness(installedSchemes: {'ovo'});
      final r = await h.service.dispatch(EWalletProvider.ovo, amount: 75000, recipient: '081234567890');
      expect(r.mode, EWalletDispatchMode.direct);
      expect(r.uri!.queryParameters['amount'], '75000');
      expect(h.copied, ['081234567890']);
      expect(h.launched.single, r.uri);
    });

    test('no recipient -> app home only, nominal copied', () async {
      final h = _Harness(installedSchemes: {'dana'});
      final r = await h.service.dispatch(EWalletProvider.dana, amount: 75000);
      expect(r.mode, EWalletDispatchMode.appOnly);
      expect(r.uri.toString(), 'dana://');
      expect(h.copied, ['75000']);
    });

    test('app not installed -> store page', () async {
      final h = _Harness();
      final r = await h.service.dispatch(EWalletProvider.shopeepay, amount: 1000, recipient: '081234567890');
      expect(r.mode, EWalletDispatchMode.store);
      expect(r.uri!.host, 'play.google.com');
      expect(r.uri!.queryParameters['id'], 'com.shopee.id');
    });

    test('nothing launchable -> failed but still copies', () async {
      final h = _Harness(storeWorks: false);
      final r = await h.service.dispatch(EWalletProvider.gopay, amount: 1000, recipient: '081234567890');
      expect(r.mode, EWalletDispatchMode.failed);
      expect(r.launched, isFalse);
      expect(h.copied, ['081234567890']);
    });

    test('launcher exceptions are swallowed and fall through', () async {
      final service = EWalletDeepLinkService(
        canLaunch: (_) async => throw Exception('boom'),
        launch: (_) async => throw Exception('boom'),
        copy: (_) async => throw Exception('clipboard'),
      );
      final r = await service.dispatch(EWalletProvider.gopay, amount: 1000, recipient: '081234567890');
      expect(r.mode, EWalletDispatchMode.failed);
    });
  });

  group('EWalletPaySheet', () {
    Future<void> openSheet(WidgetTester tester, _Harness h, {String? recipient}) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => EWalletPaySheet.show(
                context,
                amount: 50000,
                payeeName: 'Budi',
                initialRecipient: recipient,
                service: h.service,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('lists 4 wallets and dispatches with the entered phone', (tester) async {
      final h = _Harness(installedSchemes: {'gojek'});
      await openSheet(tester, h, recipient: '081234567890');

      for (final p in EWalletProvider.values) {
        expect(find.byKey(ValueKey('ewallet_${p.name}')), findsOneWidget);
      }
      expect(find.textContaining('Direct transfer'), findsNWidgets(4));

      await tester.tap(find.byKey(const ValueKey('ewallet_gopay')));
      await tester.pumpAndSettle();

      expect(h.launched.single.scheme, 'gojek');
      expect(h.launched.single.queryParameters['phone'], '081234567890');
      expect(h.launched.single.queryParameters['amount'], '50000');
      expect(find.byType(EWalletPaySheet), findsNothing);
    });

    testWidgets('invalid recipient shows error and offers app-only launch', (tester) async {
      final h = _Harness();
      await openSheet(tester, h);

      await tester.enterText(find.byKey(const ValueKey('ewallet_recipient_field')), '123');
      await tester.pump();

      expect(find.textContaining('valid Indonesian phone'), findsOneWidget);
      expect(find.text('Open app only'), findsNWidgets(4));
    });
  });
}
