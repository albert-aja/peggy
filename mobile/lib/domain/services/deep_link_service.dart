import 'dart:async';
import 'package:flutter/material.dart';
import 'package:peggy/data/models/pocket.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/data/models/transaction_search_filter.dart';
import 'package:peggy/domain/models/deep_link_action.dart';
import 'package:peggy/domain/services/bank_launcher_service.dart';
import 'package:peggy/domain/services/pocket_service.dart';
import 'package:peggy/domain/services/qris_parser.dart';
import 'package:peggy/domain/services/transaction_service.dart';
import 'package:peggy/presentation/screens/add_transaction_screen.dart';
import 'package:peggy/presentation/screens/advanced_search_screen.dart';
import 'package:peggy/presentation/screens/aquascape/aquascape_main_screen.dart';
import 'package:peggy/presentation/screens/budgets_goals_screen.dart';
import 'package:peggy/presentation/screens/calendar_screen.dart';
import 'package:peggy/presentation/screens/currency_exchange_screen.dart';
import 'package:peggy/presentation/screens/deep_link_playground_screen.dart';
import 'package:peggy/presentation/screens/insights_screen.dart';
import 'package:peggy/presentation/screens/notification_screen.dart';
import 'package:peggy/presentation/screens/pocket_screen.dart';
import 'package:peggy/presentation/screens/qris_scanner_screen.dart';
import 'package:peggy/presentation/screens/referral_screen.dart';
import 'package:peggy/presentation/screens/settings_screen.dart';
import 'package:peggy/presentation/screens/support_center_screen.dart';
import 'package:peggy/presentation/screens/bill_splitter_screen.dart';
import 'package:peggy/presentation/screens/transaction_detail_screen.dart';
import 'package:peggy/presentation/screens/economy_news_screen.dart';
import 'package:peggy/presentation/screens/education_path_screen.dart';
import 'package:peggy/presentation/screens/feature_center_screen.dart';
import 'package:peggy/core/feature_registry/feature_registry.dart';
import 'package:peggy/core/feature_registry/widgets/feature_gate_sheet.dart';

enum DeepLinkDispatchStatus {
  dispatched,
  pending,
  failed,
}

class DeepLinkHistoryItem {
  final DeepLinkAction action;
  final DeepLinkDispatchStatus status;
  final String note;
  final DateTime timestamp;

