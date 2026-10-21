import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/services/creature_catalogue.dart';

class AquascapeStorage extends ChangeNotifier {
  static final AquascapeStorage _instance = AquascapeStorage._internal();
  factory AquascapeStorage() => _instance;
  AquascapeStorage._internal();

  static const String _prefKeyPearls = 'aquascape_pearls_v1';
  static const String _prefKeyCoins = 'aquascape_coins_v1';
  static const String _prefKeyOwnedCreatures = 'aquascape_owned_creatures_v1';

  int _pearls = 60; // Starter pearls
  int _coins = 650;  // Starter coins
  final Map<String, AquascapeCreatureItem> _ownedCreatures = {};
  bool _isInitialized = false;

  int get pearls => _pearls;
  int get coins => _coins;
  List<AquascapeCreatureItem> get ownedCreatures => _ownedCreatures.values.toList();

  Future<void> initialize() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    _pearls = prefs.getInt(_prefKeyPearls) ?? 60;
    _coins = prefs.getInt(_prefKeyCoins) ?? 650;

    final ownedJsonStr = prefs.getString(_prefKeyOwnedCreatures);
    if (ownedJsonStr != null && ownedJsonStr.isNotEmpty) {
      try {
        final List<dynamic> list = jsonDecode(ownedJsonStr);
        for (final item in list) {
          final id = item['id'] as String;
          final catItem = CreatureCatalogue.findById(id);
          if (catItem != null) {
            _ownedCreatures[id] = catItem.copyWith(
              isUnlocked: true,
              quantity: item['quantity'] as int? ?? 1,
              happiness: item['happiness'] as int? ?? 100,
              customX: (item['customX'] as num?)?.toDouble(),
              customY: (item['customY'] as num?)?.toDouble(),
            );
          }
        }
      } catch (_) {
        _seedDefaults();
      }
    } else {
      _seedDefaults();
    }

    _isInitialized = true;
    notifyListeners();
  }

  void _seedDefaults() {
    _ownedCreatures.clear();
    for (final starter in CreatureCatalogue.defaultStarters) {
      _ownedCreatures[starter.id] = starter.copyWith(
        isUnlocked: true,
        quantity: 1,
        happiness: 100,
      );
    }
  }

  bool isOwned(String creatureId) => _ownedCreatures.containsKey(creatureId);

  int getOwnedQuantity(String creatureId) =>
      _ownedCreatures[creatureId]?.quantity ?? 0;

  bool canAffordWithPearls(AquascapeCreatureItem item) => _pearls >= item.pearlCost;
  bool canAffordWithCoins(AquascapeCreatureItem item) => _coins >= item.coinCost;

  /// Adopt / Buy creature using Pearls
  bool purchaseWithPearls(AquascapeCreatureItem item) {
    if (_pearls < item.pearlCost) return false;
    _pearls -= item.pearlCost;

    if (_ownedCreatures.containsKey(item.id)) {
      final existing = _ownedCreatures[item.id]!;
      _ownedCreatures[item.id] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      _ownedCreatures[item.id] = item.copyWith(isUnlocked: true, quantity: 1, happiness: 100);
    }

    _save();
    notifyListeners();
    return true;
  }

  /// Adopt / Buy creature using Coins
  bool purchaseWithCoins(AquascapeCreatureItem item) {
    if (_coins < item.coinCost) return false;
    _coins -= item.coinCost;

    if (_ownedCreatures.containsKey(item.id)) {
      final existing = _ownedCreatures[item.id]!;
      _ownedCreatures[item.id] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      _ownedCreatures[item.id] = item.copyWith(isUnlocked: true, quantity: 1, happiness: 100);
    }

    _save();
    notifyListeners();
    return true;
  }

  /// Feed a creature, boosting its happiness
  void feedCreature(String creatureId) {
    if (!_ownedCreatures.containsKey(creatureId)) return;
    final c = _ownedCreatures[creatureId]!;
    _ownedCreatures[creatureId] = c.copyWith(
      happiness: (c.happiness + 8).clamp(0, 100),
    );
    _save();
    notifyListeners();
  }

  /// Feed all creatures in the ocean
  void feedAll() {
    for (final entry in _ownedCreatures.entries) {
      _ownedCreatures[entry.key] = entry.value.copyWith(
        happiness: (entry.value.happiness + 10).clamp(0, 100),
      );
    }
    _save();
    notifyListeners();
  }

  /// Reward pearls (e.g. from achieving budget goals in Peggy)
  void addPearls(int amount) {
    _pearls += amount;
    _save();
    notifyListeners();
  }

  /// Reward coins (e.g. from recording daily transactions)
  void addCoins(int amount) {
    _coins += amount;
    _save();
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefKeyPearls, _pearls);
    await prefs.setInt(_prefKeyCoins, _coins);

    final list = _ownedCreatures.values.map((c) => c.toJson()).toList();
    await prefs.setString(_prefKeyOwnedCreatures, jsonEncode(list));
  }
}
