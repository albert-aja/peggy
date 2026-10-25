import 'package:uuid/uuid.dart';
import 'package:peggy/data/datasources/local/local_bill_split_repository.dart';
import 'package:peggy/data/models/bill_split.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/dynamic_qris_generator_service.dart';
import 'package:peggy/domain/services/shared_wallet_service.dart';
import 'package:peggy/domain/services/supabase_auth_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

/// Central domain service handling Multi-Payer Bill Splitting,
/// tax & service charge calculations, balance minimization,
/// Dynamic QRIS generation, and ledger synchronization.
class BillSplitterService {
  static final BillSplitterService _instance = BillSplitterService._internal();

  final IBillSplitRepository _repository;
  final DynamicQrisGeneratorService _qrisGenerator;
  final TransactionService _txService;
  final SharedWalletService _sharedWalletService;
  final SupabaseAuthService _authService;

  factory BillSplitterService({
    IBillSplitRepository? repository,
    DynamicQrisGeneratorService? qrisGenerator,
    TransactionService? txService,
    SharedWalletService? sharedWalletService,
    SupabaseAuthService? authService,
  }) {
    if (repository != null ||
        qrisGenerator != null ||
        txService != null ||
        sharedWalletService != null ||
        authService != null) {
      return BillSplitterService._custom(
        repository ?? LocalBillSplitRepository(),
        qrisGenerator ?? DynamicQrisGeneratorService(),
        txService ?? TransactionService(),
        sharedWalletService ?? SharedWalletService(),
        authService ?? SupabaseAuthService(),
      );
    }
    return _instance;
  }

  BillSplitterService._internal()
      : _repository = LocalBillSplitRepository(),
        _qrisGenerator = DynamicQrisGeneratorService(),
        _txService = TransactionService(),
        _sharedWalletService = SharedWalletService(),
        _authService = SupabaseAuthService();

  BillSplitterService._custom(
    this._repository,
    this._qrisGenerator,
    this._txService,
    this._sharedWalletService,
    this._authService,
  );

