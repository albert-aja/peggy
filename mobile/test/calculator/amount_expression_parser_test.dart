import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/core/utils/amount_expression_parser.dart';

void main() {
  group('AmountExpressionParser Unit Tests', () {
    test('Identifies math expressions vs plain numbers', () {
      expect(AmountExpressionParser.isMathExpression('50000'), isFalse);
      expect(AmountExpressionParser.isMathExpression('50000.5'), isFalse);
      expect(AmountExpressionParser.isMathExpression('50,000'), isFalse);
      expect(AmountExpressionParser.isMathExpression('+50000'), isFalse);
      expect(AmountExpressionParser.isMathExpression('-50000'), isFalse);
      expect(AmountExpressionParser.isMathExpression(''), isFalse);

      expect(AmountExpressionParser.isMathExpression('50000 + 15000 * 2'), isTrue);
      expect(AmountExpressionParser.isMathExpression('50000+15000'), isTrue);
      expect(AmountExpressionParser.isMathExpression('50000 * 2'), isTrue);
      expect(AmountExpressionParser.isMathExpression('50000 / 2'), isTrue);
      expect(AmountExpressionParser.isMathExpression('50000 × 2'), isTrue);
      expect(AmountExpressionParser.isMathExpression('50000 ÷ 2'), isTrue);
      expect(AmountExpressionParser.isMathExpression('(50000 + 10000) * 2'), isTrue);
      expect(AmountExpressionParser.isMathExpression('50000 + 10%'), isTrue);
    });

    test('Evaluates 50000 + 15000 * 2 to 80000 (standard PEMDAS precedence)', () {
      final res = AmountExpressionParser.tryEvaluate('50000 + 15000 * 2');
      expect(res, 80000.0);
    });

    test('Evaluates with parentheses: (50000 + 15000) * 2 to 130000', () {
      final res = AmountExpressionParser.tryEvaluate('(50000 + 15000) * 2');
      expect(res, 130000.0);
    });

    test('Evaluates alternative operators: ×, ÷, x, X, :', () {
      expect(AmountExpressionParser.tryEvaluate('50000 × 2'), 100000.0);
      expect(AmountExpressionParser.tryEvaluate('50000 ÷ 2'), 25000.0);
      expect(AmountExpressionParser.tryEvaluate('50000 x 2'), 100000.0);
      expect(AmountExpressionParser.tryEvaluate('50000 X 3'), 150000.0);
      expect(AmountExpressionParser.tryEvaluate('100000 : 4'), 25000.0);
    });

    test('Handles thousand commas: 50,000 + 15,000 * 2', () {
      final res = AmountExpressionParser.tryEvaluate('50,000 + 15,000 * 2');
      expect(res, 80000.0);
    });

    test('Handles trailing equals: 50000 + 15000 * 2 =', () {
      final res = AmountExpressionParser.tryEvaluate('50000 + 15000 * 2 =');
      expect(res, 80000.0);
    });

    test('Evaluates percentages: addition and deduction', () {
      // 50000 + 10% => 50000 + 5000 = 55000
      expect(AmountExpressionParser.tryEvaluate('50000 + 10%'), 55000.0);

      // 100000 - 20% => 100000 - 20000 = 80000
      expect(AmountExpressionParser.tryEvaluate('100000 - 20%'), 80000.0);

      // 200000 * 15% => 200000 * 0.15 = 30000
      expect(AmountExpressionParser.tryEvaluate('200000 * 15%'), 30000.0);
    });

    test('Evaluates decimals and floating point operations', () {
      expect(AmountExpressionParser.tryEvaluate('10.5 + 20.25'), 30.75);
      expect(AmountExpressionParser.tryEvaluate('100 / 8'), 12.5);
    });

    test('Handles unary minus', () {
      expect(AmountExpressionParser.tryEvaluate('-5000 + 20000'), 15000.0);
      expect(AmountExpressionParser.tryEvaluate('20000 + -5000'), 15000.0);
    });

    test('Detects division by zero safely', () {
      final res = AmountExpressionParser.analyze('50000 / 0');
      expect(res.isValid, isFalse);
      expect(res.errorMessage, 'Cannot divide by zero');
      expect(AmountExpressionParser.tryEvaluate('50000 / 0'), isNull);
    });

    test('Detects incomplete expressions while user is typing', () {
      final res1 = AmountExpressionParser.analyze('50000 + ');
      expect(res1.isValid, isFalse);
      expect(res1.isIncomplete, isTrue);

      final res2 = AmountExpressionParser.analyze('50000 * ');
      expect(res2.isValid, isFalse);
      expect(res2.isIncomplete, isTrue);
    });

    test('Formatters return clean amounts', () {
      expect(AmountExpressionParser.formatAmount(80000, isZeroDecimal: true), '80000');
      expect(AmountExpressionParser.formatAmount(80000.0, isZeroDecimal: false), '80000');
      expect(AmountExpressionParser.formatAmount(80000.5, isZeroDecimal: false), '80000.50');

      expect(
        AmountExpressionParser.formatDisplay(80000, currencySymbol: 'Rp', isZeroDecimal: true),
        'Rp 80.000',
      );
      expect(
        AmountExpressionParser.formatDisplay(80000, currencySymbol: r'$', isZeroDecimal: false),
        r'$ 80.000',
      );
    });
  });
}
