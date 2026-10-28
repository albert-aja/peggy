import 'package:flutter/material.dart';
import 'package:peggy/core/feature_registry/feature_module.dart';
import 'package:peggy/presentation/screens/currency_exchange_screen.dart';
import 'package:peggy/presentation/screens/daily_item_price_screen.dart';
import 'package:peggy/presentation/screens/investment_portfolio_screen.dart';

class FinancialIntelligenceModule extends FeatureModule {
  @override
  FeatureMetadata get metadata => const FeatureMetadata(
        id: 'financial_intelligence',
        name: 'Financial Intelligence & FX',
        description:
            'Multi-currency live exchange rates, historical trend charts, daily staples commodity trackers, and crypto assets.',
        icon: Icons.currency_exchange_rounded,
        version: '1.0.0',
        isCore: false,
        estimatedSizeMb: 2.5,
        requiresNetwork: true,
        category: 'INTELLIGENCE',
      );

  @override
  Map<String, WidgetBuilder> get routes => {
        '/currency-exchange': (context) => const CurrencyExchangeScreen(),
        '/daily-prices': (context) => const DailyItemPriceScreen(),
        '/portfolio': (context) => const InvestmentPortfolioScreen(),
      };
}
