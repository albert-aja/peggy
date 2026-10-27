import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

enum EWalletProvider { gopay, ovo, dana, shopeepay }

/// How the dispatcher ended up opening (or failing to open) the wallet.
enum EWalletDispatchMode {
  /// Transfer deep link carrying recipient + nominal was launched.
  direct,

  /// Wallet was opened on its home screen; user continues manually.
  appOnly,

  /// Wallet not installed; Play Store / App Store page opened.
  store,

  /// Nothing could be launched.
  failed,
}

/// Static description of a wallet: URI templates and store fallbacks.
///
/// Placeholders: `{phone}` local format (0812...), `{phone62}` international
/// without plus (62812...), `{vpa}`, `{amount}` whole rupiah, `{note}`.
///
/// None of these wallets publish an official peer-transfer deep link spec, so
/// [transferTemplates] are best-effort and tried in order. If the wallet ignores
/// the parameters, [EWalletDeepLinkService.dispatch] still copies the recipient
/// to the clipboard so the user can paste it. Keep templates here so they can be
/// corrected without touching dispatch logic.
class EWalletProviderInfo {
  final EWalletProvider provider;
  final String displayName;
  final String androidPackage;
  final String appScheme;
  final List<String> transferTemplates;
  final String playStoreUrl;

  const EWalletProviderInfo({
    required this.provider,
    required this.displayName,
    required this.androidPackage,
    required this.appScheme,
    required this.transferTemplates,
    required this.playStoreUrl,
  });
}

class EWalletDispatchResult {
  final EWalletDispatchMode mode;
  final Uri? uri;

  /// Text placed on the clipboard (recipient identifier, else the nominal).
  final String clipboardText;

  const EWalletDispatchResult({
    required this.mode,
    required this.uri,
    required this.clipboardText,
  });

  bool get launched => mode != EWalletDispatchMode.failed;
}

typedef EWalletCanLaunch = Future<bool> Function(Uri uri);
typedef EWalletLaunch = Future<bool> Function(Uri uri);
typedef EWalletCopy = Future<void> Function(String text);

/// Opens GoPay / OVO / DANA / ShopeePay straight into a transfer to a peer,
/// carrying the recipient (phone or VPA) and exact settlement nominal.
class EWalletDeepLinkService {
  final EWalletCanLaunch _canLaunch;
  final EWalletLaunch _launch;
  final EWalletCopy _copy;

