import 'package:flutter/material.dart';

/// Available widget types for Peggy's customizable mobile dashboard.
enum DashboardWidgetType {
  balanceSummary,
  quickActions,
  featureShortcuts,
  economicPulse,
  dailyItemPrices,
  pocketsCarousel,
  insightsPreview,
  investmentPortfolio,
  fastTemplates,
  monthlyTransactions;

  String get defaultTitle {
    switch (this) {
      case DashboardWidgetType.balanceSummary:
        return 'Total Balance & Cashflow';
      case DashboardWidgetType.quickActions:
        return 'Quick Actions Bar';
      case DashboardWidgetType.fastTemplates:
        return 'Fast Transaction Presets';
      case DashboardWidgetType.featureShortcuts:
        return 'Feature Shortcuts';
      case DashboardWidgetType.economicPulse:
        return 'Economic Pulse Ticker';
      case DashboardWidgetType.dailyItemPrices:
        return 'Daily Item Prices (Fuel & Staples)';
      case DashboardWidgetType.pocketsCarousel:
        return 'Pockets & Wallets';
      case DashboardWidgetType.insightsPreview:
        return 'Monthly Insights Preview';
      case DashboardWidgetType.investmentPortfolio:
        return 'Stock & Crypto Portfolio';
      case DashboardWidgetType.monthlyTransactions:
        return 'Transactions Feed';
    }
  }

  String get defaultSubtitle {
    switch (this) {
      case DashboardWidgetType.balanceSummary:
        return 'Net worth, income, expense, and pocket type breakdown';
      case DashboardWidgetType.quickActions:
        return '1-tap Expense, Income, Transfer, and QRIS launch';
      case DashboardWidgetType.fastTemplates:
        return '1-tap launch presets for frequently repeated transactions';
      case DashboardWidgetType.featureShortcuts:
        return 'Direct shortcuts to AI Copilot, Budgets, Aquascape, Learn';
      case DashboardWidgetType.economicPulse:
        return 'Live macro economic headlines, inflation, and rate alerts';
      case DashboardWidgetType.dailyItemPrices:
        return 'Daily BBM fuel, LPG gas, and sembako commodity prices';
      case DashboardWidgetType.pocketsCarousel:
        return 'Horizontal card carousel of cash, bank, and e-wallet accounts';
      case DashboardWidgetType.insightsPreview:
        return 'Financial pace, top category spending, and score preview';
      case DashboardWidgetType.investmentPortfolio:
        return 'Real-time asset holdings, 24h P&L, and watchlist tickers';
      case DashboardWidgetType.monthlyTransactions:
        return 'Month picker, filter chips, and recent transaction log';
    }
  }

  IconData get icon {
    switch (this) {
      case DashboardWidgetType.balanceSummary:
        return Icons.account_balance_wallet_rounded;
      case DashboardWidgetType.quickActions:
        return Icons.flash_on_rounded;
      case DashboardWidgetType.fastTemplates:
        return Icons.bolt_rounded;
      case DashboardWidgetType.featureShortcuts:
        return Icons.apps_rounded;
      case DashboardWidgetType.economicPulse:
        return Icons.trending_up_rounded;
      case DashboardWidgetType.dailyItemPrices:
        return Icons.shopping_basket_rounded;
      case DashboardWidgetType.pocketsCarousel:
        return Icons.wallet_rounded;
      case DashboardWidgetType.insightsPreview:
        return Icons.insights_rounded;
      case DashboardWidgetType.investmentPortfolio:
        return Icons.candlestick_chart_rounded;
      case DashboardWidgetType.monthlyTransactions:
        return Icons.receipt_long_rounded;
    }
  }

  Color get accentColor {
    switch (this) {
      case DashboardWidgetType.balanceSummary:
        return const Color(0xFF2563EB); // Royal Blue
      case DashboardWidgetType.quickActions:
        return const Color(0xFF059669); // Emerald
      case DashboardWidgetType.fastTemplates:
        return const Color(0xFFF59E0B); // Amber Gold
      case DashboardWidgetType.featureShortcuts:
        return const Color(0xFF7C3AED); // Violet
      case DashboardWidgetType.economicPulse:
        return const Color(0xFFD97706); // Amber
      case DashboardWidgetType.dailyItemPrices:
        return const Color(0xFF0D9488); // Teal
      case DashboardWidgetType.pocketsCarousel:
        return const Color(0xFF4F46E5); // Indigo
      case DashboardWidgetType.insightsPreview:
        return const Color(0xFF9333EA); // Purple
      case DashboardWidgetType.investmentPortfolio:
        return const Color(0xFF3B82F6); // Blue
      case DashboardWidgetType.monthlyTransactions:
        return const Color(0xFF374151); // Slate Dark
    }
  }
}

