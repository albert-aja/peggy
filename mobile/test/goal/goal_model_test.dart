import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/models/goal.dart';

void main() {
  group('Goal Model Tests', () {
    test('Goal serializes and deserializes correctly', () {
      final now = DateTime(2026, 10, 18, 12, 0);
      final targetDate = DateTime(2026, 12, 25);
      final goal = Goal(
        id: 'g-101',
        userId: 'user-abc',
        title: 'Sony WH-1000XM5',
        description: 'Noise cancelling headphones for deep work',
        targetAmount: 4500000.0,
        allocatedAmount: 1500000.0,
        productUrl: 'https://www.tokopedia.com/sony/wh-1000xm5-anc',
        priority: GoalPriority.high,
        status: GoalStatus.inProgress,
        pocketId: 'pocket-1',
        currency: 'IDR',
        category: 'electronics',
        targetDate: targetDate,
        createdAt: now,
        updatedAt: now,
      );

      final json = goal.toJson();
      expect(json['id'], 'g-101');
      expect(json['user_id'], 'user-abc');
      expect(json['title'], 'Sony WH-1000XM5');
      expect(json['target_amount'], 4500000.0);
      expect(json['allocated_amount'], 1500000.0);
      expect(json['product_url'], 'https://www.tokopedia.com/sony/wh-1000xm5-anc');
      expect(json['priority'], 'high');
      expect(json['status'], 'in_progress');

      final fromJson = Goal.fromJson(json);
      expect(fromJson.id, goal.id);
      expect(fromJson.title, goal.title);
      expect(fromJson.targetAmount, goal.targetAmount);
      expect(fromJson.allocatedAmount, goal.allocatedAmount);
      expect(fromJson.productUrl, goal.productUrl);
      expect(fromJson.priority, GoalPriority.high);
      expect(fromJson.status, GoalStatus.inProgress);

      final map = goal.toMap();
      final fromMap = Goal.fromMap(map);
      expect(fromMap.id, goal.id);
      expect(fromMap.title, goal.title);
      expect(fromMap.targetAmount, goal.targetAmount);
    });

    test('Clean product domain extracts host correctly without scraping', () {
      final item1 = Goal(
        id: 'g-1',
        userId: 'u-1',
        title: 'Keyboard',
        productUrl: 'https://www.tokopedia.com/official/keychron-q1',
      );
      expect(item1.cleanProductDomain, 'tokopedia.com');

      final item2 = Goal(
        id: 'g-2',
        userId: 'u-1',
        title: 'Monitor',
        productUrl: 'https://shopee.co.id/product/12345/67890',
      );
      expect(item2.cleanProductDomain, 'shopee.co.id');

      final item3 = Goal(
        id: 'g-3',
        userId: 'u-1',
        title: 'Book',
        productUrl: 'https://amazon.com/dp/B08KTZ8249',
      );
      expect(item3.cleanProductDomain, 'amazon.com');

      final item4 = Goal(
        id: 'g-4',
        userId: 'u-1',
        title: 'Offline Item',
        productUrl: null,
      );
      expect(item4.cleanProductDomain, isNull);
      expect(item4.hasProductLink, isFalse);
    });

    test('Financial progress metrics and remaining calculations', () {
      final goal = Goal(
        id: 'g-progress',
        userId: 'u-1',
        title: 'iPad Pro',
        targetAmount: 16000000.0,
        allocatedAmount: 4000000.0,
      );

      expect(goal.progressRatio, 0.25);
      expect(goal.percentage, 25);
      expect(goal.remainingAmount, 12000000.0);
      expect(goal.isFullyFunded, isFalse);
      expect(goal.formattedTarget('Rp'), contains('16,000,000'));
      expect(goal.formattedAllocated('Rp'), contains('4,000,000'));
      expect(goal.formattedRemaining('Rp'), contains('12,000,000'));

      // Test fully funded
      final funded = goal.copyWith(allocatedAmount: 16000000.0);
      expect(funded.progressRatio, 1.0);
      expect(funded.percentage, 100);
      expect(funded.remainingAmount, 0.0);
      expect(funded.isFullyFunded, isTrue);
    });

    test('GoalPriority and GoalStatus enum parsing and fallbacks', () {
      expect(GoalPriority.fromString('high'), GoalPriority.high);
      expect(GoalPriority.fromString('urgent'), GoalPriority.urgent);
      expect(GoalPriority.fromString('low'), GoalPriority.low);
      expect(GoalPriority.fromString('unknown'), GoalPriority.medium);

      expect(GoalStatus.fromString('wishlist'), GoalStatus.wishlist);
      expect(GoalStatus.fromString('in_progress'), GoalStatus.inProgress);
      expect(GoalStatus.fromString('reached'), GoalStatus.reached);
      expect(GoalStatus.fromString('purchased'), GoalStatus.purchased);
      expect(GoalStatus.fromString('abandoned'), GoalStatus.abandoned);
      expect(GoalStatus.fromString('other'), GoalStatus.wishlist);
    });
  });
}
