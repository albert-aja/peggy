import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:peggy/core/utils/amount_expression_parser.dart';

/// Callback when user applies a calculated value from the preview badge or equals button.
typedef OnAmountCalculated = void Function(double calculatedAmount, String formattedAmount);

/// Live inline calculation preview badge displayed above or below the amount input.
class InlineCalculatorPreviewBadge extends StatelessWidget {
  final AmountCalculationResult calculationResult;
  final String currencySymbol;
  final bool isZeroDecimal;
  final OnAmountCalculated onApply;

  const InlineCalculatorPreviewBadge({
    super.key,
    required this.calculationResult,
    required this.currencySymbol,
    required this.isZeroDecimal,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (!calculationResult.isValid && !calculationResult.isIncomplete && calculationResult.errorMessage == null) {
      return const SizedBox.shrink();
    }

    if (calculationResult.isValid && calculationResult.value != null) {
      final formattedDisplay = AmountExpressionParser.formatDisplay(
        calculationResult.value!,
        currencySymbol: currencySymbol,
        isZeroDecimal: isZeroDecimal,
      );
      final rawFormatted = AmountExpressionParser.formatAmount(
        calculationResult.value!,
        isZeroDecimal: isZeroDecimal,
      );

      final bgColor = isDark
          ? const Color(0xFF132F23)
          : const Color(0xFFE8F5E9);
      final borderColor = isDark
          ? const Color(0xFF2E7D32)
          : const Color(0xFF81C784);
      final textColor = isDark
          ? const Color(0xFF81C784)
          : const Color(0xFF1B5E20);

      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(top: 6, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: borderColor.withValues(alpha: 0.15),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          key: const ValueKey('inline_calc_preview'),
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: textColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(Icons.calculate_rounded, size: 16, color: textColor),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Inline Result',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: textColor.withValues(alpha: 0.8),
                    ),
                  ),
                  Text(
                    '= $formattedDisplay',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              key: const ValueKey('inline_calc_apply_btn'),
              onPressed: () {
                HapticFeedback.lightImpact();
                onApply(calculationResult.value!, rawFormatted);
              },
              icon: const Icon(Icons.check, size: 14),
              label: const Text('Apply', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: textColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                visualDensity: VisualDensity.compact,
                minimumSize: const Size(60, 28),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (calculationResult.errorMessage != null && !calculationResult.isIncomplete) {
      return Container(
        key: const ValueKey('inline_calc_error'),
        margin: const EdgeInsets.only(top: 6, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF331616) : const Color(0xFFFFEBEE),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? Colors.red.shade800 : Colors.red.shade300,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 14, color: isDark ? Colors.red.shade300 : Colors.red.shade700),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                calculationResult.errorMessage!,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.red.shade300 : Colors.red.shade700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (calculationResult.isIncomplete) {
      return Container(
        key: const ValueKey('inline_calc_incomplete'),
        margin: const EdgeInsets.only(top: 6, bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[850] : Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.edit_note, size: 14, color: isDark ? Colors.grey[400] : Colors.grey[600]),
            const SizedBox(width: 6),
            Text(
              'Typing expression...',
              style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// Compact arithmetic operator keyboard row allowing 1-tap math symbol insertion
/// on any mobile device, even with a standard numeric soft keyboard.
class InlineCalculatorOperatorBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onCalculateEquals;
  final VoidCallback? onClear;
  final VoidCallback? onChanged;

  const InlineCalculatorOperatorBar({
    super.key,
    required this.controller,
    required this.onCalculateEquals,
    this.onClear,
    this.onChanged,
  });

  void _insertOperator(String op) {
    HapticFeedback.lightImpact();
    final text = controller.text;
    final selection = controller.selection;

    // Format operator with spaces for readability if not paren
    final toInsert = (op == '(' || op == ')' || op == '%') ? op : ' $op ';

    if (selection.isValid && selection.start >= 0 && selection.end >= 0) {
      final start = selection.start;
      final end = selection.end;
      final newText = text.replaceRange(start, end, toInsert);
      controller.text = newText;
      controller.selection = TextSelection.fromPosition(
        TextPosition(offset: start + toInsert.length),
      );
    } else {
      controller.text = '$text$toInsert';
      controller.selection = TextSelection.fromPosition(
        TextPosition(offset: controller.text.length),
      );
    }
    onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.primaryColor;

    final operators = [
      {'label': '+', 'key': 'calc_op_add', 'op': '+'},
      {'label': '-', 'key': 'calc_op_sub', 'op': '-'},
      {'label': '×', 'key': 'calc_op_mul', 'op': '×'},
      {'label': '÷', 'key': 'calc_op_div', 'op': '÷'},
      {'label': '(', 'key': 'calc_op_paren_open', 'op': '('},
      {'label': ')', 'key': 'calc_op_paren_close', 'op': ')'},
      {'label': '%', 'key': 'calc_op_percent', 'op': '%'},
    ];

    return Container(
      key: const ValueKey('inline_calc_operator_bar'),
      height: 34,
      margin: const EdgeInsets.only(top: 4, bottom: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
          // Clear Button
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ActionChip(
              key: const ValueKey('calc_op_clear'),
              label: const Text('C'),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              visualDensity: VisualDensity.compact,
              backgroundColor: isDark ? const Color(0xFF3B2020) : Colors.red.shade50,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.redAccent : Colors.red.shade700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: isDark ? Colors.red.shade800 : Colors.red.shade300,
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                if (onClear != null) {
                  onClear!();
                } else {
                  controller.clear();
                  onChanged?.call();
                }
              },
            ),
          ),

          // Math Operator Chips
          ...operators.map((item) {
            return Padding(
              padding: const EdgeInsets.only(right: 4),
              child: ActionChip(
                key: ValueKey<String>(item['key']!),
                label: Text(item['label']!),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                visualDensity: VisualDensity.compact,
                backgroundColor: isDark ? Colors.grey[850] : Colors.grey[100],
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.tealAccent : primary,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                  ),
                ),
                onPressed: () => _insertOperator(item['op']!),
              ),
            );
          }),

          // Equals Button (Calculates inline)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ActionChip(
              key: const ValueKey('calc_op_equals'),
              label: const Text('='),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              visualDensity: VisualDensity.compact,
              backgroundColor: isDark ? const Color(0xFF132F23) : Colors.green.shade50,
              labelStyle: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.greenAccent : Colors.green.shade800,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: isDark ? Colors.green.shade800 : Colors.green.shade400,
                ),
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                onCalculateEquals();
              },
            ),
          ),
        ],
      ),
    ),
  );
}
}
