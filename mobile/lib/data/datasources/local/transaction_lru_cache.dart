import 'dart:collection';
import 'package:peggy/data/models/transaction.dart';

/// In-Memory Feed Windowing (LRU) Cache.
///
/// Caps active in-memory cached transactions to 500 records by default.
/// Accessing or inserting items marks them as Most Recently Used (MRU).
/// Once capacity is reached, the Least Recently Used (LRU) transactions
/// are evicted to eliminate memory bloat on low-RAM Android devices.
class TransactionLruCache {
  final int maxCapacity;
  final LinkedHashMap<String, Transaction> _entries = LinkedHashMap<String, Transaction>();

  TransactionLruCache({this.maxCapacity = 500});

  /// Current number of records residing in in-memory RAM
  int get length => _entries.length;

  bool get isEmpty => _entries.isEmpty;
  bool get isNotEmpty => _entries.isNotEmpty;

  /// Put transaction into LRU cache. Moves it to MRU position.
  /// If capacity is exceeded, evicts the least recently used record.
  void put(Transaction tx) {
    if (_entries.containsKey(tx.id)) {
      _entries.remove(tx.id);
    } else if (_entries.length >= maxCapacity) {
      // Evict oldest (least recently used)
      final oldestKey = _entries.keys.first;
      _entries.remove(oldestKey);
    }
    _entries[tx.id] = tx;
  }

  /// Bulk insert transactions into LRU cache
  void putAll(Iterable<Transaction> items) {
    for (final item in items) {
      put(item);
    }
  }

  /// Get transaction by ID and promote to MRU position
  Transaction? get(String id) {
    final tx = _entries.remove(id);
    if (tx != null) {
      _entries[id] = tx;
    }
    return tx;
  }

  /// Check if transaction ID resides in active in-memory cache
  bool containsKey(String id) => _entries.containsKey(id);

  /// Remove single transaction by ID
  bool remove(String id) => _entries.remove(id) != null;

  /// Clear entire in-memory cache
  void clear() => _entries.clear();

  /// Return all currently cached in-memory transactions (ordered by insertion/access)
  List<Transaction> values() => _entries.values.toList();
}
