import 'package:flutter/material.dart';
import 'package:peggy/core/feature_registry/feature_module.dart';
import 'package:peggy/presentation/screens/pocket_screen.dart';
import 'package:peggy/presentation/screens/budgets_goals_screen.dart';
import 'package:peggy/presentation/screens/recurring_screen.dart';
import 'package:peggy/presentation/screens/zero_base_budget_wizard_screen.dart';
import 'package:peggy/presentation/screens/auto_categorization_rules_screen.dart';

class MoneyManagementModule extends FeatureModule {
  @override
  FeatureMetadata get metadata => const FeatureMetadata(
        id: 'money_management',
        name: 'Money Management Core',
        description:
            'Essential ledger management, pocket accounting, categorized budgeting, and financial balance integrity.',
        icon: Icons.account_balance_wallet_rounded,
        version: '1.0.0',
        isCore: true, // Cannot be disabled by user
        estimatedSizeMb: 0.0,
        requiresNetwork: false,
        category: 'CORE_FINANCE',
      );

  @override
  Map<String, WidgetBuilder> get routes => {
        '/pockets': (context) => const PocketScreen(),
        '/budgets': (context) => const BudgetGoalScreen(),
        '/recurring': (context) => const RecurringScreen(),
        '/zero-base-wizard': (context) => const ZeroBaseBudgetWizardScreen(),
        '/auto-categorization-rules': (context) =>
            const AutoCategorizationRulesScreen(),
      };
}
