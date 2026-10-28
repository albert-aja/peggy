import 'package:peggy/domain/services/peep_shield_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:peggy/domain/services/ewallet_deep_link_service.dart';

/// Bottom sheet to settle a peer debt by jumping into GoPay / OVO / DANA / ShopeePay
/// with the recipient and exact nominal pre-filled where the wallet supports it.
class EWalletPaySheet extends StatefulWidget {
  final double amount;
  final String payeeName;
  final String? initialRecipient;
  final String? note;
  final EWalletDeepLinkService? service;

  const EWalletPaySheet({
    super.key,
    required this.amount,
    required this.payeeName,
    this.initialRecipient,
    this.note,
    this.service,
  });

  static Future<void> show(
    BuildContext context, {
    required double amount,
    required String payeeName,
    String? initialRecipient,
    String? note,
    EWalletDeepLinkService? service,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => EWalletPaySheet(
        amount: amount,
        payeeName: payeeName,
        initialRecipient: initialRecipient,
        note: note,
        service: service,
      ),
    );
  }

  @override
  State<EWalletPaySheet> createState() => _EWalletPaySheetState();
}

class _EWalletPaySheetState extends State<EWalletPaySheet> {
  late final EWalletDeepLinkService _service;
  late final TextEditingController _recipientController;
  bool _busy = false;

  static const _brandColors = {
    EWalletProvider.gopay: Color(0xFF00AED6),
    EWalletProvider.ovo: Color(0xFF4C2A86),
    EWalletProvider.dana: Color(0xFF118EEA),
    EWalletProvider.shopeepay: Color(0xFFEE4D2D),
  };

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? EWalletDeepLinkService();
    _recipientController = TextEditingController(text: widget.initialRecipient ?? '');
  }

  @override
  void dispose() {
    _recipientController.dispose();
    super.dispose();
  }

  bool get _hasValidRecipient {
    final t = EWalletDeepLinkService.parseRecipient(_recipientController.text);
    return t.phone != null || t.vpa != null;
  }

  bool get _hasPhone => EWalletDeepLinkService.parseRecipient(_recipientController.text).phone != null;

  Future<void> _dispatch(EWalletProvider provider) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final amountLabel = PeepMask.fmt(NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0), widget.amount);

    final result = await _service.dispatch(
      provider,
      amount: widget.amount,
      recipient: _recipientController.text,
      note: widget.note,
    );

    if (!mounted) return;
    navigator.pop();

    final name = EWalletDeepLinkService.providers[provider]!.displayName;
    final String message;
    switch (result.mode) {
      case EWalletDispatchMode.direct:
        message = 'Opening $name for $amountLabel. If the amount is empty, paste the recipient copied to clipboard.';
        break;
      case EWalletDispatchMode.appOnly:
        message = '$name opened. Send $amountLabel to ${result.clipboardText} (copied to clipboard).';
        break;
      case EWalletDispatchMode.store:
        message = '$name is not installed. Opening its store page.';
        break;
      case EWalletDispatchMode.failed:
        message = 'Could not open $name. Details copied: ${result.clipboardText}';
        break;
    }
    messenger.showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 4)));
  }

  @override
  Widget build(BuildContext context) {
    final amountLabel = PeepMask.fmt(NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0), widget.amount);
    final entered = _recipientController.text.trim().isNotEmpty;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Pay with E-Wallet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            'Settle $amountLabel to ${widget.payeeName}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('ewallet_recipient_field'),
            controller: _recipientController,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Recipient phone or VPA',
              hintText: '0812xxxxxxxx or name@bank',
              prefixIcon: const Icon(Icons.person_outline),
              errorText: entered && !_hasValidRecipient ? 'Enter a valid Indonesian phone (08… / +62…) or VPA' : null,
              helperText: entered ? null : 'Needed to pre-fill the transfer. Without it only the app opens.',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 12),
          for (final provider in EWalletProvider.values)
            ListTile(
              key: ValueKey('ewallet_${provider.name}'),
              contentPadding: EdgeInsets.zero,
              enabled: !_busy,
              leading: CircleAvatar(
                backgroundColor: _brandColors[provider]!.withValues(alpha: 0.12),
                child: Text(
                  EWalletDeepLinkService.providers[provider]!.displayName.substring(0, 2),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _brandColors[provider]),
                ),
              ),
              title: Text(
                EWalletDeepLinkService.providers[provider]!.displayName,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                _hasPhone
                    ? 'Direct transfer · $amountLabel'
                    : (_hasValidRecipient ? 'Open app · VPA copied to clipboard' : 'Open app only'),
                style: const TextStyle(fontSize: 11),
              ),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () => _dispatch(provider),
            ),
        ],
      ),
    );
  }
}