  /// Performs comprehensive bill splitting calculation and debt minimization
  BillSplitSession calculateSplit(BillSplitSession session) {
    final participants = session.participants;
    if (participants.isEmpty) return session;

    final items = session.items;
    final splitMethod = session.splitMethod;
    final taxConfig = session.taxConfig;

    // 1. Calculate Items Subtotal & Raw Subtotals per Participant
    double subtotal = 0.0;
    final Map<String, double> participantSubtotals = {
      for (final p in participants) p.id: 0.0,
    };

    if (splitMethod == SplitMethod.itemized) {
      for (final item in items) {
        final double itemTotal = item.totalPrice;
        subtotal += itemTotal;

        final assigned = item.assignedParticipantIds.isEmpty
            ? participants.map((p) => p.id).toList() // Shared by all
            : item.assignedParticipantIds;

        final double perPersonCost = assigned.isNotEmpty
            ? itemTotal / assigned.length
            : 0.0;

        for (final pId in assigned) {
          if (participantSubtotals.containsKey(pId)) {
            participantSubtotals[pId] =
                (participantSubtotals[pId] ?? 0.0) + perPersonCost;
          }
        }
      }
    } else if (splitMethod == SplitMethod.equal) {
      subtotal = items.fold(0.0, (sum, i) => sum + i.totalPrice);
      final double equalShare = participants.isNotEmpty
          ? subtotal / participants.length
          : 0.0;
      for (final p in participants) {
        participantSubtotals[p.id] = equalShare;
      }
    } else if (splitMethod == SplitMethod.shares) {
      subtotal = items.fold(0.0, (sum, i) => sum + i.totalPrice);
      final double totalShares = participants.fold(
        0.0,
        (sum, p) => sum + (p.shareRatio > 0 ? p.shareRatio : 1.0),
      );
      for (final p in participants) {
        final double ratio = p.shareRatio > 0 ? p.shareRatio : 1.0;
        participantSubtotals[p.id] = totalShares > 0
            ? subtotal * (ratio / totalShares)
            : 0.0;
      }
    } else if (splitMethod == SplitMethod.exact) {
      subtotal = items.fold(0.0, (sum, i) => sum + i.totalPrice);
      for (final p in participants) {
        participantSubtotals[p.id] = p.exactAmount ?? 0.0;
      }
    } else if (splitMethod == SplitMethod.percentage) {
      subtotal = items.fold(0.0, (sum, i) => sum + i.totalPrice);
      for (final p in participants) {
        final pct = p.percentage ?? (100.0 / participants.length);
        participantSubtotals[p.id] = subtotal * (pct / 100.0);
      }
    }

    // 2. Discount Calculation
    final double flatDiscount = taxConfig.discountAmount;
    final double percentDiscount = subtotal * (taxConfig.discountPercent / 100.0);
    double totalDiscount = flatDiscount + percentDiscount;
    if (totalDiscount > subtotal) totalDiscount = subtotal;

    final double taxableBase = (subtotal - totalDiscount) > 0
        ? (subtotal - totalDiscount)
        : 0.0;

    // 3. Service Charge & Tax Calculation (Indonesian Standard: Tax on Base + Service)
    final double serviceAmount = taxableBase * (taxConfig.servicePercent / 100.0);
    final double taxAmount =
        (taxableBase + serviceAmount) * (taxConfig.taxPercent / 100.0);
    final double tipAmount = taxConfig.tipAmount;

    // 4. Grand Total
    final double grandTotal =
        subtotal - totalDiscount + serviceAmount + taxAmount + tipAmount;

    // 5. Distribute Tax, Service, Tip, and Discount among Participants
    final List<ParticipantShare> calculatedShares = [];
    final int numParticipants = participants.length;

    for (final p in participants) {
      final double pSubtotal = participantSubtotals[p.id] ?? 0.0;
      final double weight = subtotal > 0
          ? pSubtotal / subtotal
          : (1.0 / numParticipants);

      double pTax = 0.0;
      double pService = 0.0;
      double pDiscount = 0.0;
      double pTip = 0.0;

      if (taxConfig.distributionMethod == TaxDistributionMethod.proportional) {
        pTax = taxAmount * weight;
        pService = serviceAmount * weight;
        pDiscount = totalDiscount * weight;
        pTip = tipAmount / numParticipants; // Tip shared equally
      } else {
        pTax = taxAmount / numParticipants;
        pService = serviceAmount / numParticipants;
        pDiscount = totalDiscount / numParticipants;
        pTip = tipAmount / numParticipants;
      }

      final double rawTotal = pSubtotal + pTax + pService + pTip - pDiscount;

      // Apply Rounding Rule
      final double roundedTotal = _applyRounding(rawTotal, taxConfig.roundingRule);
      final double delta = roundedTotal - rawTotal;

      // Net balance: what they paid upfront minus what they owe
      final double netBalance = p.paidUpfront - roundedTotal;

      calculatedShares.add(
        ParticipantShare(
          participantId: p.id,
          participantName: p.name,
          itemsSubtotal: pSubtotal,
          taxShare: pTax,
          serviceShare: pService,
          tipShare: pTip,
          discountShare: pDiscount,
          rawTotalShare: rawTotal,
          finalShare: roundedTotal,
          roundingDelta: delta,
          paidUpfront: p.paidUpfront,
          netBalance: netBalance,
        ),
      );
    }

    // 6. Greedy Settlement Debt Minimizer Algorithm
    // Matches largest debtor with largest creditor to minimize total transactions
    final List<SettlementDebt> settlementDebts = _computeMinimizedDebts(
      calculatedShares,
      session,
    );

    final double totalUpfront = participants.fold(
      0.0,
      (sum, p) => sum + p.paidUpfront,
    );

    return session.copyWith(
      subtotal: subtotal,
      discountTotal: totalDiscount,
      serviceTotal: serviceAmount,
      taxTotal: taxAmount,
      tipTotal: tipAmount,
      grandTotal: grandTotal,
      totalPaidUpfront: totalUpfront,
      shares: calculatedShares,
      settlementDebts: settlementDebts,
      updatedAt: DateTime.now(),
    );
  }