/// A configurable dashboard widget descriptor with order, visibility, and metadata.
class DashboardWidgetItem {
  final String id;
  final DashboardWidgetType type;
  final String title;
  final String subtitle;
  final bool isEnabled;
  final bool isLocked;

  const DashboardWidgetItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    this.isEnabled = true,
    this.isLocked = false,
  });

  DashboardWidgetItem copyWith({
    String? id,
    DashboardWidgetType? type,
    String? title,
    String? subtitle,
    bool? isEnabled,
    bool? isLocked,
  }) {
    return DashboardWidgetItem(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      isEnabled: isEnabled ?? this.isEnabled,
      isLocked: isLocked ?? this.isLocked,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'subtitle': subtitle,
      'isEnabled': isEnabled,
      'isLocked': isLocked,
    };
  }

  factory DashboardWidgetItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? '';
    final type = DashboardWidgetType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => DashboardWidgetType.balanceSummary,
    );
    return DashboardWidgetItem(
      id: json['id'] as String? ?? type.name,
      type: type,
      title: json['title'] as String? ?? type.defaultTitle,
      subtitle: json['subtitle'] as String? ?? type.defaultSubtitle,
      isEnabled: json['isEnabled'] as bool? ?? true,
      isLocked: json['isLocked'] as bool? ?? false,
    );
  }

  /// Default factory layout with sensible ordering.
  static List<DashboardWidgetItem> get defaultWidgets => [
        DashboardWidgetItem(
          id: 'balance_summary',
          type: DashboardWidgetType.balanceSummary,
          title: DashboardWidgetType.balanceSummary.defaultTitle,
          subtitle: DashboardWidgetType.balanceSummary.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
        DashboardWidgetItem(
          id: 'quick_actions',
          type: DashboardWidgetType.quickActions,
          title: DashboardWidgetType.quickActions.defaultTitle,
          subtitle: DashboardWidgetType.quickActions.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
        DashboardWidgetItem(
          id: 'fast_templates',
          type: DashboardWidgetType.fastTemplates,
          title: DashboardWidgetType.fastTemplates.defaultTitle,
          subtitle: DashboardWidgetType.fastTemplates.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
        DashboardWidgetItem(
          id: 'feature_shortcuts',
          type: DashboardWidgetType.featureShortcuts,
          title: DashboardWidgetType.featureShortcuts.defaultTitle,
          subtitle: DashboardWidgetType.featureShortcuts.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
        DashboardWidgetItem(
          id: 'economic_pulse',
          type: DashboardWidgetType.economicPulse,
          title: DashboardWidgetType.economicPulse.defaultTitle,
          subtitle: DashboardWidgetType.economicPulse.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
        DashboardWidgetItem(
          id: 'daily_item_prices',
          type: DashboardWidgetType.dailyItemPrices,
          title: DashboardWidgetType.dailyItemPrices.defaultTitle,
          subtitle: DashboardWidgetType.dailyItemPrices.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
        DashboardWidgetItem(
          id: 'pockets_carousel',
          type: DashboardWidgetType.pocketsCarousel,
          title: DashboardWidgetType.pocketsCarousel.defaultTitle,
          subtitle: DashboardWidgetType.pocketsCarousel.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
        DashboardWidgetItem(
          id: 'insights_preview',
          type: DashboardWidgetType.insightsPreview,
          title: DashboardWidgetType.insightsPreview.defaultTitle,
          subtitle: DashboardWidgetType.insightsPreview.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
        DashboardWidgetItem(
          id: 'investment_portfolio',
          type: DashboardWidgetType.investmentPortfolio,
          title: DashboardWidgetType.investmentPortfolio.defaultTitle,
          subtitle: DashboardWidgetType.investmentPortfolio.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
        DashboardWidgetItem(
          id: 'monthly_transactions',
          type: DashboardWidgetType.monthlyTransactions,
          title: DashboardWidgetType.monthlyTransactions.defaultTitle,
          subtitle: DashboardWidgetType.monthlyTransactions.defaultSubtitle,
          isEnabled: true,
          isLocked: false,
        ),
      ];
}
