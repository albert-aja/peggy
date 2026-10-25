import 'dart:convert';
import 'package:intl/intl.dart';

/// Supported widget quick action shortcuts
enum WidgetQuickActionType {
  expense,
  income,
  qris,
  transfer,
}

/// Represents an individual shortcut button displayed on home screen widgets
class WidgetQuickAction {
  final WidgetQuickActionType type;
  final String label;
  final String deepLinkUri;
  final int iconCodePoint;
  final int colorHex;

  const WidgetQuickAction({
    required this.type,
    required this.label,
    required this.deepLinkUri,
    required this.iconCodePoint,
    required this.colorHex,
  });

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'label': label,
        'deepLinkUri': deepLinkUri,
        'iconCodePoint': iconCodePoint,
        'colorHex': colorHex,
      };

  factory WidgetQuickAction.fromJson(Map<String, dynamic> json) {
    return WidgetQuickAction(
      type: WidgetQuickActionType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => WidgetQuickActionType.expense,
      ),
      label: json['label'] as String? ?? 'Action',
      deepLinkUri: json['deepLinkUri'] as String? ?? 'peggy://home',
      iconCodePoint: json['iconCodePoint'] as int? ?? 0xe000,
      colorHex: json['colorHex'] as int? ?? 0xFF10B981,
    );
  }

  static List<WidgetQuickAction> get defaultActions => const [
        WidgetQuickAction(
          type: WidgetQuickActionType.expense,
          label: '+ Expense',
          deepLinkUri: 'peggy://transaction/new?type=expense',
          iconCodePoint: 0xe5db, // remove_circle_outline
          colorHex: 0xFFEF4444, // Red
        ),
        WidgetQuickAction(
          type: WidgetQuickActionType.income,
          label: '+ Income',
          deepLinkUri: 'peggy://transaction/new?type=income',
          iconCodePoint: 0xe047, // add_circle_outline
          colorHex: 0xFF10B981, // Emerald
        ),
        WidgetQuickAction(
          type: WidgetQuickActionType.qris,
          label: 'Scan QRIS',
          deepLinkUri: 'peggy://pay',
          iconCodePoint: 0xe4f7, // qr_code_scanner
          colorHex: 0xFF3B82F6, // Blue
        ),
      ];
}

/// Visual theme presets for the home screen widget
enum WidgetThemeStyle {
  darkEmerald,
  midnightNavy,
  obsidianBlack,
  royalAmethyst,
}

extension WidgetThemeStyleExtension on WidgetThemeStyle {
  String get displayName {
    switch (this) {
      case WidgetThemeStyle.darkEmerald:
        return 'Emerald Forest';
      case WidgetThemeStyle.midnightNavy:
        return 'Midnight Navy';
      case WidgetThemeStyle.obsidianBlack:
        return 'Obsidian OLED';
      case WidgetThemeStyle.royalAmethyst:
        return 'Royal Amethyst';
    }
  }

  int get backgroundGradientStart {
    switch (this) {
      case WidgetThemeStyle.darkEmerald:
        return 0xFF064E3B;
      case WidgetThemeStyle.midnightNavy:
        return 0xFF0F172A;
      case WidgetThemeStyle.obsidianBlack:
        return 0xFF121212;
      case WidgetThemeStyle.royalAmethyst:
        return 0xFF2E1065;
    }
  }

  int get backgroundGradientEnd {
    switch (this) {
      case WidgetThemeStyle.darkEmerald:
        return 0xFF022C22;
      case WidgetThemeStyle.midnightNavy:
        return 0xFF020617;
      case WidgetThemeStyle.obsidianBlack:
        return 0xFF000000;
      case WidgetThemeStyle.royalAmethyst:
        return 0xFF0F0728;
    }
  }

  int get accentColor {
    switch (this) {
      case WidgetThemeStyle.darkEmerald:
        return 0xFF10B981;
      case WidgetThemeStyle.midnightNavy:
        return 0xFF38BDF8;
      case WidgetThemeStyle.obsidianBlack:
        return 0xFF22C55E;
      case WidgetThemeStyle.royalAmethyst:
        return 0xFFA855F7;
    }
  }
}

/// Size variant for home screen widget previews
enum WidgetLayoutSize {
  small2x1,
  medium4x2,
  bar4x1,
}

extension WidgetLayoutSizeExtension on WidgetLayoutSize {
  String get label {
    switch (this) {
      case WidgetLayoutSize.small2x1:
        return 'Compact (2x1)';
      case WidgetLayoutSize.medium4x2:
        return 'Full Financial Card (4x2)';
      case WidgetLayoutSize.bar4x1:
        return 'Quick-Action Bar (4x1)';
    }
  }

  String get description {
    switch (this) {
      case WidgetLayoutSize.small2x1:
        return 'Shows glanceable net balance and privacy toggle';
      case WidgetLayoutSize.medium4x2:
        return 'Glanceable balance, safe-to-spend, today\'s spend, and quick shortcuts';
      case WidgetLayoutSize.bar4x1:
        return 'Minimalist action bar with 1-tap +Expense, +Income, and QRIS Scan';
    }
  }
}