  /// Greedy Debt Minimization algorithm
  List<SettlementDebt> _computeMinimizedDebts(
    List<ParticipantShare> shares,
    BillSplitSession session,
  ) {
    // Separate into creditors (positive net balance) and debtors (negative net balance)
    final List<_BalanceNode> creditors = [];
    final List<_BalanceNode> debtors = [];

    for (final s in shares) {
      if (s.netBalance > 0.01) {
        creditors.add(_BalanceNode(s.participantId, s.participantName, s.netBalance));
      } else if (s.netBalance < -0.01) {
        debtors.add(_BalanceNode(s.participantId, s.participantName, s.netBalance.abs()));
      }
    }

    // Sort creditors descending, debtors descending
    creditors.sort((a, b) => b.balance.compareTo(a.balance));
    debtors.sort((a, b) => b.balance.compareTo(a.balance));

    final List<SettlementDebt> debts = [];
    int credIdx = 0;
    int debIdx = 0;

    while (credIdx < creditors.length && debIdx < debtors.length) {
      final creditor = creditors[credIdx];
      final debtor = debtors[debIdx];

      final double settleAmount = creditor.balance < debtor.balance
          ? creditor.balance
          : debtor.balance;

      if (settleAmount > 0.01) {
        final String debtId = 'debt_${const Uuid().v4().substring(0, 8)}';
        final String refCode =
            'PEGGY-${session.id.substring(0, session.id.length > 4 ? 4 : session.id.length).toUpperCase()}-${debtor.name.split(' ').first.toUpperCase()}';

        // Check if there was an existing debt that was already settled
        final existingDebt = session.settlementDebts.firstWhere(
          (d) =>
              d.fromParticipantId == debtor.id && d.toParticipantId == creditor.id,
          orElse: () => SettlementDebt(
            id: debtId,
            fromParticipantId: debtor.id,
            fromName: debtor.name,
            toParticipantId: creditor.id,
            toName: creditor.name,
            amount: settleAmount,
          ),
        );

        final debtObj = SettlementDebt(
          id: existingDebt.id,
          fromParticipantId: debtor.id,
          fromName: debtor.name,
          toParticipantId: creditor.id,
          toName: creditor.name,
          amount: settleAmount,
          isSettled: existingDebt.isSettled,
          settledAt: existingDebt.settledAt,
          referenceCode: refCode,
        );

        // Generate Dynamic QRIS payload specifically for this debt
        final qrisRes = _qrisGenerator.generateSettlementQris(
          debt: debtObj,
          session: session,
        );

        debts.add(debtObj.copyWith(qrisPayload: qrisRes.rawQris));
      }

      creditor.balance -= settleAmount;
      debtor.balance -= settleAmount;

      if (creditor.balance <= 0.01) credIdx++;
      if (debtor.balance <= 0.01) debIdx++;
    }

    return debts;
  }

  /// Rounding helper
  double _applyRounding(double value, BillRoundingRule rule) {
    switch (rule) {
      case BillRoundingRule.none:
        return value;
      case BillRoundingRule.nearest100:
        return (value / 100).round() * 100.0;
      case BillRoundingRule.nearest500:
        return (value / 500).round() * 500.0;
      case BillRoundingRule.nearest1000:
        return (value / 1000).round() * 1000.0;
    }
  }

  // ─── Persistence & Session Management ──────────────────────────────────────

  Future<void> saveSession(BillSplitSession session) async {
    final calculated = calculateSplit(session);
    await _repository.saveSession(calculated);
  }

