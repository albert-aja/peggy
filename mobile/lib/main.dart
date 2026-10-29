import 'package:flutter/material.dart';
import 'dart:async';
import 'package:peggy/domain/services/bill_manager_service.dart';
import 'package:peggy/data/models/bill_contract.dart';
import 'package:peggy/presentation/screens/bill_manager_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:peggy/domain/services/deep_link_service.dart';
import 'package:peggy/domain/services/push_notification_service.dart';
import 'package:peggy/domain/services/scheduler_service.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/providers/holiday_provider.dart';
import 'package:peggy/presentation/providers/theme_provider.dart';
import 'package:peggy/presentation/providers/notification_provider.dart';
import 'package:peggy/presentation/providers/activity_provider.dart';
import 'package:peggy/presentation/providers/financial_obligation_provider.dart';
import 'package:peggy/presentation/screens/auth_screen.dart';
import 'package:peggy/presentation/screens/forgot_password_screen.dart';
import 'package:peggy/presentation/screens/home_screen.dart';
import 'package:peggy/presentation/screens/notification_screen.dart';
import 'package:peggy/presentation/screens/splash_screen.dart';
import 'package:peggy/presentation/screens/advanced_search_screen.dart';
import 'package:peggy/presentation/screens/deep_link_playground_screen.dart';
import 'package:peggy/core/services/background_connectivity_listener.dart';
import 'package:peggy/presentation/widgets/skeleton_loader.dart';
import 'package:peggy/presentation/widgets/app_lock_gate.dart';
import 'package:peggy/core/feature_registry/feature_registry.dart';
import 'package:peggy/presentation/screens/feature_center_screen.dart';
import 'package:peggy/presentation/screens/auto_categorization_rules_screen.dart';
import 'package:peggy/domain/services/dynamic_asset_downloader_service.dart';
import 'package:peggy/supabase_options.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Load environment (.env) file if present
    await dotenv.load();
    final url = getSupabaseUrl();
    final key = getSupabaseAnonKey();
    if (key.isEmpty) {
      throw 'Supabase anon key is not set. Provide via .env or --dart-define.';
    }
    await Supabase.initialize(url: url, anonKey: key);
  } catch (e) {
    // Handle initialization error
    throw 'Supabase initialization failed: $e';
  }

  // Initialize modular feature registry and dynamic asset downloader
  await FeatureRegistry().initialize();
  await DynamicAssetDownloaderService().initialize();

  final themeProvider = ThemeProvider();
  await themeProvider.loadSettings();

  runApp(MyApp(themeProvider: themeProvider));
}

class MyApp extends StatelessWidget {
  final ThemeProvider themeProvider;

  const MyApp({required this.themeProvider, super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider<NotificationProvider>(
          create: (_) => NotificationProvider()..initialize(),
        ),
        ChangeNotifierProvider<ActivityProvider>(
          create: (_) => ActivityProvider(),
        ),
        ChangeNotifierProvider<FinancialObligationProvider>(
          create: (_) => FinancialObligationProvider(),
        ),
        ChangeNotifierProvider<HolidayProvider>(
          create: (_) => HolidayProvider()..initialize(),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, provider, _) {
          return MaterialApp(
            navigatorKey: DeepLinkService.navigatorKey,
            title: 'Peggy',
            theme: provider.getLightTheme(),
            darkTheme: provider.getDarkTheme(),
            themeMode: provider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('id')],
            locale: Locale(provider.locale),
            builder: (context, child) {
              return AppLockGate(child: child ?? const SizedBox.shrink());
            },
            home: const _AppNavigation(),
            routes: {
              '/home': (context) => const HomeScreen(),
              '/auth': (context) => const AuthScreen(),
              '/forgot-password': (context) => const ForgotPasswordScreen(),
              '/reset-password': (context) =>
                  const ForgotPasswordScreen(isRecoverySession: true),
              '/notifications': (context) => const NotificationScreen(),
              '/search': (context) => const AdvancedSearchScreen(),
              '/bills': (context) => const BillManagerScreen(),
              '/deeplink': (context) => const DeepLinkPlaygroundScreen(),
              '/feature-center': (context) => const FeatureCenterScreen(),
              '/auto-categorization-rules': (context) =>
                  const AutoCategorizationRulesScreen(),
              ...FeatureRegistry().buildDynamicRoutes(),
            },
          );
        },
      ),
    );
  }
}

class _AppNavigation extends StatefulWidget {
  const _AppNavigation();

  @override
  State<_AppNavigation> createState() => _AppNavigationState();
}