/// Persistent user configuration for Home Screen Widgets
class HomeWidgetConfiguration {
  final String? pocketFilterId;
  final String pocketFilterName;
  final bool isPrivacyMaskDefault;
  final WidgetThemeStyle themeStyle;
  final bool showSafeToSpend;
  final bool showTodayExpense;
  final WidgetLayoutSize layoutSize;
  final List<double> quickPresetAmounts;

  const HomeWidgetConfiguration({
    this.pocketFilterId,
    this.pocketFilterName = 'All Pockets',
    this.isPrivacyMaskDefault = false,
    this.themeStyle = WidgetThemeStyle.darkEmerald,
    this.showSafeToSpend = true,
    this.showTodayExpense = true,
    this.layoutSize = WidgetLayoutSize.medium4x2,
    this.quickPresetAmounts = const [20000, 50000, 100000],
  });

  HomeWidgetConfiguration copyWith({
    String? pocketFilterId,
    String? pocketFilterName,
    bool? isPrivacyMaskDefault,
    WidgetThemeStyle? themeStyle,
    bool? showSafeToSpend,
    bool? showTodayExpense,
    WidgetLayoutSize? layoutSize,
    List<double>? quickPresetAmounts,
  }) {
    return HomeWidgetConfiguration(
      pocketFilterId: pocketFilterId ?? this.pocketFilterId,
      pocketFilterName: pocketFilterName ?? this.pocketFilterName,
      isPrivacyMaskDefault: isPrivacyMaskDefault ?? this.isPrivacyMaskDefault,
      themeStyle: themeStyle ?? this.themeStyle,
      showSafeToSpend: showSafeToSpend ?? this.showSafeToSpend,
      showTodayExpense: showTodayExpense ?? this.showTodayExpense,
      layoutSize: layoutSize ?? this.layoutSize,
      quickPresetAmounts: quickPresetAmounts ?? this.quickPresetAmounts,
    );
  }

  Map<String, dynamic> toJson() => {
        'pocketFilterId': pocketFilterId,
        'pocketFilterName': pocketFilterName,
        'isPrivacyMaskDefault': isPrivacyMaskDefault,
        'themeStyle': themeStyle.name,
        'showSafeToSpend': showSafeToSpend,
        'showTodayExpense': showTodayExpense,
        'layoutSize': layoutSize.name,
        'quickPresetAmounts': quickPresetAmounts,
      };

