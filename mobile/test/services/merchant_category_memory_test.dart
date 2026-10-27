import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/domain/services/merchant_category_memory.dart';
import 'package:peggy/domain/models/preference_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('decay clamps future timestamps without boosting evidence', () {
    final now = DateTime.utc(2025, 1, 1);
    expect(
      PreferenceScorer.decayedWeight(4, now.add(const Duration(days: 90)), now),
      4,
    );
    expect(
      PreferenceScorer.decayedWeight(4, now, now.add(const Duration(days: 90))),
      2,
    );
    expect(
      () =>
          PreferenceScorer.score(weights: {'food': -1}, lastUsed: {'food': 1}),
      throwsArgumentError,
    );
  });

  test(
    'corrupt decayed weights report errors; reset preserves setting',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'merchant_category_memory_v1_local',
        '{"shop":{"counts":{"food":3},"categoryLastUsed":{"food":1},'
            '"lastUsed":1,"decayedWeights":{"food":-1}}}',
      );
      final memory = MerchantCategoryMemory();
      await memory.setDecayEnabled(true);
      await expectLater(memory.suggest('shop'), throwsFormatException);
      await memory.reset();
      expect(await memory.suggest('shop'), isNull);
      expect(await memory.isDecayEnabled(), isTrue);
    },
  );

  Future<String?> learnedValue(
    MerchantCategoryMemory memory,
    String merchant,
  ) async => (await memory.suggest(merchant))?.valueId;

  test(
    'learns most frequent category and resolves ties by latest correction',
    () async {
      final memory = MerchantCategoryMemory(userScope: 'user-a');
      await memory.recordOverride(
        merchant: 'Indomaret',
        categoryId: 'shopping',
      );
      await memory.recordOverride(merchant: 'INDOMARET', categoryId: 'food');
      expect(await learnedValue(memory, 'Indomaret'), 'food');

      await memory.recordOverride(
        merchant: 'indomaret',
        categoryId: 'shopping',
      );
      expect(await learnedValue(memory, 'Indomaret'), 'shopping');
    },
  );

  test('persists per user and keeps merchant data separated', () async {
    final userA = MerchantCategoryMemory(userScope: 'user-a');
    await userA.recordOverride(merchant: 'Indomaret', categoryId: 'shopping');

    final reloadedUserA = MerchantCategoryMemory(userScope: 'user-a');
    final userB = MerchantCategoryMemory(userScope: 'user-b');
    expect(await learnedValue(reloadedUserA, 'indomaret'), 'shopping');
    expect(await userB.preferredCategoryFor('indomaret'), isNull);
  });

  test('forget persists and invalidates already-used instances', () async {
    final first = MerchantCategoryMemory(userScope: 'user-a');
    final second = MerchantCategoryMemory(userScope: 'user-a');
    await first.recordOverride(merchant: 'Indomaret', categoryId: 'shopping');
    await first.recordOverride(merchant: 'Other shop', categoryId: 'food');
    expect(await learnedValue(second, 'Indomaret'), 'shopping');
    await first.forgetMerchant('  INDOMARET! ');
    expect(await second.preferredCategoryFor('Indomaret'), isNull);
    expect(await learnedValue(second, 'Other shop'), 'food');
  });

  test(
    'reset clears only current profile and never financial records',
    () async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('transaction_fixture', 'unchanged');
      final userA = MerchantCategoryMemory(userScope: 'user-a');
      final userB = MerchantCategoryMemory(userScope: 'user-b');
      final anonymous = MerchantCategoryMemory();
      for (final memory in [userA, userB, anonymous]) {
        await memory.recordOverride(merchant: 'Indomaret', categoryId: 'food');
      }
      await userA.reset();
      expect(await userA.preferredCategoryFor('Indomaret'), isNull);
      expect(await learnedValue(userB, 'Indomaret'), 'food');
      expect(await learnedValue(anonymous, 'Indomaret'), 'food');
      expect(preferences.getString('transaction_fixture'), 'unchanged');
    },
  );

  test('corrupt memory reports error and reset allows recovery', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'merchant_category_memory_v1_user-a',
      '{broken',
    );
    final memory = MerchantCategoryMemory(userScope: 'user-a');
    await expectLater(
      memory.preferredCategoryFor('Indomaret'),
      throwsFormatException,
    );
    await memory.reset();
    await memory.recordOverride(merchant: 'Indomaret', categoryId: 'shopping');
    expect(await learnedValue(memory, 'Indomaret'), 'shopping');
  });

  test(
    'unknown merchant has no guess and empty corrections are rejected',
    () async {
      final memory = MerchantCategoryMemory();
      expect(await memory.preferredCategoryFor('Unknown'), isNull);
      await expectLater(
        memory.recordOverride(merchant: '', categoryId: 'food'),
        throwsArgumentError,
      );
      await expectLater(
        memory.recordOverride(merchant: 'Indomaret', categoryId: ''),
        throwsArgumentError,
      );
    },
  );

  test('account A to B to A recalls only each account evidence', () async {
    await MerchantCategoryMemory(
      userScope: 'a',
    ).recordOverride(merchant: 'Indomaret', categoryId: 'food');
    await MerchantCategoryMemory(
      userScope: 'b',
    ).recordOverride(merchant: 'Indomaret', categoryId: 'shopping');
    for (final scope in ['a', 'b', 'a']) {
      expect(
        await learnedValue(
          MerchantCategoryMemory(userScope: scope),
          'Indomaret',
        ),
        scope == 'a' ? 'food' : 'shopping',
      );
    }
  });

  test('confidence abstains for sparse or conflicting evidence', () async {
    final memory = MerchantCategoryMemory();
    await memory.recordFeedback(scopeKey: 'Indomaret', valueId: 'shopping');
    expect(await memory.preferredCategoryFor('Indomaret'), isNull);
    for (var i = 0; i < 2; i++) {
      await memory.recordFeedback(scopeKey: 'Indomaret', valueId: 'shopping');
    }
    expect(await memory.preferredCategoryFor('Indomaret'), 'shopping');
    final unavailable = await memory.suggest(
      'Indomaret',
      eligibleValues: {'food'},
    );
    expect(unavailable!.valueId, 'shopping');
    expect(unavailable.isEligible, isFalse);
    for (var i = 0; i < 2; i++) {
      await memory.recordFeedback(scopeKey: 'Indomaret', valueId: 'food');
    }
    expect(await memory.preferredCategoryFor('Indomaret'), isNull);
    final suggestion = await memory.suggest('Indomaret');
    expect(suggestion!.weightedShare, closeTo(0.6, 1e-9));
    expect(suggestion.isEligible, isFalse);
    expect(
      (await memory.suggest('Indomaret', eligibleValues: {'food'}))!.isEligible,
      isFalse,
    );
  });

  test('scorer checks exact evidence, share and lead boundaries', () {
    PreferenceSuggestion? score(double first, double second) =>
        PreferenceScorer.score(
          weights: {'a': first, 'b': second},
          lastUsed: {'a': 1, 'b': 2},
        );
    expect(score(2.1, 0.9)!.isEligible, isTrue);
    expect(score(2.099, 0.901)!.isEligible, isFalse);
    expect(score(2.0, 0)!.isEligible, isFalse);
    // A 70% winner always has >=40-point lead; retain a separate lead guard
    // for future policy changes and multi-candidate scoring.
    expect(score(1.5, 1.5)!.lead, 0);
    expect(PreferenceScorer.score(weights: {}, lastUsed: {}), isNull);
  });

  test(
    'optional 90-day decay ages evidence and preserves raw frequency',
    () async {
      var now = DateTime.utc(2025, 1, 1);
      final memory = MerchantCategoryMemory(clock: () => now);
      for (var i = 0; i < 8; i++) {
        await memory.recordFeedback(scopeKey: 'Indomaret', valueId: 'food');
      }
      now = now.add(const Duration(days: 360));
      for (var i = 0; i < 4; i++) {
        await memory.recordFeedback(scopeKey: 'Indomaret', valueId: 'shopping');
      }
      expect(await memory.isDecayEnabled(), isFalse);
      expect(await memory.preferredCategoryFor('Indomaret'), isNull);
      expect((await memory.suggest('Indomaret'))!.valueId, 'food');
      await memory.setDecayEnabled(true);
      final suggestion = await memory.suggest('Indomaret');
      expect(suggestion!.valueId, 'shopping');
      expect(suggestion.effectiveEvidence, closeTo(4.5, 0.00001));
      expect(suggestion.isEligible, isTrue);
      final reloaded = MerchantCategoryMemory(clock: () => now);
      expect(await reloaded.isDecayEnabled(), isTrue);
      expect(await reloaded.preferredCategoryFor('Indomaret'), 'shopping');
      expect(
        await MerchantCategoryMemory(userScope: 'other').isDecayEnabled(),
        isFalse,
      );
      now = now.add(const Duration(days: 90));
      expect(
        (await memory.suggest('Indomaret'))!.effectiveEvidence,
        closeTo(2.25, 0.00001),
      );
      expect(await memory.preferredCategoryFor('Indomaret'), isNull);
      await memory.setDecayEnabled(false);
      expect((await memory.suggest('Indomaret'))!.effectiveEvidence, 12);
    },
  );

  test('legacy aggregates migrate without fabricating events', () async {
    final now = DateTime.utc(2025, 1, 1);
    final timestamp = now.millisecondsSinceEpoch;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'merchant_category_memory_v1_local',
      '{"indomaret":{"counts":{"food":6},'
          '"categoryLastUsed":{"food":$timestamp},"lastUsed":$timestamp}}',
    );
    final memory = MerchantCategoryMemory(clock: () => now);
    await memory.setDecayEnabled(true);
    expect(await memory.preferredCategoryFor('Indomaret'), 'food');
    await memory.recordFeedback(scopeKey: 'Indomaret', valueId: 'food');
    final reloaded = MerchantCategoryMemory(
      clock: () => now.add(const Duration(days: 90)),
    );
    expect(
      (await reloaded.suggest('Indomaret'))!.effectiveEvidence,
      closeTo(3.5, 0.00001),
    );
  });

  test(
    'shared interface supports feedback, suggestion, forget and reset',
    () async {
      final PreferenceMemory memory = MerchantCategoryMemory();
      for (var i = 0; i < 3; i++) {
        await memory.recordFeedback(scopeKey: 'shop', valueId: 'custom-id');
      }
      expect((await memory.suggest('shop'))!.isEligible, isTrue);
      await memory.forget('shop');
      expect(await memory.suggest('shop'), isNull);
      await memory.reset();
    },
  );
}
