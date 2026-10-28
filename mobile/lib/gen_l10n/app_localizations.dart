import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen_l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add Transaction'**
  String get addTransaction;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @appDescription.
  ///
  /// In en, this message translates to:
  /// **'Discover the Joys of Being Money Wise'**
  String get appDescription;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Peggy'**
  String get appTitle;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @categoryBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Category Breakdown'**
  String get categoryBreakdown;

  /// No description provided for @categoryEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get categoryEntertainment;

  /// No description provided for @categoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get categoryFood;

  /// No description provided for @categoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get categoryHealth;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @categorySalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get categorySalary;

  /// No description provided for @categoryShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get categoryShopping;

  /// No description provided for @categoryTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get categoryTransport;

  /// No description provided for @categoryUtilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get categoryUtilities;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit Transaction'**
  String get editTransaction;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @enterAmount.
  ///
  /// In en, this message translates to:
  /// **'Please enter an amount'**
  String get enterAmount;

  /// No description provided for @executingScheduler.
  ///
  /// In en, this message translates to:
  /// **'Running scheduler...'**
  String get executingScheduler;

  /// No description provided for @expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// No description provided for @expenseType.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expenseType;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccount;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get homeTitle;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @incomeType.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get incomeType;

  /// No description provided for @initializing.
  ///
  /// In en, this message translates to:
  /// **'Initializing, Please Wait...'**
  String get initializing;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @loadingData.
  ///
  /// In en, this message translates to:
  /// **'Loading your data'**
  String get loadingData;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get name;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccount;

  /// No description provided for @noTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get noTransactions;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get or;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @recentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent Transactions'**
  String get recentTransactions;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @selectCategory.
  ///
  /// In en, this message translates to:
  /// **'Please select a category'**
  String get selectCategory;

  /// No description provided for @setting.
  ///
  /// In en, this message translates to:
  /// **'Setting'**
  String get setting;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signInGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get signInGoogle;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out?'**
  String get signOutConfirm;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// No description provided for @transactionAdded.
  ///
  /// In en, this message translates to:
  /// **'Transaction added successfully'**
  String get transactionAdded;

  /// No description provided for @transactionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted successfully'**
  String get transactionDeleted;

  /// No description provided for @transactionUpdated.
  ///
  /// In en, this message translates to:
  /// **'Transaction updated successfully'**
  String get transactionUpdated;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'v1.0.0'**
  String get version;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @pocketsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pockets'**
  String get pocketsTitle;

  /// No description provided for @addPocket.
  ///
  /// In en, this message translates to:
  /// **'Add Pocket'**
  String get addPocket;

  /// No description provided for @editPocket.
  ///
  /// In en, this message translates to:
  /// **'Edit Pocket'**
  String get editPocket;

  /// No description provided for @pocketName.
  ///
  /// In en, this message translates to:
  /// **'Pocket Name'**
  String get pocketName;

  /// No description provided for @pocketTypeCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get pocketTypeCash;

  /// No description provided for @pocketTypeBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get pocketTypeBank;

  /// No description provided for @pocketTypeEwallet.
  ///
  /// In en, this message translates to:
  /// **'E-Wallet'**
  String get pocketTypeEwallet;

  /// No description provided for @totalBalance.
  ///
  /// In en, this message translates to:
  /// **'Total Balance'**
  String get totalBalance;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterPocketCashOnly.
  ///
  /// In en, this message translates to:
  /// **'Cash Only'**
  String get filterPocketCashOnly;

  /// No description provided for @filterPocketBankOnly.
  ///
  /// In en, this message translates to:
  /// **'Bank Accounts Only'**
  String get filterPocketBankOnly;

  /// No description provided for @filterPocketEwalletOnly.
  ///
  /// In en, this message translates to:
  /// **'E-Wallets Only'**
  String get filterPocketEwalletOnly;

  /// No description provided for @filterHasReceipt.
  ///
  /// In en, this message translates to:
  /// **'Has Receipt'**
  String get filterHasReceipt;

  /// No description provided for @recurringTitle.
  ///
  /// In en, this message translates to:
  /// **'Recurring Transactions'**
  String get recurringTitle;

  /// No description provided for @addRecurring.
  ///
  /// In en, this message translates to:
  /// **'Add Recurring'**
  String get addRecurring;

  /// No description provided for @frequencyDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get frequencyDaily;

  /// No description provided for @frequencyWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get frequencyWeekly;

  /// No description provided for @frequencyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get frequencyMonthly;

  /// No description provided for @nextExecution.
  ///
  /// In en, this message translates to:
  /// **'Next on'**
  String get nextExecution;

  /// No description provided for @financialHealth.
  ///
  /// In en, this message translates to:
  /// **'Financial Health'**
  String get financialHealth;

  /// No description provided for @topSpending.
  ///
  /// In en, this message translates to:
  /// **'Top Spending'**
  String get topSpending;

  /// No description provided for @incomeVsExpense.
  ///
  /// In en, this message translates to:
  /// **'Income vs Expense'**
  String get incomeVsExpense;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get noData;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @resetPasswordSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset link sent to your email'**
  String get resetPasswordSent;

  /// No description provided for @currencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @confirmDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get confirmDeleteTitle;

  /// No description provided for @confirmDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this?'**
  String get confirmDeleteBody;

  /// No description provided for @pocketAdded.
  ///
  /// In en, this message translates to:
  /// **'Pocket added'**
  String get pocketAdded;

  /// No description provided for @pocketUpdated.
  ///
  /// In en, this message translates to:
  /// **'Pocket updated'**
  String get pocketUpdated;

  /// No description provided for @pocketDeleted.
  ///
  /// In en, this message translates to:
  /// **'Pocket deleted'**
  String get pocketDeleted;

  /// No description provided for @recurringAdded.
  ///
  /// In en, this message translates to:
  /// **'Recurring transaction added'**
  String get recurringAdded;

  /// No description provided for @recurringDeleted.
  ///
  /// In en, this message translates to:
  /// **'Recurring transaction deleted'**
  String get recurringDeleted;

  /// No description provided for @monthlyOverview.
  ///
  /// In en, this message translates to:
  /// **'Monthly Overview'**
  String get monthlyOverview;

  /// No description provided for @emailAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'Email already registered'**
  String get emailAlreadyExists;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password'**
  String get invalidCredentials;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get networkError;

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'Server Error'**
  String get serverError;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get genericError;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email to receive a recovery code, then set a new password.'**
  String get resetPasswordSubtitle;

  /// No description provided for @recoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Recovery Code'**
  String get recoveryCode;

  /// No description provided for @enterRecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Enter 6-digit recovery code'**
  String get enterRecoveryCode;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirmNewPassword;

  /// No description provided for @passwordResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password reset successfully! You can now log in.'**
  String get passwordResetSuccess;

  /// No description provided for @sendRecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Send Recovery Code'**
  String get sendRecoveryCode;

  /// No description provided for @verifyAndReset.
  ///
  /// In en, this message translates to:
  /// **'Verify & Update Password'**
  String get verifyAndReset;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend Code'**
  String get resendCode;

  /// No description provided for @forgotPin.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN?'**
  String get forgotPin;

  /// No description provided for @usePasswordInstead.
  ///
  /// In en, this message translates to:
  /// **'Use password instead to reset PIN'**
  String get usePasswordInstead;

  /// No description provided for @enterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get enterValidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get passwordTooShort;

  /// No description provided for @alreadyHaveCode.
  ///
  /// In en, this message translates to:
  /// **'Already have a recovery code?'**
  String get alreadyHaveCode;

  /// No description provided for @requestNewCode.
  ///
  /// In en, this message translates to:
  /// **'Need a recovery code?'**
  String get requestNewCode;

  /// No description provided for @homeNav.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeNav;

  /// No description provided for @pocketNav.
  ///
  /// In en, this message translates to:
  /// **'Pocket'**
  String get pocketNav;

  /// No description provided for @calendarNav.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarNav;

  /// No description provided for @insightsNav.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insightsNav;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @biometricLogin.
  ///
  /// In en, this message translates to:
  /// **'Biometric Login'**
  String get biometricLogin;

  /// No description provided for @pinLogin.
  ///
  /// In en, this message translates to:
  /// **'PIN Login'**
  String get pinLogin;

  /// No description provided for @passwordLogin.
  ///
  /// In en, this message translates to:
  /// **'Password Login'**
  String get passwordLogin;

  /// No description provided for @useDifferentAccount.
  ///
  /// In en, this message translates to:
  /// **'Use different account'**
  String get useDifferentAccount;

  /// No description provided for @setupPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Setup PIN'**
  String get setupPinTitle;

  /// No description provided for @setupPinDesc.
  ///
  /// In en, this message translates to:
  /// **'Would you like to set up a PIN for faster login?'**
  String get setupPinDesc;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @setPin.
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get setPin;

  /// No description provided for @createPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your PIN'**
  String get createPinTitle;

  /// No description provided for @createPinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ll use this to login faster'**
  String get createPinSubtitle;

  /// No description provided for @changeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change Language'**
  String get changeLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageIndonesian.
  ///
  /// In en, this message translates to:
  /// **'Bahasa Indonesia'**
  String get languageIndonesian;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkMode;

  /// No description provided for @exportReportsCsv.
  ///
  /// In en, this message translates to:
  /// **'Export Reports (CSV)'**
  String get exportReportsCsv;

  /// No description provided for @exportReportsCsvDesc.
  ///
  /// In en, this message translates to:
  /// **'Download or copy transaction records in CSV format'**
  String get exportReportsCsvDesc;

  /// No description provided for @exchangeRatesCalculator.
  ///
  /// In en, this message translates to:
  /// **'Exchange Rates & Calculator'**
  String get exchangeRatesCalculator;

  /// No description provided for @exchangeRatesCalculatorDesc.
  ///
  /// In en, this message translates to:
  /// **'Live foreign exchange rates & dual currency calculator'**
  String get exchangeRatesCalculatorDesc;

  /// No description provided for @accountSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;

  /// No description provided for @signOutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out from your account'**
  String get signOutSubtitle;

  /// No description provided for @categoryInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get categoryInvestment;

  /// No description provided for @categoryEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get categoryEducation;

  /// No description provided for @categoryGifts.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get categoryGifts;

  /// No description provided for @categoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get categoryTravel;

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @transactionType_income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get transactionType_income;

  /// No description provided for @transactionType_expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get transactionType_expense;

  /// No description provided for @transactionType_transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transactionType_transfer;

  /// No description provided for @allTransactionsUpToDate.
  ///
  /// In en, this message translates to:
  /// **'All transactions up to date'**
  String get allTransactionsUpToDate;

  /// No description provided for @syncedOfflineOperations.
  ///
  /// In en, this message translates to:
  /// **'Synced offline operations'**
  String get syncedOfflineOperations;

  /// No description provided for @billsTitle.
  ///
  /// In en, this message translates to:
  /// **'Bills & Subscriptions'**
  String get billsTitle;

  /// No description provided for @billsActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get billsActive;

  /// No description provided for @billsPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get billsPaused;

  /// No description provided for @billsCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get billsCancelled;

  /// No description provided for @billsExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get billsExpired;

  /// No description provided for @billsStateNotice.
  ///
  /// In en, this message translates to:
  /// **'Changes apply to today and future unpaid occurrences. Earlier overdue bills and recorded payments stay in history. This does not cancel a provider contract or move money.'**
  String get billsStateNotice;

  /// No description provided for @billsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get billsConfirm;

  /// No description provided for @billsLinkNotice.
  ///
  /// In en, this message translates to:
  /// **'Select an existing completed expense that paid this bill. Linking records your confirmation only: no new transaction, no bank payment, no balance change. One transaction can settle one occurrence.'**
  String get billsLinkNotice;

  /// No description provided for @billsNoPayments.
  ///
  /// In en, this message translates to:
  /// **'No unlinked completed IDR expenses with a valid pocket found.'**
  String get billsNoPayments;

  /// No description provided for @billsLinkPayment.
  ///
  /// In en, this message translates to:
  /// **'Link recorded payment'**
  String get billsLinkPayment;

  /// No description provided for @billsExpected.
  ///
  /// In en, this message translates to:
  /// **'Expected'**
  String get billsExpected;

  /// No description provided for @billsActual.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get billsActual;

  /// No description provided for @billsVariance.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get billsVariance;

  /// No description provided for @billsRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh bills'**
  String get billsRefresh;

  /// No description provided for @billsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add bill or subscription'**
  String get billsAdd;

  /// No description provided for @billsRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get billsRetry;

  /// No description provided for @billsNoAutopay.
  ///
  /// In en, this message translates to:
  /// **'Planning only. Peggy never pays these bills automatically. IDR bills only; calendar bills without a pocket are assumed IDR. Bills tied to foreign-currency pockets stay in the financial calendar.'**
  String get billsNoAutopay;

  /// No description provided for @billsMonthlyEquivalent.
  ///
  /// In en, this message translates to:
  /// **'Monthly recurring equivalent'**
  String get billsMonthlyEquivalent;

  /// No description provided for @billsAnnualEquivalent.
  ///
  /// In en, this message translates to:
  /// **'Annual recurring equivalent'**
  String get billsAnnualEquivalent;

  /// No description provided for @billsCommittedMonth.
  ///
  /// In en, this message translates to:
  /// **'Unpaid commitments this month'**
  String get billsCommittedMonth;

  /// No description provided for @billsOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get billsOverdue;

  /// No description provided for @billsSummaryNotice.
  ///
  /// In en, this message translates to:
  /// **'Recurring equivalents cover active contracts only: annual / 12, weekly × 52 / 12, daily × 365 / 12. They are estimates, not this month\'s invoice total. One-off bills count only in dated commitments.'**
  String get billsSummaryNotice;

  /// No description provided for @billsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search bills'**
  String get billsSearch;

  /// No description provided for @billsAll.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get billsAll;

  /// No description provided for @billsUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get billsUpcoming;

  /// No description provided for @billsContracts.
  ///
  /// In en, this message translates to:
  /// **'Contracts'**
  String get billsContracts;

  /// No description provided for @billsPayments.
  ///
  /// In en, this message translates to:
  /// **'Payment history'**
  String get billsPayments;

  /// No description provided for @billsCalendar.
  ///
  /// In en, this message translates to:
  /// **'Payment calendar'**
  String get billsCalendar;

  /// No description provided for @billsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching bills.'**
  String get billsEmpty;

  /// No description provided for @billsPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get billsPause;

  /// No description provided for @billsResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get billsResume;

  /// No description provided for @billsCancelContract.
  ///
  /// In en, this message translates to:
  /// **'Cancel tracking'**
  String get billsCancelContract;

  /// No description provided for @billsExpire.
  ///
  /// In en, this message translates to:
  /// **'Mark expired'**
  String get billsExpire;

  /// No description provided for @billsChangePrice.
  ///
  /// In en, this message translates to:
  /// **'Change expected price'**
  String get billsChangePrice;

  /// No description provided for @billsPriceHistory.
  ///
  /// In en, this message translates to:
  /// **'Price-change history'**
  String get billsPriceHistory;

  /// No description provided for @billsNoPriceHistory.
  ///
  /// In en, this message translates to:
  /// **'No recorded price changes for this existing bill.'**
  String get billsNoPriceHistory;

  /// No description provided for @billsMissingPayment.
  ///
  /// In en, this message translates to:
  /// **'Missing, voided or deleted payment; review ledger'**
  String get billsMissingPayment;

  /// No description provided for @billsName.
  ///
  /// In en, this message translates to:
  /// **'Bill name'**
  String get billsName;

  /// No description provided for @billsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name and a finite positive amount.'**
  String get billsInvalid;

  /// No description provided for @billsBill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get billsBill;

  /// No description provided for @billsSubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get billsSubscription;

  /// No description provided for @billsOnce.
  ///
  /// In en, this message translates to:
  /// **'One-off'**
  String get billsOnce;

  /// No description provided for @billsWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get billsWeekly;

  /// No description provided for @billsMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get billsMonthly;

  /// No description provided for @billsYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get billsYearly;

  /// No description provided for @billsDueDate.
  ///
  /// In en, this message translates to:
  /// **'Next due date'**
  String get billsDueDate;

  /// No description provided for @billsReminder.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get billsReminder;

  /// No description provided for @billsDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'days before'**
  String get billsDaysBefore;

  /// No description provided for @billsReminderNotice.
  ///
  /// In en, this message translates to:
  /// **'In-app reminders are checked on launch, resume and while Peggy is open. No closed-app alarm or provider payment is scheduled.'**
  String get billsReminderNotice;

  /// No description provided for @billsSave.
  ///
  /// In en, this message translates to:
  /// **'Save plan'**
  String get billsSave;

  /// No description provided for @billsPriceNotice.
  ///
  /// In en, this message translates to:
  /// **'Effective today for unpaid, non-exception occurrences. Paid history and older overdue amounts stay unchanged.'**
  String get billsPriceNotice;

  /// No description provided for @billsReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill due'**
  String get billsReminderTitle;

  /// No description provided for @billsOverdueTitle.
  ///
  /// In en, this message translates to:
  /// **'Overdue bill'**
  String get billsOverdueTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
