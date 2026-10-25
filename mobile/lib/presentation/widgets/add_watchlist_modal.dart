import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:peggy/data/models/investment_models.dart';
import 'package:peggy/domain/services/investment_portfolio_service.dart';

/// Modal dialog / sheet to search and add an asset to the user's Watchlist with target alerts.
class AddWatchlistModal extends StatefulWidget {
  final WatchlistItem? existingItem;

  const AddWatchlistModal({super.key, this.existingItem});

  @override
  State<AddWatchlistModal> createState() => _AddWatchlistModalState();
}

class _AddWatchlistModalState extends State<AddWatchlistModal> {
  final InvestmentPortfolioService _service = InvestmentPortfolioService();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _symbolController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _targetBuyController = TextEditingController();
  final TextEditingController _targetSellController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  AssetType _selectedAssetType = AssetType.stock;
  String _selectedCurrency = 'IDR';
  bool _isPinned = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingItem != null) {
      final item = widget.existingItem!;
      _symbolController.text = item.symbol;
      _nameController.text = item.name;
      _selectedAssetType = item.assetType;
      _selectedCurrency = item.currency;
      _isPinned = item.isPinned;
      if (item.targetBuyPrice != null) {
        _targetBuyController.text = item.targetBuyPrice!.toStringAsFixed(2);
      }
      if (item.targetSellPrice != null) {
        _targetSellController.text = item.targetSellPrice!.toStringAsFixed(2);
      }
      if (item.notes != null) _notesController.text = item.notes!;
    }
  }

  @override
  void dispose() {
    _symbolController.dispose();
    _nameController.dispose();
    _targetBuyController.dispose();
    _targetSellController.dispose();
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
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.mediumImpact();

    setState(() => _isSaving = true);

    try {
      final symbol = _symbolController.text.trim().toUpperCase();
      final name = _nameController.text.trim().isEmpty ? symbol : _nameController.text.trim();
      final targetBuy = double.tryParse(_targetBuyController.text.trim());
      final targetSell = double.tryParse(_targetSellController.text.trim());
      final notes = _notesController.text.trim().isEmpty ? null : _notesController.text.trim();

      final item = WatchlistItem(
        id: widget.existingItem?.id ?? 'watch_${DateTime.now().millisecondsSinceEpoch}',
        userId: 'default_user',
        symbol: symbol,
        name: name,
        assetType: _selectedAssetType,
        targetBuyPrice: targetBuy,
        targetSellPrice: targetSell,
        isPinned: _isPinned,
        notes: notes,
        currency: _selectedCurrency,
        createdAt: widget.existingItem?.createdAt ?? DateTime.now(),
      );

      await _service.addToWatchlist(item);

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            content: Row(
              children: [
                const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                const SizedBox(width: 10),
                Text('Added $symbol to Watchlist', style: const TextStyle(fontWeight: FontWeight.bold)),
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
            content: Text('Error updating watchlist: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
              // Drag bar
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

              // Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.existingItem != null ? 'Edit Watchlist Item' : 'Add to Watchlist',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Monitor target price levels & receive alerts',
                        style: TextStyle(fontSize: 13, color: Colors.white60),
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

              // Quick Catalog Chips
              if (widget.existingItem == null) ...[
                const Text(
                  'Quick Select Popular Asset:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white70),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: InvestmentPortfolioService.presetCatalog.map((item) {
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

              // Symbol and Asset Type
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
                        labelText: 'Symbol *',
                        labelStyle: const TextStyle(color: Colors.white70),
                        hintText: 'e.g. BBRI, BTC',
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
                        labelText: 'Asset Type',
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

              // Name
              TextFormField(
                controller: _nameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Asset Name (Optional)',
                  labelStyle: const TextStyle(color: Colors.white70),
                  filled: true,
                  fillColor: const Color(0xFF0F172A),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // Target Price Alert Thresholds
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.notifications_active_rounded, color: Colors.amberAccent, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Price Alert Thresholds',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Peggy alerts you when price drops below target buy or rises above target sell.',
                      style: TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _targetBuyController,
                            style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Target Buy (Dip)',
                              labelStyle: const TextStyle(color: Color(0xFF10B981), fontSize: 12),
                              hintText: 'e.g. 4700',
                              hintStyle: const TextStyle(color: Colors.white24),
                              filled: true,
                              fillColor: const Color(0xFF1E293B),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _targetSellController,
                            style: const TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Target Sell (Peak)',
                              labelStyle: const TextStyle(color: Color(0xFFEF4444), fontSize: 12),
                              hintText: 'e.g. 6000',
                              hintStyle: const TextStyle(color: Colors.white24),
                              filled: true,
                              fillColor: const Color(0xFF1E293B),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Pin Switch
              SwitchListTile(
                title: const Text('Pin to Top Watchlist', style: TextStyle(color: Colors.white, fontSize: 14)),
                subtitle: const Text('Highlight on dashboard and top carousel', style: TextStyle(color: Colors.white60, fontSize: 12)),
                value: _isPinned,
                activeColor: Colors.amberAccent,
                contentPadding: EdgeInsets.zero,
                onChanged: (val) => setState(() => _isPinned = val),
              ),
              const SizedBox(height: 20),

              // Submit Buttons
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
                        backgroundColor: const Color(0xFF3B82F6),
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
                          : const Text(
                              'Save Watchlist Item',
                              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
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