  EWalletDeepLinkService({
    EWalletCanLaunch? canLaunch,
    EWalletLaunch? launch,
    EWalletCopy? copy,
  })  : _canLaunch = canLaunch ?? canLaunchUrl,
        _launch = launch ?? ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication)),
        _copy = copy ?? ((text) => Clipboard.setData(ClipboardData(text: text)));

  static const Map<EWalletProvider, EWalletProviderInfo> providers = {
    EWalletProvider.gopay: EWalletProviderInfo(
      provider: EWalletProvider.gopay,
      displayName: 'GoPay',
      androidPackage: 'com.gojek.app',
      appScheme: 'gojek://',
      transferTemplates: [
        'gojek://gopay/transfer?phone={phone}&amount={amount}&note={note}',
      ],
      playStoreUrl: 'https://play.google.com/store/apps/details?id=com.gojek.app',
    ),
    EWalletProvider.ovo: EWalletProviderInfo(
      provider: EWalletProvider.ovo,
      displayName: 'OVO',
      androidPackage: 'ovo.id',
      appScheme: 'ovo://',
      transferTemplates: [
        'ovo://transfer?phone={phone}&amount={amount}&note={note}',
      ],
      playStoreUrl: 'https://play.google.com/store/apps/details?id=ovo.id',
    ),
    EWalletProvider.dana: EWalletProviderInfo(
      provider: EWalletProvider.dana,
      displayName: 'DANA',
      androidPackage: 'id.dana',
      appScheme: 'dana://',
      transferTemplates: [
        'dana://sendmoney?phone={phone}&amount={amount}&note={note}',
      ],
      playStoreUrl: 'https://play.google.com/store/apps/details?id=id.dana',
    ),
    EWalletProvider.shopeepay: EWalletProviderInfo(
      provider: EWalletProvider.shopeepay,
      displayName: 'ShopeePay',
      androidPackage: 'com.shopee.id',
      appScheme: 'shopeeid://',
      transferTemplates: [
        'shopeeid://shopeepay/transfer?phone={phone}&amount={amount}&note={note}',
      ],
      playStoreUrl: 'https://play.google.com/store/apps/details?id=com.shopee.id',
    ),
  };

  static final RegExp _vpaPattern = RegExp(r'^[A-Za-z0-9._\-]{2,}@[A-Za-z0-9._\-]{2,}$');

  /// Normalizes an Indonesian mobile number to local `08xxxxxxxxxx` form.
  /// Accepts `+62`, `62`, `0` and bare `8` prefixes. Returns null if invalid.
  static String? normalizePhone(String? raw) {
    if (raw == null) return null;
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('62')) {
      digits = '0${digits.substring(2)}';
    } else if (digits.startsWith('8')) {
      digits = '0$digits';
    }
    if (!digits.startsWith('08')) return null;
    if (digits.length < 9 || digits.length > 14) return null;
    return digits;
  }

  static bool isValidVpa(String? raw) => raw != null && _vpaPattern.hasMatch(raw.trim());

  /// International form without `+`, e.g. `0812...` -> `62812...`.
  static String toInternational(String localPhone) => '62${localPhone.substring(1)}';

  /// Resolves what [recipient] (phone or VPA, possibly blank) represents.
  static ({String? phone, String? vpa}) parseRecipient(String? recipient) {
    final trimmed = recipient?.trim() ?? '';
    if (trimmed.isEmpty) return (phone: null, vpa: null);
    if (isValidVpa(trimmed)) return (phone: null, vpa: trimmed);
    return (phone: normalizePhone(trimmed), vpa: null);
  }

  /// Fills a template. Unknown/blank recipient fields drop their query pair so a
  /// half-filled link never carries empty values.
  static Uri? buildTransferUri(
    EWalletProviderInfo info, {
    required double amount,
    String? recipient,
    String? note,
  }) {
    final target = parseRecipient(recipient);
    if (target.phone == null && target.vpa == null) return null;
    final values = <String, String>{
      'phone': target.phone ?? '',
      'phone62': target.phone == null ? '' : toInternational(target.phone!),
      'vpa': target.vpa ?? '',
      'amount': amount.round().toString(),
      'note': note ?? '',
    };

    for (final template in info.transferTemplates) {
      final uri = _fill(template, values);
      if (uri != null) return uri;
    }
    return null;
  }

  static Uri? _fill(String template, Map<String, String> values) {
    final queryStart = template.indexOf('?');
    final base = queryStart == -1 ? template : template.substring(0, queryStart);
    final query = queryStart == -1 ? '' : template.substring(queryStart + 1);

    final params = <String, String>{};
    for (final pair in query.split('&')) {
      if (pair.isEmpty) continue;
      final eq = pair.indexOf('=');
      final key = eq == -1 ? pair : pair.substring(0, eq);
      final placeholder = eq == -1 ? '' : pair.substring(eq + 1);
      final name = placeholder.replaceAll(RegExp(r'[{}]'), '');
      final value = values[name] ?? placeholder;
      if (value.isEmpty) {
        // The recipient identifier or amount is required for a meaningful link.
        if (name == 'phone' || name == 'phone62' || name == 'vpa' || name == 'amount') return null;
        continue;
      }
      params[key] = value;
    }

    final baseUri = Uri.parse(base);
    return baseUri.replace(queryParameters: params.isEmpty ? null : params);
  }

  /// Opens [provider] for settling [amount] to [recipient].
  ///
  /// Order: transfer deep link -> app home -> store page. The recipient (or the
  /// nominal when there is none) is always copied to the clipboard first so the
  /// user can paste it if the wallet ignores the link parameters.
  Future<EWalletDispatchResult> dispatch(
    EWalletProvider provider, {
    required double amount,
    String? recipient,
    String? note,
  }) async {
    final info = providers[provider]!;
    final target = parseRecipient(recipient);
    final clipboardText = target.phone ?? target.vpa ?? amount.round().toString();

    try {
      await _copy(clipboardText);
    } catch (_) {
      // Clipboard is a convenience; dispatch continues without it.
    }

    final direct = buildTransferUri(info, amount: amount, recipient: recipient, note: note);
    if (direct != null && await _tryLaunch(direct)) {
      return EWalletDispatchResult(mode: EWalletDispatchMode.direct, uri: direct, clipboardText: clipboardText);
    }

    final home = Uri.parse(info.appScheme);
    if (await _tryLaunch(home)) {
      return EWalletDispatchResult(mode: EWalletDispatchMode.appOnly, uri: home, clipboardText: clipboardText);
    }

    final store = Uri.parse(info.playStoreUrl);
    if (await _tryLaunch(store, check: false)) {
      return EWalletDispatchResult(mode: EWalletDispatchMode.store, uri: store, clipboardText: clipboardText);
    }

    return EWalletDispatchResult(mode: EWalletDispatchMode.failed, uri: null, clipboardText: clipboardText);
  }

  Future<bool> _tryLaunch(Uri uri, {bool check = true}) async {
    try {
      if (check && !await _canLaunch(uri)) return false;
      return await _launch(uri);
    } catch (_) {
      return false;
    }
  }
}
