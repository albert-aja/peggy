import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  static Database? _database;

  factory AppDatabase() => _instance;
  AppDatabase._internal();

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase({
    String? customPath,
    bool inMemory = false,
  }) async {
    // Configure FFI database factory for desktop and unit tests
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    if (inMemory) {
      return await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 24,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
    }

    final dbPath = customPath ?? await getDatabasesPath();
    final path = p.join(dbPath, 'peggy_local.db');

    return await openDatabase(
      path,
      version: 24,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_transactions (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        pocket_id INTEGER,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        description TEXT,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'completed',
        correction_reason TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        attachment_url TEXT,
        institution TEXT,
        splits_json TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_local_tx_user_date 
      ON local_transactions(user_id, date DESC)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_local_tx_sync 
      ON local_transactions(sync_status)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_outbox (
        operation_id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation_type TEXT NOT NULL,
        payload TEXT,
        version INTEGER NOT NULL DEFAULT 1,
        retry_count INTEGER NOT NULL DEFAULT 0,
        last_attempt_at TEXT,
        last_error TEXT,
        status TEXT NOT NULL DEFAULT 'PENDING',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_outbox_user_status 
      ON sync_outbox(user_id, status, created_at ASC)
    ''');

    await _createCalendarTables(db);
    await _createObligationTables(db);
    await _createPocketTables(db);
    await _createMasterDataTables(db);
    await _createExpenseGroupTables(db);
    await _createAuditLogTables(db);
    await _createReconciliationTables(db);
    await _createGoalTables(db);
    await _createSupportTables(db);
    await _createHolidayTables(db);
    await _createBillSplitTables(db);
    await _createConflictTables(db);
    await _createReclaimerTables(db);
    await _createReceiptAttestationTables(db);
    await _createTransactionSplitTables(db);
    await _createInvestmentTables(db);
    await _createPreferenceTables(db);
    await _createPersonalizationState(db);
    await _createBillManagerTables(db);
    await _createTemplateTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 24) {
      await _createTemplateTables(db);
    }
    if (oldVersion < 23) {
      await _createBillManagerTables(db);
    }
    if (oldVersion < 2) {
      await _createCalendarTables(db);
    }
    if (oldVersion < 3) {
      try {
        await db.execute(
          'ALTER TABLE local_transactions ADD COLUMN attachment_url TEXT;',
        );
      } catch (_) {}
      try {
        await db.execute(
          'ALTER TABLE local_transactions ADD COLUMN institution TEXT;',
        );
      } catch (_) {}
    }
    if (oldVersion < 4) {
      await _createPocketTables(db);
    }
    if (oldVersion < 5) {
      await _createMasterDataTables(db);
    }
    if (oldVersion < 6) {
      await _createExpenseGroupTables(db);
    }
    if (oldVersion < 7) {
      try {
        await db.execute(
          "ALTER TABLE local_transactions ADD COLUMN status TEXT DEFAULT 'completed';",
        );
      } catch (_) {}
      try {
        await db.execute(
          "ALTER TABLE local_transactions ADD COLUMN correction_reason TEXT;",
        );
      } catch (_) {}
      await _createAuditLogTables(db);
    }
    if (oldVersion < 8) {
      await _createReconciliationTables(db);
    }
    if (oldVersion < 9) {
      await _createObligationTables(db);
    }
    if (oldVersion < 10) {
      try {
        await db.execute(
          "ALTER TABLE local_subpockets ADD COLUMN type TEXT DEFAULT 'spending';",
        );
      } catch (_) {}
    }
    if (oldVersion < 11) {
      await _createGoalTables(db);
    }
    if (oldVersion < 12) {
      await _createSupportTables(db);
    }
    if (oldVersion < 13) {
      await _createHolidayTables(db);
    }
    if (oldVersion < 14) {
      await _createBillSplitTables(db);
    }
    if (oldVersion < 15) {
      await _createConflictTables(db);
    }
    if (oldVersion < 16) {
      await _createReclaimerTables(db);
    }
    if (oldVersion < 17) {
      await _createReceiptAttestationTables(db);
    }
    if (oldVersion < 18) {
      try {
        await db.execute(
          'ALTER TABLE local_financial_obligations ADD COLUMN original_due_date TEXT;',
        );
      } catch (_) {}
    }
    if (oldVersion < 19) {
      try {
        await db.execute(
          'ALTER TABLE local_transactions ADD COLUMN splits_json TEXT;',
        );
      } catch (_) {}
      await _createTransactionSplitTables(db);
    }
    if (oldVersion < 20) {
      await _createInvestmentTables(db);
    }
    if (oldVersion < 21) {
      await _createPreferenceTables(db);
    }
    if (oldVersion < 22) {
      await _createPersonalizationState(db);
      final columns = await db.rawQuery('PRAGMA table_info(local_pockets)');
      if (columns.isNotEmpty) {
        final names = columns.map((row) => row['name']).toSet();
        if (!names.contains('is_shared')) {
          await db.execute('ALTER TABLE local_pockets '
              'ADD COLUMN is_shared INTEGER NOT NULL DEFAULT 0');
        }
        if (!names.contains('member_count')) {
          await db.execute('ALTER TABLE local_pockets '
              'ADD COLUMN member_count INTEGER NOT NULL DEFAULT 1');
        }
      }
    }
  }

  Future<void> _createPersonalizationState(Database db) async {
    await db.execute('''
      CREATE TABLE local_personalization_state (
        profile TEXT NOT NULL,
        key TEXT NOT NULL,
        value TEXT NOT NULL,
        PRIMARY KEY (profile, key)
      )
    ''');
  }

  Future<void> _createPreferenceTables(Database db) async {
    await db.execute('''
      CREATE TABLE local_preference_evidence (
        profile TEXT NOT NULL,
        transaction_id TEXT NOT NULL,
        merchant TEXT NOT NULL,
        transaction_type TEXT NOT NULL,
        currency TEXT NOT NULL,
        pocket_id INTEGER,
        field TEXT NOT NULL,
        value TEXT NOT NULL,
        kind TEXT NOT NULL,
        rejected_value TEXT,
        weight REAL NOT NULL,
        decayed_weight REAL NOT NULL,
        observed_at INTEGER NOT NULL,
        PRIMARY KEY (profile, transaction_id, merchant, transaction_type, field, value)
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_preference_lookup
      ON local_preference_evidence(profile, merchant, transaction_type)
    ''');
    await db.execute('''
      CREATE TABLE local_preference_settings (
        profile TEXT PRIMARY KEY,
        enabled INTEGER NOT NULL DEFAULT 1,
        legacy_imported INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _createAuditLogTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_transaction_audit_logs (
        id TEXT PRIMARY KEY,
        transaction_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        action TEXT NOT NULL,
        reason TEXT,
        previous_values TEXT,
        new_values TEXT,
        balance_delta REAL NOT NULL DEFAULT 0.0,
        pocket_id INTEGER,
        pocket_name TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_local_audit_tx 
      ON local_transaction_audit_logs(transaction_id, created_at DESC)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_local_audit_user 
      ON local_transaction_audit_logs(user_id, created_at DESC)
    ''');
  }

  Future<void> _createMasterDataTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_custom_categories (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'expense',
        icon_code INTEGER,
        color_value INTEGER,
        is_custom INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_custom_cat_user
      ON local_custom_categories(user_id)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_subcategories (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        user_id TEXT,
        name TEXT NOT NULL,
        is_essential INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_subcat_category
      ON local_subcategories(category_id)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_institutions (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        code TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT 'bank',
        country_code TEXT NOT NULL DEFAULT 'ID',
        item_order INTEGER NOT NULL DEFAULT 0,
        icon_logo TEXT
      )
    ''');
  }

  Future<void> _createPocketTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_pockets (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance REAL NOT NULL,
        currency TEXT NOT NULL DEFAULT 'IDR',
        institution_id TEXT,
        is_shared INTEGER NOT NULL DEFAULT 0,
        member_count INTEGER NOT NULL DEFAULT 1,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_local_pocket_user
      ON local_pockets(user_id)
      WHERE is_deleted = 0
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_subpockets (
        id TEXT PRIMARY KEY,
        pocket_id TEXT NOT NULL,
        name TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0.0,
        target_amount REAL NOT NULL DEFAULT 0.0,
        type TEXT NOT NULL DEFAULT 'spending',
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_local_subpocket_pocket
      ON local_subpockets(pocket_id)
      WHERE is_deleted = 0
    ''');
  }

  Future<void> _createCalendarTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS calendar_activities (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        activity_date TEXT NOT NULL,
        activity_time TEXT,
        budget REAL,
        note TEXT,
        recurrence_rule TEXT,
        series_id TEXT,
        series_position INTEGER NOT NULL DEFAULT 0,
        is_series_exception INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'upcoming',
        reminder_enabled INTEGER NOT NULL DEFAULT 1,
        reminder_overrides TEXT,
        reviewed_at TEXT,
        associated_transaction_ids TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_act_user_date
      ON calendar_activities(user_id, activity_date DESC)
      WHERE is_deleted = 0
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_act_series
      ON calendar_activities(series_id)
      WHERE series_id IS NOT NULL AND is_deleted = 0
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS activity_reminder_state (
        id TEXT PRIMARY KEY,
        activity_id TEXT NOT NULL,
        follow_up_stage TEXT NOT NULL DEFAULT 'post_activity',
        scheduled_for TEXT NOT NULL,
        notification_id TEXT,
        idempotency_key TEXT UNIQUE,
        status TEXT NOT NULL DEFAULT 'scheduled',
        snoozed_until TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reminder_state_activity
      ON activity_reminder_state(activity_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reminder_state_due
      ON activity_reminder_state(scheduled_for)
      WHERE status IN ('scheduled', 'snoozed')
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS activity_reminder_prefs (
        user_id TEXT PRIMARY KEY,
        reminders_enabled INTEGER NOT NULL DEFAULT 1,
        untimed_followup_hour INTEGER NOT NULL DEFAULT 8,
        untimed_followup_minute INTEGER NOT NULL DEFAULT 0,
        timed_delay_strategy TEXT NOT NULL DEFAULT 'next_morning',
        timed_fixed_delay_minutes INTEGER NOT NULL DEFAULT 0,
        snooze_minutes INTEGER NOT NULL DEFAULT 60,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createExpenseGroupTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_expense_groups (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        description TEXT,
        target_budget REAL,
        icon_code INTEGER NOT NULL DEFAULT 58019,
        color_value INTEGER NOT NULL DEFAULT 4280391410,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_group_user
      ON local_expense_groups(user_id)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_group_transactions (
        group_id TEXT NOT NULL,
        transaction_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        PRIMARY KEY (group_id, transaction_id)
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_group_tx
      ON local_group_transactions(group_id)
    ''');
  }

  Future<void> _createReconciliationTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_reconciliations (
        id TEXT PRIMARY KEY,
        pocket_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        actual_balance REAL NOT NULL,
        recorded_balance REAL NOT NULL,
        discrepancy REAL NOT NULL,
        status TEXT NOT NULL,
        resolution_details TEXT,
        reconciled_at TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reconciliation_pocket
      ON local_reconciliations(pocket_id, reconciled_at DESC)
    ''');
  }

  Future<void> _createBillManagerTables(Database db) async {
    await db.execute('''CREATE TABLE IF NOT EXISTS local_bill_contracts (
      id TEXT NOT NULL, user_id TEXT NOT NULL,
      state TEXT NOT NULL DEFAULT 'active', currency TEXT NOT NULL DEFAULT 'IDR',
      updated_at TEXT NOT NULL, PRIMARY KEY(user_id, id)
    )''');
    await db.execute('''CREATE TABLE IF NOT EXISTS local_bill_price_history (
      id TEXT PRIMARY KEY, user_id TEXT NOT NULL, bill_id TEXT NOT NULL,
      amount REAL NOT NULL, effective_date TEXT NOT NULL, recorded_at TEXT NOT NULL
    )''');
    await db.execute('''CREATE INDEX IF NOT EXISTS idx_bill_prices
      ON local_bill_price_history(user_id, bill_id, effective_date, recorded_at)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS local_bill_reminders (
      user_id TEXT NOT NULL, obligation_id TEXT NOT NULL, due_date TEXT NOT NULL,
      phase TEXT NOT NULL, PRIMARY KEY(user_id, obligation_id, due_date, phase)
    )''');
  }

  Future<void> _createTemplateTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_transaction_templates (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        pocket_id INTEGER,
        institution TEXT,
        description TEXT,
        tags TEXT,
        icon TEXT,
        color_value INTEGER,
        use_count INTEGER NOT NULL DEFAULT 0,
        last_used_at TEXT,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_template_user
      ON local_transaction_templates(user_id, is_pinned DESC, sort_order ASC, use_count DESC)
    ''');
  }

  Future<void> _createObligationTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_financial_obligations (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        direction TEXT NOT NULL,
        amount REAL NOT NULL,
        due_date TEXT NOT NULL,
        due_time TEXT,
        pocket_id INTEGER,
        pocket_name TEXT,
        category TEXT NOT NULL,
        institution_name TEXT,
        is_estimated INTEGER NOT NULL DEFAULT 0,
        recurrence_rule TEXT,
        series_id TEXT,
        series_position INTEGER NOT NULL DEFAULT 0,
        is_series_exception INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'pending',
        linked_transaction_id TEXT,
        fulfilled_at TEXT,
        reminder_days_before INTEGER NOT NULL DEFAULT 1,
        notes TEXT,
        original_due_date TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_obligations_user_date
      ON local_financial_obligations(user_id, due_date ASC)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_obligations_series
      ON local_financial_obligations(series_id)
      WHERE series_id IS NOT NULL
    ''');
  }

  Future<void> _createGoalTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_goals (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        target_amount REAL NOT NULL DEFAULT 0.0,
        allocated_amount REAL NOT NULL DEFAULT 0.0,
        product_url TEXT,
        image_url TEXT,
        target_date TEXT,
        priority TEXT NOT NULL DEFAULT 'medium',
        status TEXT NOT NULL DEFAULT 'wishlist',
        pocket_id TEXT,
        currency TEXT NOT NULL DEFAULT 'IDR',
        category TEXT DEFAULT 'general',
        notes TEXT,
        purchased_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        version INTEGER NOT NULL DEFAULT 1,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_shared INTEGER NOT NULL DEFAULT 0,
        members TEXT,
        contributions TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Backward-compatible schema evolution for existing databases
    try {
      await db.execute(
        'ALTER TABLE local_goals ADD COLUMN is_shared INTEGER NOT NULL DEFAULT 0',
      );
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE local_goals ADD COLUMN members TEXT');
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE local_goals ADD COLUMN contributions TEXT');
    } catch (_) {}

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_local_goals_user
      ON local_goals(user_id, status)
      WHERE is_deleted = 0
    ''');
  }

  Future<void> _createSupportTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_support_tickets (
        id TEXT PRIMARY KEY,
        ticket_number TEXT NOT NULL,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        category TEXT NOT NULL,
        priority TEXT NOT NULL,
        status TEXT NOT NULL,
        messages TEXT,
        attachment_url TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_support_tickets_user_status
      ON local_support_tickets(user_id, status, updated_at DESC)
    ''');
  }

  Future<void> _createHolidayTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_public_holidays (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        local_name TEXT NOT NULL,
        name TEXT NOT NULL,
        country_code TEXT NOT NULL,
        fixed INTEGER NOT NULL DEFAULT 0,
        global_holiday INTEGER NOT NULL DEFAULT 1,
        types TEXT,
        is_cuti_bersama INTEGER NOT NULL DEFAULT 0,
        year INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_holidays_country_year_date
      ON local_public_holidays(country_code, year, date ASC)
    ''');
  }

  Future<void> _createBillSplitTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_bill_splits (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        date TEXT NOT NULL,
        currency TEXT NOT NULL DEFAULT 'IDR',
        merchant_name TEXT,
        host_name TEXT NOT NULL,
        payee_nmid TEXT,
        acquirer_code TEXT NOT NULL DEFAULT 'BCA',
        merchant_city TEXT NOT NULL DEFAULT 'JAKARTA',
        postal_code TEXT NOT NULL DEFAULT '10310',
        pocket_id TEXT,
        split_method TEXT NOT NULL DEFAULT 'itemized',
        tax_config TEXT NOT NULL,
        items_json TEXT NOT NULL,
        participants_json TEXT NOT NULL,
        shares_json TEXT,
        debts_json TEXT,
        subtotal REAL NOT NULL DEFAULT 0.0,
        tax_total REAL NOT NULL DEFAULT 0.0,
        service_total REAL NOT NULL DEFAULT 0.0,
        tip_total REAL NOT NULL DEFAULT 0.0,
        discount_total REAL NOT NULL DEFAULT 0.0,
        grand_total REAL NOT NULL DEFAULT 0.0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_bill_splits_user_date
      ON local_bill_splits(user_id, date DESC)
    ''');
  }

  Future<void> _createConflictTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_conflicts (
        id TEXT PRIMARY KEY,
        operation_id TEXT NOT NULL,
        client_id TEXT NOT NULL,
        server_transaction_id INTEGER,
        entity_type TEXT NOT NULL DEFAULT 'transaction',
        local_payload TEXT,
        server_payload TEXT,
        conflicting_fields TEXT,
        allowed_resolutions TEXT,
        conflict_reason TEXT,
        server_version INTEGER NOT NULL DEFAULT 1,
        local_version INTEGER NOT NULL DEFAULT 1,
        status TEXT NOT NULL DEFAULT 'UNRESOLVED',
        resolution_type TEXT,
        created_at TEXT NOT NULL,
        resolved_at TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_conflicts_status 
      ON sync_conflicts(status, created_at DESC)
    ''');
  }

  Future<void> _createReclaimerTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_reclaimer_audit_logs (
        id TEXT PRIMARY KEY,
        timestamp TEXT NOT NULL,
        reclaimed_subpockets_count INTEGER NOT NULL DEFAULT 0,
        reclaimed_goals_count INTEGER NOT NULL DEFAULT 0,
        total_funds_reclaimed REAL NOT NULL DEFAULT 0.0,
        destination_pocket_id TEXT NOT NULL,
        destination_pocket_name TEXT NOT NULL,
        details_json TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_reclaimer_audit_time 
      ON local_reclaimer_audit_logs(timestamp DESC)
    ''');
  }

  Future<void> _createReceiptAttestationTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_receipt_attestations (
        id TEXT PRIMARY KEY,
        receipt_id TEXT NOT NULL,
        transaction_id TEXT,
        user_id TEXT NOT NULL,
        sha256_hash TEXT NOT NULL,
        file_size_bytes INTEGER NOT NULL,
        file_name TEXT NOT NULL,
        mime_type TEXT NOT NULL,
        captured_at TEXT NOT NULL,
        attestation_timestamp TEXT NOT NULL,
        device_id TEXT NOT NULL,
        signature TEXT NOT NULL,
        key_id TEXT NOT NULL,
        provenance_status TEXT NOT NULL,
        metadata_json TEXT,
        burn_in_applied INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_receipt_attest_receipt_id 
      ON local_receipt_attestations(receipt_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_receipt_attest_tx_id 
      ON local_receipt_attestations(transaction_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_receipt_attest_user 
      ON local_receipt_attestations(user_id, created_at DESC)
    ''');
  }

  Future<void> _createTransactionSplitTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_transaction_splits (
        id TEXT PRIMARY KEY,
        transaction_id TEXT NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        subcategory_id TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_tx_splits_tx_id 
      ON local_transaction_splits(transaction_id)
    ''');
  }

  Future<void> _createInvestmentTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_investment_holdings (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        symbol TEXT NOT NULL,
        name TEXT NOT NULL,
        asset_type TEXT NOT NULL,
        shares_quantity REAL NOT NULL,
        avg_buy_price REAL NOT NULL,
        currency TEXT NOT NULL DEFAULT 'IDR',
        pocket_id INTEGER,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_inv_holdings_user
      ON local_investment_holdings(user_id)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_investment_transactions (
        id TEXT PRIMARY KEY,
        holding_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        type TEXT NOT NULL,
        date TEXT NOT NULL,
        quantity REAL NOT NULL,
        price_per_unit REAL NOT NULL,
        fee REAL NOT NULL DEFAULT 0.0,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_inv_tx_holding
      ON local_investment_transactions(holding_id, date DESC)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_investment_watchlist (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        symbol TEXT NOT NULL,
        name TEXT NOT NULL,
        asset_type TEXT NOT NULL,
        target_buy_price REAL,
        target_sell_price REAL,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        alert_triggered INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        currency TEXT NOT NULL DEFAULT 'IDR',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_inv_watchlist_user
      ON local_investment_watchlist(user_id)
    ''');
  }

  /// Initialize with an in-memory database (useful for unit and integration testing)
  Future<void> initInMemory() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = await _initDatabase(inMemory: true);
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }

  @visibleForTesting
  Future<void> initAtDirectory(String directory) async {
    await close();
    _database = await _initDatabase(customPath: directory);
  }
}