  DeepLinkHistoryItem({
    required this.action,
    required this.status,
    required this.note,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Central Deep Linking and OS Intent Routing Engine
class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  /// Global NavigatorKey mounted at MaterialApp root for context-free dispatch
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final ValueNotifier<DeepLinkAction?> lastAction = ValueNotifier<DeepLinkAction?>(null);
  final StreamController<DeepLinkAction> _streamController = StreamController<DeepLinkAction>.broadcast();
  Stream<DeepLinkAction> get onLinkReceived => _streamController.stream;

  final List<DeepLinkHistoryItem> history = [];
  DeepLinkAction? _pendingAction;

  DeepLinkAction? get pendingAction => _pendingAction;

  /// Register link to be executed once user completes authentication or navigation mounts
  void registerPendingAction(DeepLinkAction action) {
    _pendingAction = action;
    lastAction.value = action;
    _recordHistory(action, DeepLinkDispatchStatus.pending, 'Buffered until user session or navigator ready');
  }

  /// Dispatch any buffered deep link
  Future<bool> flushPendingAction(BuildContext context) async {
    if (_pendingAction == null) return false;
    final action = _pendingAction!;
    _pendingAction = null;
    return await executeAction(action, context: context);
  }

  /// Handle incoming URI as raw string
  Future<bool> handleUriString(String uriString, {BuildContext? context}) async {
    final action = DeepLinkAction.parse(uriString);
    lastAction.value = action;
    _streamController.add(action);
    return await executeAction(action, context: context);
  }

  /// Handle incoming Dart Uri instance
  Future<bool> handleUri(Uri uri, {BuildContext? context}) async {
    return await handleUriString(uri.toString(), context: context);
  }

  /// Execute navigation & business action for parsed deep link
  Future<bool> executeAction(DeepLinkAction action, {BuildContext? context}) async {
    BuildContext? targetContext = context ?? navigatorKey.currentContext;

    if (targetContext == null || !targetContext.mounted) {
      registerPendingAction(action);
      return false;
    }

    try {
      switch (action.type) {
        case DeepLinkType.qrisPay:
          await _handleQrisPayment(action, targetContext);
          break;

        case DeepLinkType.createTransaction:
          TransactionType? initialType;
          if (action.transactionType != null) {
            try {
              initialType = TransactionType.values.firstWhere(
                (t) => t.name.toLowerCase() == action.transactionType!.toLowerCase(),
              );
            } catch (_) {}
          }

          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => AddTransactionScreen(
                initialAmount: action.amount,
                initialTitle: action.notes,
                initialType: initialType,
                initialPocketId: action.pocketId,
              ),
            ),
          );
          break;

        case DeepLinkType.viewTransaction:
          final txId = action.id;
          if (txId != null && txId.isNotEmpty) {
            final txService = TransactionService();
            final allTx = txService.getAllTransactions();
            final foundTx = allTx.cast<Transaction?>().firstWhere(
              (t) => t?.id == txId,
              orElse: () => null,
            );

            if (foundTx != null && targetContext.mounted) {
              await Navigator.of(targetContext).push(
                MaterialPageRoute(
                  builder: (ctx) => TransactionDetailScreen(transaction: foundTx),
                ),
              );
            } else if (targetContext.mounted) {
              // Open Add/List as fallback with error feedback
              ScaffoldMessenger.of(targetContext).showSnackBar(
                SnackBar(content: Text('Transaction $txId not found in local storage')),
              );
            }
          }
          break;

        case DeepLinkType.viewPocket:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => const PocketScreen(),
            ),
          );
          break;

        case DeepLinkType.referral:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => ReferralScreen(
                initialReferralCode: action.referralCode,
              ),
            ),
          );
          break;

        case DeepLinkType.viewGoal:
          final isShared = action.goalTab == 'shared';
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => BudgetGoalScreen(
                initialTabIndex: isShared ? 1 : 0,
              ),
            ),
          );
          break;

        case DeepLinkType.insights:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => const InsightsScreen(),
            ),
          );
          break;

        case DeepLinkType.support:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => const SupportCenterScreen(),
            ),
          );
          break;

        case DeepLinkType.currency:
          if (!FeatureRegistry().isModuleActive('financial_intelligence')) {
            final mod = FeatureRegistry().getModule('financial_intelligence');
            if (mod != null && targetContext.mounted) {
              await FeatureGateSheet.show(targetContext, module: mod);
            }
          } else if (targetContext.mounted) {
            await Navigator.of(targetContext).push(
              MaterialPageRoute(
                builder: (ctx) => CurrencyExchangeScreen(
                  initialFrom: action.fromCurrency,
                  initialTo: action.toCurrency,
                ),
              ),
            );
          }
          break;

        case DeepLinkType.notifications:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => const NotificationScreen(),
            ),
          );
          break;

        case DeepLinkType.calendar:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => const CalendarScreen(),
            ),
          );
          break;

        case DeepLinkType.settings:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => const SettingsScreen(),
            ),
          );
          break;

        case DeepLinkType.aquascape:
          if (!FeatureRegistry().isModuleActive('aquascape')) {
            final mod = FeatureRegistry().getModule('aquascape');
            if (mod != null && targetContext.mounted) {
              await FeatureGateSheet.show(targetContext, module: mod);
            }
          } else if (targetContext.mounted) {
            await Navigator.of(targetContext).push(
              MaterialPageRoute(
                builder: (ctx) => AquascapeMainScreen(onOpenDlcManager: () {}),
              ),
            );
          }
          break;

        case DeepLinkType.featureCenter:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => const FeatureCenterScreen(),
            ),
          );
          break;

        case DeepLinkType.news:
          if (!FeatureRegistry().isModuleActive('financial_news')) {
            final mod = FeatureRegistry().getModule('financial_news');
            if (mod != null && targetContext.mounted) {
              await FeatureGateSheet.show(targetContext, module: mod);
            }
          } else if (targetContext.mounted) {
            await Navigator.of(targetContext).push(
              MaterialPageRoute(
                builder: (ctx) => const EconomyNewsScreen(),
              ),
            );
          }
          break;

        case DeepLinkType.learning:
          if (!FeatureRegistry().isModuleActive('financial_learning')) {
            final mod = FeatureRegistry().getModule('financial_learning');
            if (mod != null && targetContext.mounted) {
              await FeatureGateSheet.show(targetContext, module: mod);
            }
          } else if (targetContext.mounted) {
            await Navigator.of(targetContext).push(
              MaterialPageRoute(
                builder: (ctx) => const EducationPathScreen(),
              ),
            );
          }
          break;

        case DeepLinkType.search:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => AdvancedSearchScreen(
                initialFilter: action.searchQuery != null
                    ? TransactionSearchFilter(query: action.searchQuery)
                    : null,
              ),
            ),
          );
          break;

        case DeepLinkType.playground:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => const DeepLinkPlaygroundScreen(),
            ),
          );
          break;

        case DeepLinkType.billSplit:
          await Navigator.of(targetContext).push(
            MaterialPageRoute(
              builder: (ctx) => const BillSplitterScreen(),
            ),
          );
          break;

        case DeepLinkType.unknown:
          _recordHistory(action, DeepLinkDispatchStatus.failed, 'Unknown destination');
          return false;
      }

      _recordHistory(action, DeepLinkDispatchStatus.dispatched, 'Successfully routed to ${action.destinationTitle}');
      return true;
    } catch (e) {
      _recordHistory(action, DeepLinkDispatchStatus.failed, 'Dispatch error: $e');
      return false;
    }
  }

  /// Handle QRIS deep links with bank handoff or scanner fallback
  Future<void> _handleQrisPayment(DeepLinkAction action, BuildContext context) async {
    final rawQris = action.qris;
    if (rawQris != null && rawQris.isNotEmpty) {
      final parsed = QrisParser.parseQris(rawQris);
      if (parsed.isValid) {
        // Resolve matching bank app
        final bankLauncher = BankLauncherService();
        final pockets = PocketService().getAll();
        final matchedPocket = pockets.firstWhere(
          (p) => p.institutionId == parsed.acquirerInstitutionId,
          orElse: () => pockets.isNotEmpty
              ? pockets.first
              : const Pocket(id: '0', name: 'Default', type: PocketType.bank, balance: 0),
        );

        final bankApp = bankLauncher.getAppForInstitution(matchedPocket.institutionId ?? 'inst_bca');
        final paymentAmount = action.amount ?? parsed.amount ?? 0.0;

        if (bankApp != null && context.mounted) {
          await bankLauncher.showPaymentHandoffSheet(
            context: context,
            bankApp: bankApp,
            amount: paymentAmount,
            merchant: parsed.merchantName,
            isQris: true,
          );
          return;
        }
      }
    }

    // Fallback: Open in-app QRIS scanner
    if (context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (ctx) => const QrisScannerScreen(),
        ),
      );
    }
  }

  void _recordHistory(DeepLinkAction action, DeepLinkDispatchStatus status, String note) {
    history.insert(
      0,
      DeepLinkHistoryItem(action: action, status: status, note: note),
    );
    if (history.length > 50) {
      history.removeLast();
    }
  }

  /// Presets for developer diagnostics & user onboarding
  List<DeepLinkAction> getPresetSamples() {
    return [
      DeepLinkAction.parse('peggy://pay?qris=00020101021226460013ID.CO.MANDIRI01189360001401123456780203UMI5204541153033605405500005802ID5914Alfamart%20Tebet6007Jakarta6304EEEE&amount=50000'),
      DeepLinkAction.parse('peggy://referral?code=PEGGY-HERO99'),
      DeepLinkAction.parse('https://peggy.app/join?ref=PEGGY-VIP77'),
      DeepLinkAction.parse('peggy://tx/create?type=expense&amount=25000&category=Food&notes=Morning%20Espresso'),
      DeepLinkAction.parse('peggy://goals?tab=shared'),
      DeepLinkAction.parse('peggy://currency?from=USD&to=IDR'),
      DeepLinkAction.parse('peggy://calendar'),
      DeepLinkAction.parse('peggy://aquascape'),
      DeepLinkAction.parse('peggy://search?q=Starbucks'),
      DeepLinkAction.parse('peggy://support'),
    ];
  }
}
