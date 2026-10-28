import 'package:flutter/material.dart';

/// Supported deep link destinations in Peggy
enum DeepLinkType {
  qrisPay,
  createTransaction,
  viewTransaction,
  viewPocket,
  referral,
  viewGoal,
  insights,
  support,
  currency,
  notifications,
  calendar,
  settings,
  aquascape,
  search,
  playground,
  billSplit,
  featureCenter,
  news,
  learning,
  unknown,
}

/// Strongly-typed deep link intent payload
class DeepLinkAction {
  final DeepLinkType type;
  final String rawUri;
  final String host;
  final String path;
  final Map<String, String> params;
  final DateTime timestamp;

  DeepLinkAction({
    required this.type,
    required this.rawUri,
    required this.host,
    required this.path,
    this.params = const {},
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  // Convenience accessors
  String? get qris => params['qris'];
  double? get amount => double.tryParse(params['amount'] ?? '');
  String? get referralCode => params['ref'] ?? params['code'];
  String? get id => params['id'];
  String? get category => params['category'];
  String? get transactionType => params['type'];
  String? get notes => params['notes'];
  int? get pocketId => int.tryParse(params['pocketId'] ?? '');
  String? get fromCurrency => params['from'];
  String? get toCurrency => params['to'];
  String? get searchQuery => params['q'] ?? params['query'];
  String? get ticketId => params['ticketId'];
  String? get goalTab => params['tab'];

  /// Parse any Uri or raw string (e.g. "peggy://pay?qris=..." or "https://peggy.app/join?ref=...")
  static DeepLinkAction parse(dynamic input) {
    if (input == null) {
      return DeepLinkAction(
        type: DeepLinkType.unknown,
        rawUri: '',
        host: '',
        path: '',
      );
    }

    final String raw = input.toString().trim();
    if (raw.isEmpty) {
      return DeepLinkAction(
        type: DeepLinkType.unknown,
        rawUri: raw,
        host: '',
        path: '',
      );
    }

    Uri? uri;
    try {
      uri = Uri.parse(raw);
    } catch (_) {
      return DeepLinkAction(
        type: DeepLinkType.unknown,
        rawUri: raw,
        host: '',
        path: '',
      );
    }

    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    final path = uri.path.trim();
    final queryParams = Map<String, String>.from(uri.queryParameters);

    // Normalize path tokens
    // e.g. "peggy://pay" -> host="pay", path=""
    // e.g. "peggy://tx/123" -> host="tx", path="/123"
    // e.g. "https://peggy.app/pay" -> host="peggy.app", path="/pay"
    final isCustomScheme = (scheme == 'peggy');
    final isUniversalLink = (scheme == 'http' || scheme == 'https') &&
        (host == 'peggy.app' || host == 'peggy.finance' || host == 'www.peggy.app');

    // Extract root segment and sub-segments
    String target = '';
    List<String> segments = [];

    if (isCustomScheme) {
      target = host.isNotEmpty ? host : (uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '');
      segments = uri.pathSegments;
    } else if (isUniversalLink) {
      if (uri.pathSegments.isNotEmpty) {
        target = uri.pathSegments.first.toLowerCase();
        segments = uri.pathSegments.sublist(1);
      }
    } else {
      // Fallback: check if path contains known targets
      final clean = uri.path.replaceAll(RegExp(r'^/+'), '');
      final parts = clean.split('/');
      if (parts.isNotEmpty) {
        target = parts.first.toLowerCase();
        segments = parts.sublist(1);
      }
    }

    // Resolve target and path parameters
    DeepLinkType type = DeepLinkType.unknown;

    switch (target) {
      case 'pay':
      case 'qris':
        type = DeepLinkType.qrisPay;
        break;

      case 'tx':
      case 'transaction':
      case 'transactions':
        if (segments.isNotEmpty && segments.first == 'create') {
          type = DeepLinkType.createTransaction;
        } else if (segments.isNotEmpty) {
          type = DeepLinkType.viewTransaction;
          queryParams['id'] = segments.first;
        } else if (queryParams.containsKey('id')) {
          type = DeepLinkType.viewTransaction;
        } else if (queryParams.containsKey('amount') || queryParams.containsKey('type')) {
          type = DeepLinkType.createTransaction;
        } else {
          type = DeepLinkType.createTransaction;
        }
        break;

      case 'add':
        type = DeepLinkType.createTransaction;
        break;

      case 'pocket':
      case 'pockets':
        type = DeepLinkType.viewPocket;
        if (segments.isNotEmpty) {
          queryParams['id'] = segments.first;
        }
        break;

      case 'join':
      case 'invite':
      case 'referral':
      case 'referrals':
        type = DeepLinkType.referral;
        if (segments.isNotEmpty) {
          queryParams['code'] = segments.first;
        }
        break;

      case 'goal':
      case 'goals':
        type = DeepLinkType.viewGoal;
        if (segments.isNotEmpty) {
          queryParams['id'] = segments.first;
        }
        break;

      case 'insights':
      case 'analytics':
        type = DeepLinkType.insights;
        break;

      case 'support':
      case 'help':
      case 'ticket':
        type = DeepLinkType.support;
        if (segments.isNotEmpty) {
          queryParams['ticketId'] = segments.first;
        }
        break;

      case 'currency':
      case 'fx':
      case 'exchange':
        type = DeepLinkType.currency;
        break;

      case 'notifications':
      case 'alerts':
        type = DeepLinkType.notifications;
        break;

      case 'calendar':
      case 'schedule':
        type = DeepLinkType.calendar;
        break;

      case 'settings':
      case 'profile':
        type = DeepLinkType.settings;
        break;

      case 'aquascape':
      case 'aquarium':
        type = DeepLinkType.aquascape;
        break;

      case 'feature-center':
      case 'feature_center':
      case 'features':
      case 'modules':
        type = DeepLinkType.featureCenter;
        break;

      case 'news':
      case 'economy-news':
        type = DeepLinkType.news;
        break;

      case 'learning':
      case 'education':
        type = DeepLinkType.learning;
        break;

      case 'search':
        type = DeepLinkType.search;
        break;

      case 'playground':
      case 'deeplink':
        type = DeepLinkType.playground;
        break;

      case 'billsplit':
      case 'bill-split':
      case 'split-bill':
      case 'split':
        type = DeepLinkType.billSplit;
        break;

      default:
        type = DeepLinkType.unknown;
    }

    return DeepLinkAction(
      type: type,
      rawUri: raw,
      host: host,
      path: path,
      params: queryParams,
    );
  }

  /// Factory helper to build canonical deep links
  static DeepLinkAction create({
    required DeepLinkType type,
    Map<String, String>? params,
  }) {
    final cleanParams = params ?? <String, String>{};
    String host = '';
    String path = '';

    switch (type) {
      case DeepLinkType.qrisPay:
        host = 'pay';
        break;
      case DeepLinkType.createTransaction:
        host = 'tx';
        path = '/create';
        break;
      case DeepLinkType.viewTransaction:
        host = 'tx';
        if (cleanParams.containsKey('id')) {
          path = '/${cleanParams['id']}';
        }
        break;
      case DeepLinkType.viewPocket:
        host = 'pocket';
        if (cleanParams.containsKey('id')) {
          path = '/${cleanParams['id']}';
        }
        break;
      case DeepLinkType.referral:
        host = 'referral';
        break;
      case DeepLinkType.viewGoal:
        host = 'goals';
        if (cleanParams.containsKey('id')) {
          path = '/${cleanParams['id']}';
        }
        break;
      case DeepLinkType.insights:
        host = 'insights';
        break;
      case DeepLinkType.support:
        host = 'support';
        break;
      case DeepLinkType.currency:
        host = 'currency';
        break;
      case DeepLinkType.notifications:
        host = 'notifications';
        break;
      case DeepLinkType.calendar:
        host = 'calendar';
        break;
      case DeepLinkType.settings:
        host = 'settings';
        break;
      case DeepLinkType.aquascape:
        host = 'aquascape';
        break;
      case DeepLinkType.search:
        host = 'search';
        break;
      case DeepLinkType.playground:
        host = 'playground';
        break;
      case DeepLinkType.billSplit:
        host = 'bill-split';
        break;
      case DeepLinkType.featureCenter:
        host = 'feature-center';
        break;
      case DeepLinkType.news:
        host = 'news';
        break;
      case DeepLinkType.learning:
        host = 'learning';
        break;
      case DeepLinkType.unknown:
        host = 'home';
        break;
    }

    final query = cleanParams.isNotEmpty
        ? '?${Uri(queryParameters: cleanParams).query}'
        : '';
    final raw = 'peggy://$host$path$query';

    return DeepLinkAction(
      type: type,
      rawUri: raw,
      host: host,
      path: path,
      params: cleanParams,
    );
  }

  /// Format as custom scheme: peggy://...
  String toCustomSchemeUri() {
    String h = host;
    String p = path;
    if (h.isEmpty || h == 'peggy.app' || h == 'peggy.finance') {
      switch (type) {
        case DeepLinkType.qrisPay:
          h = 'pay';
          p = '';
          break;
        case DeepLinkType.createTransaction:
          h = 'tx';
          p = '/create';
          break;
        case DeepLinkType.viewTransaction:
          h = 'tx';
          p = id != null ? '/$id' : '';
          break;
        case DeepLinkType.viewPocket:
          h = 'pocket';
          p = id != null ? '/$id' : '';
          break;
        case DeepLinkType.referral:
          h = 'referral';
          p = '';
          break;
        case DeepLinkType.viewGoal:
          h = 'goals';
          p = id != null ? '/$id' : '';
          break;
        case DeepLinkType.insights:
          h = 'insights';
          p = '';
          break;
        case DeepLinkType.support:
          h = 'support';
          p = '';
          break;
        case DeepLinkType.currency:
          h = 'currency';
          p = '';
          break;
        case DeepLinkType.notifications:
          h = 'notifications';
          p = '';
          break;
        case DeepLinkType.calendar:
          h = 'calendar';
          p = '';
          break;
        case DeepLinkType.settings:
          h = 'settings';
          p = '';
          break;
        case DeepLinkType.aquascape:
          h = 'aquascape';
          p = '';
          break;
        case DeepLinkType.search:
          h = 'search';
          p = '';
          break;
        case DeepLinkType.playground:
          h = 'playground';
          p = '';
          break;
        case DeepLinkType.billSplit:
          h = 'bill-split';
          p = '';
          break;
        case DeepLinkType.featureCenter:
          h = 'feature-center';
          p = '';
          break;
        case DeepLinkType.news:
          h = 'news';
          p = '';
          break;
        case DeepLinkType.learning:
          h = 'learning';
          p = '';
          break;
        case DeepLinkType.unknown:
          h = 'home';
          p = '';
          break;
      }
    }

    final queryStr = params.isNotEmpty
        ? '?${Uri(queryParameters: params).query}'
        : '';
    return 'peggy://$h$p$queryStr';
  }

  /// Format as Universal Link: https://peggy.app/...
  String toUniversalLink() {
    String subpath = '';
    switch (type) {
      case DeepLinkType.qrisPay:
        subpath = '/pay';
        break;
      case DeepLinkType.createTransaction:
        subpath = '/tx/create';
        break;
      case DeepLinkType.viewTransaction:
        subpath = id != null ? '/tx/$id' : '/tx';
        break;
      case DeepLinkType.viewPocket:
        subpath = id != null ? '/pocket/$id' : '/pocket';
        break;
      case DeepLinkType.referral:
        subpath = '/join';
        break;
      case DeepLinkType.viewGoal:
        subpath = id != null ? '/goals/$id' : '/goals';
        break;
      case DeepLinkType.insights:
        subpath = '/insights';
        break;
      case DeepLinkType.support:
        subpath = '/support';
        break;
      case DeepLinkType.currency:
        subpath = '/currency';
        break;
      case DeepLinkType.notifications:
        subpath = '/notifications';
        break;
      case DeepLinkType.calendar:
        subpath = '/calendar';
        break;
      case DeepLinkType.settings:
        subpath = '/settings';
        break;
      case DeepLinkType.aquascape:
        subpath = '/aquascape';
        break;
      case DeepLinkType.search:
        subpath = '/search';
        break;
      case DeepLinkType.playground:
        subpath = '/playground';
        break;
      case DeepLinkType.billSplit:
        subpath = '/bill-split';
        break;
      case DeepLinkType.featureCenter:
        subpath = '/features';
        break;
      case DeepLinkType.news:
        subpath = '/news';
        break;
      case DeepLinkType.learning:
        subpath = '/learning';
        break;
      case DeepLinkType.unknown:
        subpath = '/home';
        break;
    }

    final queryStr = params.isNotEmpty
        ? '?${Uri(queryParameters: params).query}'
        : '';
    return 'https://peggy.app$subpath$queryStr';
  }

  String get destinationTitle {
    switch (type) {
      case DeepLinkType.qrisPay:
        return 'QRIS Bank Handoff';
      case DeepLinkType.createTransaction:
        return 'Create Transaction';
      case DeepLinkType.viewTransaction:
        return 'Transaction Detail';
      case DeepLinkType.viewPocket:
        return 'Pocket Details';
      case DeepLinkType.referral:
        return 'Referral & Rewards';
      case DeepLinkType.viewGoal:
        return 'Budgets & Goals';
      case DeepLinkType.insights:
        return 'Financial Insights';
      case DeepLinkType.support:
        return 'Support Helpdesk';
      case DeepLinkType.currency:
        return 'Currency Exchange';
      case DeepLinkType.notifications:
        return 'Notifications';
      case DeepLinkType.calendar:
        return 'Financial Calendar';
      case DeepLinkType.settings:
        return 'Settings & Security';
      case DeepLinkType.aquascape:
        return 'Aquascape Aquarium';
      case DeepLinkType.search:
        return 'Advanced Search';
      case DeepLinkType.playground:
        return 'Deep Link Laboratory';
      case DeepLinkType.billSplit:
        return 'Multi-Payer Bill Splitter';
      case DeepLinkType.featureCenter:
        return 'Feature Center';
      case DeepLinkType.news:
        return 'Financial News';
      case DeepLinkType.learning:
        return 'Financial Education';
      case DeepLinkType.unknown:
        return 'Unknown Destination';
    }
  }

  IconData get destinationIcon {
    switch (type) {
      case DeepLinkType.qrisPay:
        return Icons.qr_code_scanner;
      case DeepLinkType.createTransaction:
        return Icons.add_circle_outline;
      case DeepLinkType.viewTransaction:
        return Icons.receipt_long;
      case DeepLinkType.viewPocket:
        return Icons.account_balance_wallet_outlined;
      case DeepLinkType.referral:
        return Icons.card_giftcard_rounded;
      case DeepLinkType.viewGoal:
        return Icons.flag_outlined;
      case DeepLinkType.insights:
        return Icons.insights;
      case DeepLinkType.support:
        return Icons.support_agent;
      case DeepLinkType.currency:
        return Icons.currency_exchange;
      case DeepLinkType.notifications:
        return Icons.notifications_none;
      case DeepLinkType.calendar:
        return Icons.calendar_month;
      case DeepLinkType.settings:
        return Icons.settings_outlined;
      case DeepLinkType.aquascape:
        return Icons.water_drop;
      case DeepLinkType.search:
        return Icons.search;
      case DeepLinkType.playground:
        return Icons.hub_outlined;
      case DeepLinkType.billSplit:
        return Icons.receipt_long_outlined;
      case DeepLinkType.featureCenter:
        return Icons.extension;
      case DeepLinkType.news:
        return Icons.newspaper;
      case DeepLinkType.learning:
        return Icons.school;
      case DeepLinkType.unknown:
        return Icons.help_outline;
    }
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'rawUri': rawUri,
        'host': host,
        'path': path,
        'params': params,
        'timestamp': timestamp.toIso8601String(),
      };
}