  factory HomeWidgetConfiguration.fromJson(Map<String, dynamic> json) {
    return HomeWidgetConfiguration(
      pocketFilterId: json['pocketFilterId'] as String?,
      pocketFilterName: json['pocketFilterName'] as String? ?? 'All Pockets',
      isPrivacyMaskDefault: json['isPrivacyMaskDefault'] as bool? ?? false,
      themeStyle: WidgetThemeStyle.values.firstWhere(
        (e) => e.name == json['themeStyle'],
        orElse: () => WidgetThemeStyle.darkEmerald,
      ),
      showSafeToSpend: json['showSafeToSpend'] as bool? ?? true,
      showTodayExpense: json['showTodayExpense'] as bool? ?? true,
      layoutSize: WidgetLayoutSize.values.firstWhere(
        (e) => e.name == json['layoutSize'],
        orElse: () => WidgetLayoutSize.medium4x2,
      ),
      quickPresetAmounts: (json['quickPresetAmounts'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          const [20000, 50000, 100000],
    );
  }
}

/// Point-in-time snapshot serialized to shared platform storage for native OS widgets
class HomeWidgetSnapshot {
  final double totalBalance;
  final String formattedBalance;
  final String currencyCode;
  final double safeToSpend;
  final String formattedSafeToSpend;
  final double todayExpense;
  final String formattedTodayExpense;
  final double monthlyExpense;
  final String formattedMonthlyExpense;
  final int pocketCount;
  final String primaryPocketName;
  final bool isPrivacyMasked;
  final DateTime lastUpdated;
  final List<WidgetQuickAction> actions;

  const HomeWidgetSnapshot({
    required this.totalBalance,
    required this.formattedBalance,
    required this.currencyCode,
    required this.safeToSpend,
    required this.formattedSafeToSpend,
    required this.todayExpense,
    required this.formattedTodayExpense,
    required this.monthlyExpense,
    required this.formattedMonthlyExpense,
    required this.pocketCount,
    required this.primaryPocketName,
    required this.isPrivacyMasked,
    required this.lastUpdated,
    required this.actions,
  });

  /// Masked balance display (e.g. "Rp ••••••••" or "$ ••••••••")
  String get maskedBalance {
    final symbol = currencyCode.toUpperCase() == 'IDR' ? 'Rp' : '\$';
    return '$symbol ••••••••';
  }

  /// Balance to display considering user privacy mode
  String get displayBalance => isPrivacyMasked ? maskedBalance : formattedBalance;

  /// Safe-to-spend to display considering privacy mode
  String get displaySafeToSpend {
    if (isPrivacyMasked) {
      final symbol = currencyCode.toUpperCase() == 'IDR' ? 'Rp' : '\$';
      return '$symbol ••••••';
    }
    return formattedSafeToSpend;
  }

  /// Relative human-readable timestamp (e.g. "Just now", "2m ago")
  String get relativeLastUpdated {
    final now = DateTime.now();
    final diff = now.difference(lastUpdated);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('HH:mm').format(lastUpdated);
  }

  HomeWidgetSnapshot copyWith({
    double? totalBalance,
    String? formattedBalance,
    String? currencyCode,
    double? safeToSpend,
    String? formattedSafeToSpend,
    double? todayExpense,
    String? formattedTodayExpense,
    double? monthlyExpense,
    String? formattedMonthlyExpense,
    int? pocketCount,
    String? primaryPocketName,
    bool? isPrivacyMasked,
    DateTime? lastUpdated,
    List<WidgetQuickAction>? actions,
  }) {
    return HomeWidgetSnapshot(
      totalBalance: totalBalance ?? this.totalBalance,
      formattedBalance: formattedBalance ?? this.formattedBalance,
      currencyCode: currencyCode ?? this.currencyCode,
      safeToSpend: safeToSpend ?? this.safeToSpend,
      formattedSafeToSpend: formattedSafeToSpend ?? this.formattedSafeToSpend,
      todayExpense: todayExpense ?? this.todayExpense,
      formattedTodayExpense: formattedTodayExpense ?? this.formattedTodayExpense,
      monthlyExpense: monthlyExpense ?? this.monthlyExpense,
      formattedMonthlyExpense: formattedMonthlyExpense ?? this.formattedMonthlyExpense,
      pocketCount: pocketCount ?? this.pocketCount,
      primaryPocketName: primaryPocketName ?? this.primaryPocketName,
      isPrivacyMasked: isPrivacyMasked ?? this.isPrivacyMasked,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      actions: actions ?? this.actions,
    );
  }

  Map<String, dynamic> toJson() => {
        'totalBalance': totalBalance,
        'formattedBalance': formattedBalance,
        'currencyCode': currencyCode,
        'safeToSpend': safeToSpend,
        'formattedSafeToSpend': formattedSafeToSpend,
        'todayExpense': todayExpense,
        'formattedTodayExpense': formattedTodayExpense,
        'monthlyExpense': monthlyExpense,
        'formattedMonthlyExpense': formattedMonthlyExpense,
        'pocketCount': pocketCount,
        'primaryPocketName': primaryPocketName,
        'isPrivacyMasked': isPrivacyMasked,
        'lastUpdated': lastUpdated.toIso8601String(),
        'actions': actions.map((a) => a.toJson()).toList(),
      };

  factory HomeWidgetSnapshot.fromJson(Map<String, dynamic> json) {
    return HomeWidgetSnapshot(
      totalBalance: (json['totalBalance'] as num?)?.toDouble() ?? 0.0,
      formattedBalance: json['formattedBalance'] as String? ?? 'Rp 0',
      currencyCode: json['currencyCode'] as String? ?? 'IDR',
      safeToSpend: (json['safeToSpend'] as num?)?.toDouble() ?? 0.0,
      formattedSafeToSpend: json['formattedSafeToSpend'] as String? ?? 'Rp 0',
      todayExpense: (json['todayExpense'] as num?)?.toDouble() ?? 0.0,
      formattedTodayExpense: json['formattedTodayExpense'] as String? ?? 'Rp 0',
      monthlyExpense: (json['monthlyExpense'] as num?)?.toDouble() ?? 0.0,
      formattedMonthlyExpense: json['formattedMonthlyExpense'] as String? ?? 'Rp 0',
      pocketCount: json['pocketCount'] as int? ?? 1,
      primaryPocketName: json['primaryPocketName'] as String? ?? 'All Pockets',
      isPrivacyMasked: json['isPrivacyMasked'] as bool? ?? false,
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.tryParse(json['lastUpdated'] as String) ?? DateTime.now()
          : DateTime.now(),
      actions: (json['actions'] as List<dynamic>?)
              ?.map((e) => WidgetQuickAction.fromJson(e as Map<String, dynamic>))
              .toList() ??
          WidgetQuickAction.defaultActions,
    );
  }

  /// Creates a mock snapshot for previews and tests
  factory HomeWidgetSnapshot.mock({bool isMasked = false}) {
    return HomeWidgetSnapshot(
      totalBalance: 10350000.0,
      formattedBalance: 'Rp 10.350.000',
      currencyCode: 'IDR',
      safeToSpend: 4200000.0,
      formattedSafeToSpend: 'Rp 4.200.000',
      todayExpense: 125000.0,
      formattedTodayExpense: 'Rp 125.000',
      monthlyExpense: 3850000.0,
      formattedMonthlyExpense: 'Rp 3.850.000',
      pocketCount: 3,
      primaryPocketName: 'All Pockets',
      isPrivacyMasked: isMasked,
      lastUpdated: DateTime.now(),
      actions: WidgetQuickAction.defaultActions,
    );
  }
}
