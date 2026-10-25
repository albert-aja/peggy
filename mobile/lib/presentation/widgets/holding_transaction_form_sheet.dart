import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:peggy/data/models/investment_models.dart';
import 'package:peggy/domain/services/investment_portfolio_service.dart';

/// Modal bottom sheet for logging a new asset position or adding a Buy/Sell lot transaction.
class HoldingTransactionFormSheet extends StatefulWidget {
  final InvestmentHolding? existingHolding;
  final LotTransactionType initialType;

  const HoldingTransactionFormSheet({
    super.key,
    this.existingHolding,
    this.initialType = LotTransactionType.buy,
  });

  @override
  State<HoldingTransactionFormSheet> createState() => _HoldingTransactionFormSheetState();
}

class _HoldingTransactionFormSheetState extends State<HoldingTransactionFormSheet> {
  final InvestmentPortfolioService _service = InvestmentPortfolioService();
  final _formKey = GlobalKey<FormState>();

  late LotTransactionType _transactionType;
  late AssetType _selectedAssetType;
  String _selectedCurrency = 'IDR';

  final TextEditingController _symbolController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _feeController = TextEditingController(text: '0');
  final TextEditingController _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _transactionType = widget.initialType;

    if (widget.existingHolding != null) {
      final h = widget.existingHolding!;
      _symbolController.text = h.symbol;
      _nameController.text = h.name;
      _selectedAssetType = h.assetType;
      _selectedCurrency = h.currency;
      _priceController.text = h.avgBuyPrice.toStringAsFixed(2);
    } else {
      _selectedAssetType = AssetType.stock;
    }
  }

  @override
  void dispose() {
    _symbolController.dispose();
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _feeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onCatalogItemSelected(AssetCatalogItem item) {
    HapticFeedback.selectionClick();
    setState(() {
      _symbolController.text = item.symbol;
      _nameController.text = item.name;
      _selectedAssetType = item.assetType;
      _selectedCurrency = item.currency;
      _priceController.text = item.defaultPrice.toStringAsFixed(2);
    });
  }

  double get _currentQuantity => double.tryParse(_quantityController.text) ?? 0.0;
  double get _currentPrice => double.tryParse(_priceController.text) ?? 0.0;
  double get _currentFee => double.tryParse(_feeController.text) ?? 0.0;

  double get _computedTotalNominal {
    if (_transactionType == LotTransactionType.buy) {
      return (_currentQuantity * _currentPrice) + _currentFee;
    } else {
      return (_currentQuantity * _currentPrice) - _currentFee;
    }
  }

  double? get _projectedNewAvgCost {
    if (widget.existingHolding == null) return _currentPrice;
    if (_transactionType != LotTransactionType.buy) return widget.existingHolding!.avgBuyPrice;

    final oldCost = widget.existingHolding!.sharesQuantity * widget.existingHolding!.avgBuyPrice;
    final newCost = (_currentQuantity * _currentPrice) + _currentFee;
    final totalShares = widget.existingHolding!.sharesQuantity + _currentQuantity;
    if (totalShares <= 0) return 0.0;
    return (oldCost + newCost) / totalShares;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.mediumImpact();

    setState(() => _isSaving = true);

    try {
      final symbol = _symbolController.text.trim().toUpperCase();
      final name = _nameController.text.trim().isEmpty ? symbol : _nameController.text.trim();
      final quantity = _currentQuantity;
      final price = _currentPrice;
      final fee = _currentFee;
      final notes = _notesController.text.trim().isEmpty ? null : _notesController.text.trim();

      if (widget.existingHolding != null) {
        // Record lot against existing holding
        final lotTx = InvestmentLotTransaction(
          id: 'lot_${DateTime.now().millisecondsSinceEpoch}',
          holdingId: widget.existingHolding!.id,
          userId: widget.existingHolding!.userId,
          type: _transactionType,
          date: _selectedDate,
          quantity: quantity,
          pricePerUnit: price,
          fee: fee,
          notes: notes,
          createdAt: DateTime.now(),
        );

        await _service.recordLotTransaction(lotTx, holding: widget.existingHolding!);
      } else {
        // Create new holding with first buy lot
        final now = DateTime.now();
        final newHolding = InvestmentHolding(
          id: 'holding_${DateTime.now().millisecondsSinceEpoch}',
          userId: 'default_user',
          symbol: symbol,
          name: name,
          assetType: _selectedAssetType,
          sharesQuantity: quantity,
          avgBuyPrice: price,
          currency: _selectedCurrency,
          notes: notes,
          createdAt: now,
          updatedAt: now,
        );

        await _service.saveHolding(newHolding);

        final initialLot = InvestmentLotTransaction(
          id: 'lot_${DateTime.now().millisecondsSinceEpoch}',
          holdingId: newHolding.id,
          userId: newHolding.userId,
          type: LotTransactionType.buy,
          date: _selectedDate,
          quantity: quantity,
          pricePerUnit: price,
          fee: fee,
          notes: notes,
          createdAt: now,
        );
        await _service.recordLotTransaction(initialLot, holding: newHolding);
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.existingHolding != null
                        ? 'Successfully logged ${_transactionType.label} lot for $symbol'
                        : 'Added $symbol to investment portfolio',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text('Error saving holding: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFmt = NumberFormat.currency(
      locale: 'id_ID',
      symbol: _selectedCurrency == 'IDR' ? 'Rp ' : r'$ ',
      decimalDigits: _selectedCurrency == 'IDR' ? 0 : 2,
    );

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E293B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Drag Handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.existingHolding != null
                            ? 'Record Lot: ${widget.existingHolding!.symbol}'
                            : 'Add Asset Holding',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.existingHolding != null
                            ? 'Update position with buy or sell lot'
                            : 'Track stock, crypto, fund or gold in portfolio',
                        style: const TextStyle(fontSize: 13, color: Colors.white60),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Lot Type Segmented Control (Buy / Sell)
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _transactionType = LotTransactionType.buy);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _transactionType == LotTransactionType.buy
                                ? const Color(0xFF10B981)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Buy / Accumulate',
                            style: TextStyle(
                              color: _transactionType == LotTransactionType.buy
                                  ? Colors.white
                                  : Colors.white60,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (widget.existingHolding != null)
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _transactionType = LotTransactionType.sell);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _transactionType == LotTransactionType.sell
                                  ? const Color(0xFFEF4444)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Sell / Liquidate',
                              style: TextStyle(
                                color: _transactionType == LotTransactionType.sell
                                    ? Colors.white
                                    : Colors.white60,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Catalog Quick-Pills (if creating new holding)
              if (widget.existingHolding == null) ...[
                const Text(
                  'Quick Select Popular Asset:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white70),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: InvestmentPortfolioService.presetCatalog.take(7).map((item) {
                      final isSelected = _symbolController.text.toUpperCase() == item.symbol;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          avatar: Icon(item.assetType.icon, size: 14, color: item.assetType.color),
                          label: Text(item.symbol),
                          backgroundColor: isSelected ? item.assetType.color.withOpacity(0.25) : const Color(0xFF0F172A),
                          side: BorderSide(
                            color: isSelected ? item.assetType.color : Colors.white12,
                          ),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          onPressed: () => _onCatalogItemSelected(item),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Symbol & Asset Class Row
              if (widget.existingHolding == null) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _symbolController,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: 'Symbol / Ticker *',
                          labelStyle: const TextStyle(color: Colors.white70),
                          hintText: 'e.g. BBCA, BTC',
                          hintStyle: const TextStyle(color: Colors.white24),
                          filled: true,
                          fillColor: const Color(0xFF0F172A),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: DropdownButtonFormField<AssetType>(
                        value: _selectedAssetType,
                        dropdownColor: const Color(0xFF0F172A),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Class',
                          labelStyle: const TextStyle(color: Colors.white70),
                          filled: true,
                          fillColor: const Color(0xFF0F172A),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: AssetType.values.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Row(
                              children: [
                                Icon(type.icon, color: type.color, size: 16),
                                const SizedBox(width: 8),
                                Text(type.shortLabel, style: const TextStyle(fontSize: 13)),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedAssetType = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Asset Name (Optional)',
                    labelStyle: const TextStyle(color: Colors.white70),
                    hintText: 'e.g. Bank Central Asia Tbk',
                    hintStyle: const TextStyle(color: Colors.white24),
                    filled: true,
                    fillColor: const Color(0xFF0F172A),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Quantity & Unit Price Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Quantity / Units *',
                        labelStyle: const TextStyle(color: Colors.white70),
                        hintText: 'e.g. 500 or 0.025',
                        hintStyle: const TextStyle(color: Colors.white24),
                        filled: true,
                        fillColor: const Color(0xFF0F172A),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (val) {
                        final numVal = double.tryParse(val ?? '');
                        if (numVal == null || numVal <= 0) return 'Must be > 0';
                        if (widget.existingHolding != null &&
                            _transactionType == LotTransactionType.sell &&
                            numVal > widget.existingHolding!.sharesQuantity) {
                          return 'Exceeds held qty (${widget.existingHolding!.sharesQuantity})';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Price / Unit ($_selectedCurrency) *',
                        labelStyle: const TextStyle(color: Colors.white70),
                        hintText: 'e.g. 10150',
                        hintStyle: const TextStyle(color: Colors.white24),
                        filled: true,
                        fillColor: const Color(0xFF0F172A),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (val) {
                        final numVal = double.tryParse(val ?? '');
                        if (numVal == null || numVal <= 0) return 'Must be > 0';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Transaction Fee & Date Row
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _feeController,
                      style: const TextStyle(color: Colors.white),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Fee / Brokerage ($_selectedCurrency)',
                        labelStyle: const TextStyle(color: Colors.white70),
                        filled: true,
                        fillColor: const Color(0xFF0F172A),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(const Duration(days: 1)),
                        );
                        if (picked != null) setState(() => _selectedDate = picked);
                      },
                      child: Container(
                        height: 58,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text('Date', style: TextStyle(color: Colors.white70, fontSize: 11)),
                                Text(
                                  DateFormat('dd MMM yyyy').format(_selectedDate),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const Icon(Icons.calendar_today_rounded, color: Colors.white60, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Live Mathematical Summary Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _transactionType == LotTransactionType.buy
                        ? const Color(0xFF10B981).withOpacity(0.3)
                        : const Color(0xFFEF4444).withOpacity(0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _transactionType == LotTransactionType.buy
                              ? 'Total Capital Outlay:'
                              : 'Total Net Proceeds:',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        Text(
                          currencyFmt.format(_computedTotalNominal),
                          style: TextStyle(
                            color: _transactionType == LotTransactionType.buy
                                ? const Color(0xFF10B981)
                                : const Color(0xFFEF4444),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    if (widget.existingHolding != null && _projectedNewAvgCost != null) ...[
                      const Divider(color: Colors.white12, height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Projected Weighted Avg Price:',
                            style: TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                          Text(
                            currencyFmt.format(_projectedNewAvgCost!),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _transactionType == LotTransactionType.buy
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isSaving ? null : _submit,
                      child: _isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              widget.existingHolding != null
                                  ? 'Record ${_transactionType.label} Lot'
                                  : 'Save Asset to Portfolio',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