class _AppNavigationState extends State<_AppNavigation> {
  final SupabaseAuthService _authService = SupabaseAuthService();
  final SchedulerService _schedulerService = SchedulerService();
  bool _isRecoveringPassword = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _authService.authStateChanges,
      builder: (context, snapshot) {
        // Loading Supabase auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        // Deep link password recovery event
        if (snapshot.hasData &&
            (snapshot.data?.event == AuthChangeEvent.passwordRecovery ||
                _isRecoveringPassword)) {
          return ForgotPasswordScreen(
            isRecoverySession: true,
            onPasswordReset: () {
              setState(() {
                _isRecoveringPassword = false;
              });
            },
          );
        }

        // User is logged in
        if (snapshot.hasData && snapshot.data?.session != null) {
          return _HomeWithScheduler(key: ValueKey(snapshot.data!.session!.user.id),
            schedulerService: _schedulerService);
        }

        // User not logged in
        return const AuthScreen();
      },
    );
  }
}

class _HomeWithScheduler extends StatefulWidget {
  final SchedulerService schedulerService;

  const _HomeWithScheduler({super.key, required this.schedulerService});

  @override
  State<_HomeWithScheduler> createState() => _HomeWithSchedulerState();
}

class _HomeWithSchedulerState extends State<_HomeWithScheduler>
    with WidgetsBindingObserver {
  bool _isSchedulerRunning = true;
  bool _showedSplash = false;
  late Future<void> _schedulerFuture;
  Timer? _billReminderTimer;
  bool _checkingBills = false;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _billSnackBar;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _billReminderTimer = Timer.periodic(
      const Duration(minutes: 1), (_) => _checkBills());
    BackgroundConnectivityListener().initialize();
    _schedulerFuture = _runSchedulerWithTimeout();
    _initPushNotifications();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        DeepLinkService().flushPendingAction(context);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkBills();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _billReminderTimer?.cancel();
    _billSnackBar?.close();
    super.dispose();
  }

  Future<void> _checkBills() async {
    if (_checkingBills || !mounted || _isSchedulerRunning ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final user = SupabaseAuthService().currentUserId;
    if (user == null) return;
    _checkingBills = true;
    try {
      final service = BillManagerService(currentUserId: () => user);
      final reminders = await service.claimReminders();
      if (!mounted || SupabaseAuthService().currentUserId != user ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          reminders.isEmpty) {
        return;
      }
      final l = AppLocalizations.of(context)!;
      final overdue = reminders.any((ob) => ob.isOverdueAt(DateTime.now()));
      _billSnackBar?.close();
      _billSnackBar = ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        duration: const Duration(seconds: 10),
        content: Text('${overdue ? l.billsOverdueTitle : l.billsReminderTitle}: '
            '${reminders.take(3).map((ob) => '${ob.title} (${billDate(ob.date)})').join(", ")}'
            '${reminders.length > 3 ? ' +${reminders.length - 3}' : ''}'),
        action: SnackBarAction(label: l.billsTitle,
          onPressed: () {
            if (SupabaseAuthService().currentUserId == user) {
              Navigator.of(context).pushNamed('/bills');
            }
          }),
      ));
    } catch (error) {
      debugPrint('Bill reminder evaluation failed: $error');
    } finally {
      _checkingBills = false;
    }
  }

  void _initPushNotifications() {
    PushNotificationService().initialize(
      onForeground: (data, {title, body}) {
        if (mounted) {
          context.read<NotificationProvider>().fetchUnreadCount();
          context.read<NotificationProvider>().fetchNotifications(refreshCounts: false);
        }
      },
      onTapped: (data, {title, body}) {
        if (mounted) {
          final deepLink = data['deepLink'] as String?;
          if (deepLink != null && deepLink.isNotEmpty) {
            DeepLinkService().handleUriString(deepLink, context: context);
          } else {
            Navigator.of(context).pushNamed('/notifications');
          }
        }
      },
    );
  }

  Future<void> _runSchedulerWithTimeout() async {
    try {
      // Execute scheduler with 1.5 second timeout
      await Future.wait([
        widget.schedulerService.executeScheduledTransactions().then((_) {}),
        Future.delayed(const Duration(milliseconds: 1500)),
      ]);
    } catch (e) {
      // Handle scheduler error silently
    } finally {
      if (mounted) {
        setState(() => _isSchedulerRunning = false);
        WidgetsBinding.instance.addPostFrameCallback((_) => _checkBills());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show splash for first 1.5 seconds
    if (_isSchedulerRunning && !_showedSplash) {
      return FutureBuilder<void>(
        future: _schedulerFuture,
        builder: (context, snapshot) {
          // During scheduler execution
          if (snapshot.connectionState != ConnectionState.done) {
            return const SplashScreen();
          }

          // Scheduler done, mark as shown
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _showedSplash = true);
            }
          });

          return const SplashScreen();
        },
      );
    }

    // After splash timeout, show home with skeleton if scheduler still running
    return Stack(
      children: [
        const HomeScreen(),
        if (_isSchedulerRunning)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.1),
              child: const SkeletonDashboard(),
            ),
          ),
      ],
    );
  }
}
