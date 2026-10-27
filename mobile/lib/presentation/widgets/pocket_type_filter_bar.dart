import 'package:flutter/material.dart';
import 'package:peggy/data/models/pocket.dart';

/// Instant chip bar: All / Cash Only / Bank Accounts Only / E-Wallets Only.
/// A null [selected] means "All".
class PocketTypeFilterBar extends StatelessWidget {
  final PocketType? selected;
  final ValueChanged<PocketType?> onChanged;
  final EdgeInsetsGeometry padding;

  const PocketTypeFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
  });

  static const _options = <(PocketType?, String, IconData)>[
    (null, 'All', Icons.account_balance_wallet_outlined),
    (PocketType.cash, 'Cash Only', Icons.payments_outlined),
    (PocketType.bank, 'Bank Accounts Only', Icons.account_balance),
    (PocketType.ewallet, 'E-Wallets Only', Icons.smartphone),
  ];

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (final (type, label, icon) in _options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: ValueKey('pocket_type_chip_${type?.name ?? 'all'}'),
                avatar: Icon(
                  icon,
                  size: 15,
                  color: selected == type ? Colors.white : Colors.grey[700],
                ),
                label: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: selected == type ? Colors.white : Colors.grey[700],
                    fontWeight: selected == type ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                selected: selected == type,
                showCheckmark: false,
                selectedColor: primary,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onChanged(type),
              ),
            ),
        ],
      ),
    );
  }
}
