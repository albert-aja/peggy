import 'package:flutter/material.dart';
import 'package:peggy/core/utils/currency_amount_helper.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';

/// Instant chip bar: All / Cash Only / Bank Accounts Only / E-Wallets Only.
/// A null [selected] means "All".
/// Optionally displays live counts and net totals per pocket type.
class PocketTypeFilterBar extends StatelessWidget {
  final PocketType? selected;
  final ValueChanged<PocketType?> onChanged;
  final EdgeInsetsGeometry padding;
  final Map<PocketType?, (int count, double netAmount)>? stats;
  final String currencyCode;

  const PocketTypeFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    this.stats,
    this.currencyCode = 'IDR',
  });

  static const _options = <(PocketType?, IconData)>[
    (null, Icons.account_balance_wallet_outlined),
    (PocketType.cash, Icons.payments_outlined),
    (PocketType.bank, Icons.account_balance),
    (PocketType.ewallet, Icons.smartphone),
  ];

  String _getBaseLabel(PocketType? type, AppLocalizations? l10n) {
    if (type == null) return l10n?.filterAll ?? 'All';
    switch (type) {
      case PocketType.cash:
        return l10n?.filterPocketCashOnly ?? 'Cash Only';
      case PocketType.bank:
        return l10n?.filterPocketBankOnly ?? 'Bank Accounts Only';
      case PocketType.ewallet:
        return l10n?.filterPocketEwalletOnly ?? 'E-Wallets Only';
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    final l10n = AppLocalizations.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (final (type, icon) in _options)
            Builder(
              builder: (ctx) {
                final baseLabel = _getBaseLabel(type, l10n);
                String displayLabel = baseLabel;
                if (stats != null && stats!.containsKey(type)) {
                  final stat = stats![type]!;
                  final count = stat.$1;
                  final net = stat.$2;
                  final formattedNet = net < 0
                      ? '-${CurrencyAmountHelper.formatAmount(net.abs(), currencyCode, compact: true)}'
                      : CurrencyAmountHelper.formatAmount(net, currencyCode, compact: true);
                  displayLabel = '$baseLabel · $count · $formattedNet';
                }

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: ValueKey('pocket_type_chip_${type?.name ?? 'all'}'),
                    avatar: Icon(
                      icon,
                      size: 15,
                      color: selected == type ? Colors.white : Colors.grey[700],
                    ),
                    label: Text(
                      displayLabel,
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
                );
              },
            ),
        ],
      ),
    );
  }
}