  Future<List<BillSplitSession>> getSessions() async {
    final userId = _authService.currentUserId ?? 'user_default';
    final sessions = await _repository.getSessions(userId);
    if (sessions.isEmpty) {
      // Initialize with preset samples for preview
      for (final p in getPresetSessions()) {
        await _repository.saveSession(p);
      }
      return await _repository.getSessions(userId);
    }
    return sessions;
  }

  Future<BillSplitSession?> getSessionById(String id) async {
    return await _repository.getSessionById(id);
  }

  Future<void> deleteSession(String id) async {
    await _repository.deleteSession(id);
  }

  Future<void> toggleDebtSettlement(
    String sessionId,
    String debtId,
    bool isSettled,
  ) async {
    await _repository.updateDebtSettlementStatus(sessionId, debtId, isSettled);
  }

  /// Post bill split transaction to Peggy personal expense ledger
  Future<Transaction?> logSessionToPeggyLedger(
    BillSplitSession session, {
    int? pocketId,
    String? category,
  }) async {
    await _txService.initialize();

    // Determine host share or full bill
    final double amountToLog = session.grandTotal;
    final String txId = 'tx_${DateTime.now().millisecondsSinceEpoch}';

    final tx = Transaction(
      id: txId,
      title: 'Dining Split: ${session.title}',
      amount: amountToLog,
      type: TransactionType.expense,
      category: category ?? 'Food & Drink',
      pocketId: pocketId,
      date: session.date,
      description:
          'Bill split with ${session.participants.length} people. Host: ${session.hostName}. Split method: ${session.splitMethod.name.toUpperCase()}.',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await _txService.addTransaction(tx);
    return tx;
  }

  /// Post bill split transaction to a Shared Wallet pool
  Future<void> logSessionToSharedWallet(
    BillSplitSession session,
    String sharedWalletId,
  ) async {
    await _sharedWalletService.getSharedWallets();
    await _sharedWalletService.recordSharedExpense(
      walletId: sharedWalletId,
      amount: session.grandTotal,
      title: 'Dining Split: ${session.title}',
    );
  }

  // ─── Realistic Starter Preset Sessions ─────────────────────────────────────

  List<BillSplitSession> getPresetSessions() {
    final userId = _authService.currentUserId ?? 'user_default';
    final now = DateTime.now();

    // Preset 1: Sushi Tei Plaza Indonesia (4 People, Itemized, 11% PPN + 5% Service)
    final session1 = BillSplitSession(
      id: 'session_sushi_tei_preset',
      userId: userId,
      title: 'Sushi Tei Plaza Indonesia',
      date: now.subtract(const Duration(days: 1, hours: 2)),
      currency: 'IDR',
      merchantName: 'Sushi Tei Plaza Indonesia',
      hostName: 'You (Alex)',
      payeeNmid: 'ID1020039201940',
      acquirerCode: 'BCA',
      merchantCity: 'JAKARTA',
      postalCode: '10310',
      splitMethod: SplitMethod.itemized,
      taxConfig: const TaxAndServiceConfig(
        taxPercent: 11.0,
        servicePercent: 5.0,
        distributionMethod: TaxDistributionMethod.proportional,
        roundingRule: BillRoundingRule.nearest100,
      ),
      participants: [
        const BillParticipant(
          id: 'p_alex',
          name: 'You (Alex)',
          paidUpfront: 585000.0, // Alex paid the full bill upfront
          phone: '+628129840192',
          avatarInitials: 'AL',
        ),
        const BillParticipant(
          id: 'p_sarah',
          name: 'Sarah Jenkins',
          paidUpfront: 0.0,
          phone: '+628123456789',
          avatarInitials: 'SJ',
        ),
        const BillParticipant(
          id: 'p_budi',
          name: 'Budi Santoso',
          paidUpfront: 0.0,
          phone: '+628189876543',
          avatarInitials: 'BS',
        ),
        const BillParticipant(
          id: 'p_dewi',
          name: 'Dewi Lestari',
          paidUpfront: 0.0,
          phone: '+628176543210',
          avatarInitials: 'DL',
        ),
      ],
      items: const [
        BillItem(
          id: 'item_1',
          name: 'Salmon Sashimi 5pcs',
          price: 75000.0,
          quantity: 2,
          assignedParticipantIds: ['p_alex', 'p_sarah'],
        ),
        BillItem(
          id: 'item_2',
          name: 'Wagyu Beef Donburi',
          price: 135000.0,
          quantity: 1,
          assignedParticipantIds: ['p_budi'],
        ),
        BillItem(
          id: 'item_3',
          name: 'Dragon Roll Sushi',
          price: 95000.0,
          quantity: 1,
          assignedParticipantIds: ['p_dewi'],
        ),
        BillItem(
          id: 'item_4',
          name: 'Crispy Salmon Skin',
          price: 45000.0,
          quantity: 1,
          assignedParticipantIds: [], // Shared by everyone
        ),
        BillItem(
          id: 'item_5',
          name: 'Cold Ocha Green Tea',
          price: 15000.0,
          quantity: 4,
          assignedParticipantIds: ['p_alex', 'p_sarah', 'p_budi', 'p_dewi'],
        ),
      ],
      createdAt: now.subtract(const Duration(days: 1)),
      updatedAt: now.subtract(const Duration(days: 1)),
    );

    // Preset 2: Villa Puncak Weekend (6 People, Multi-Payer Alex & Sarah, Equal Split)
    final session2 = BillSplitSession(
      id: 'session_villa_puncak_preset',
      userId: userId,
      title: 'Puncak Villa & BBQ Weekend',
      date: now.subtract(const Duration(days: 3)),
      currency: 'IDR',
      merchantName: 'Villa Danau Indah Puncak',
      hostName: 'You (Alex)',
      payeeNmid: 'ID1020048192031',
      acquirerCode: 'MANDIRI',
      merchantCity: 'BOGOR',
      postalCode: '16750',
      splitMethod: SplitMethod.equal,
      taxConfig: const TaxAndServiceConfig(
        taxPercent: 0.0,
        servicePercent: 0.0,
        tipAmount: 50000.0,
        roundingRule: BillRoundingRule.nearest1000,
      ),
      participants: [
        const BillParticipant(
          id: 'p_alex',
          name: 'You (Alex)',
          paidUpfront: 1800000.0, // Paid villa deposit
          avatarInitials: 'AL',
        ),
        const BillParticipant(
          id: 'p_sarah',
          name: 'Sarah Jenkins',
          paidUpfront: 650000.0, // Paid BBQ groceries
          avatarInitials: 'SJ',
        ),
        const BillParticipant(
          id: 'p_david',
          name: 'David Tan',
          paidUpfront: 0.0,
          avatarInitials: 'DT',
        ),
        const BillParticipant(
          id: 'p_citra',
          name: 'Citra Kirana',
          paidUpfront: 0.0,
          avatarInitials: 'CK',
        ),
        const BillParticipant(
          id: 'p_reza',
          name: 'Reza Rahardian',
          paidUpfront: 0.0,
          avatarInitials: 'RR',
        ),
        const BillParticipant(
          id: 'p_maya',
          name: 'Maya Putri',
          paidUpfront: 0.0,
          avatarInitials: 'MP',
        ),
      ],
      items: const [
        BillItem(
          id: 'item_villa',
          name: 'Villa Rental (2 Nights)',
          price: 1800000.0,
          quantity: 1,
        ),
        BillItem(
          id: 'item_bbq',
          name: 'BBQ Meat, Charcoal & Drinks',
          price: 650000.0,
          quantity: 1,
        ),
      ],
      createdAt: now.subtract(const Duration(days: 3)),
      updatedAt: now.subtract(const Duration(days: 3)),
    );

    return [
      calculateSplit(session1),
      calculateSplit(session2),
    ];
  }
}

class _BalanceNode {
  final String id;
  final String name;
  double balance;

  _BalanceNode(this.id, this.name, this.balance);
}
