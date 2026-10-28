import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:peggy/domain/services/peep_shield_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final s = PeepShieldService();
  final t0 = DateTime(2026, 1, 1);

  setUp(() {
    s.isHiddenNotifier.value = false;
    s.debugConfigure(enabled: false, shake: true, faceDown: true);
  });

  test('disabled by default does nothing', () {
    s.debugFeed(30, 0, 0, t0);
    s.debugFeed(30, 0, 0, t0.add(const Duration(milliseconds: 300)));
    expect(s.isHidden, isFalse);
  });

  test('two jolts trigger hide when enabled', () {
    s.debugConfigure(enabled: true);
    s.debugFeed(30, 0, 0, t0);
    expect(s.isHidden, isFalse);
    s.debugFeed(-30, 0, 0, t0.add(const Duration(milliseconds: 300)));
    expect(s.isHidden, isTrue);
  });

  test('face-down held triggers hide, face-up does not', () {
    s.debugConfigure(enabled: true, shake: false);
    s.debugFeed(0, 0, -9.8, t0);
    expect(s.isHidden, isFalse);
    s.debugFeed(0, 0, -9.8, t0.add(const Duration(milliseconds: 800)));
    expect(s.isHidden, isTrue);
    s.reveal();
    s.debugFeed(0, 0, 9.8, t0.add(const Duration(seconds: 2)));
    expect(s.isHidden, isFalse);
  });

  test('sub-toggle off ignores gesture', () {
    s.debugConfigure(enabled: true, shake: false, faceDown: false);
    s.debugFeed(30, 0, 0, t0);
    s.debugFeed(30, 0, 0, t0.add(const Duration(milliseconds: 300)));
    expect(s.isHidden, isFalse);
  });
  test('hidden state censors amounts as ***, reveal restores them', () {
    s.debugConfigure(enabled: true);
    final f = NumberFormat('#,###');
    expect(PeepMask.fmt(f, 1500000), '1,500,000');
    s.hide();
    expect(PeepMask.fmt(f, 1500000), '***');
    expect(PeepMask.text('Rp 50.000 left'), 'Rp *** left');
    s.reveal();
    expect(PeepMask.fmt(f, 1500000), '1,500,000');
  });

  test('shake toggles; lifting a face-down phone reveals', () {
    s.debugConfigure(enabled: true);
    s.debugFeed(30, 0, 0, t0);
    s.debugFeed(-30, 0, 0, t0.add(const Duration(milliseconds: 300)));
    expect(s.isHidden, isTrue);
    s.debugFeed(30, 0, 0, t0.add(const Duration(seconds: 5)));
    s.debugFeed(-30, 0, 0, t0.add(const Duration(milliseconds: 5300)));
    expect(s.isHidden, isFalse);

    s.debugConfigure(shake: false);
    s.debugFeed(0, 0, -9.8, t0.add(const Duration(seconds: 10)));
    s.debugFeed(0, 0, -9.8, t0.add(const Duration(milliseconds: 10800)));
    expect(s.isHidden, isTrue);
    s.debugFeed(0, 0, 9.8, t0.add(const Duration(seconds: 12)));
    expect(s.isHidden, isFalse);
  });
}
