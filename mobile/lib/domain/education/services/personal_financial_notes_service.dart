import 'dart:collection';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:peggy/domain/education/models/educational_financial_note_model.dart';

class PersonalFinancialNotesService extends ChangeNotifier {
  static final PersonalFinancialNotesService _instance =
      PersonalFinancialNotesService._internal();

  factory PersonalFinancialNotesService() => _instance;

  PersonalFinancialNotesService._internal();

  static const String _storageKey = 'educational_financial_notes_v1';
  final _uuid = const Uuid();

  final List<EducationalFinancialNote> _notes = [];
  bool _initialized = false;

  bool get isInitialized => _initialized;

  List<EducationalFinancialNote> get notes {
    final copy = List<EducationalFinancialNote>.from(_notes);
    copy.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return UnmodifiableListView(copy);
  }

  List<EducationalFinancialNote> get pinnedNotes =>
      _notes.where((n) => n.isPinned).toList();

  Future<void> init() async {
    if (_initialized) return;
    await _loadFromStorage();
    _initialized = true;
    notifyListeners();
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawList = prefs.getStringList(_storageKey) ?? [];
      _notes.clear();
      for (final raw in rawList) {
        try {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          _notes.add(EducationalFinancialNote.fromMap(map));
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawList = _notes.map((n) => jsonEncode(n.toMap())).toList();
      await prefs.setStringList(_storageKey, rawList);
    } catch (_) {}
  }

  bool isBookmarked(String conceptId) {
    return _notes.any((n) => n.conceptId == conceptId);
  }

  EducationalFinancialNote? getNote(String conceptId) {
    try {
      return _notes.firstWhere((n) => n.conceptId == conceptId);
    } catch (_) {
      return null;
    }
  }

  Future<EducationalFinancialNote> saveNote({
    required String conceptId,
    required String conceptTitle,
    required String category,
    required String note,
    List<String> tags = const [],
    String preferredLocale = 'id',
    bool isPinned = false,
  }) async {
    if (!_initialized) await init();

    final now = DateTime.now();
    final existingIndex = _notes.indexWhere((n) => n.conceptId == conceptId);

    EducationalFinancialNote saved;
    if (existingIndex >= 0) {
      final existing = _notes[existingIndex];
      saved = existing.copyWith(
        conceptTitle: conceptTitle.isNotEmpty ? conceptTitle : existing.conceptTitle,
        category: category.isNotEmpty ? category : existing.category,
        note: note,
        tags: tags.isNotEmpty ? tags : existing.tags,
        preferredLocale: preferredLocale,
        isPinned: isPinned,
        updatedAt: now,
      );
      _notes[existingIndex] = saved;
    } else {
      saved = EducationalFinancialNote(
        id: _uuid.v4(),
        conceptId: conceptId,
        conceptTitle: conceptTitle,
        category: category,
        note: note,
        tags: tags,
        preferredLocale: preferredLocale,
        createdAt: now,
        updatedAt: now,
        isPinned: isPinned,
      );
      _notes.add(saved);
    }

    await _saveToStorage();
    notifyListeners();
    return saved;
  }

  Future<bool> toggleBookmark({
    required String conceptId,
    required String conceptTitle,
    required String category,
    String defaultNote = '',
    String preferredLocale = 'id',
  }) async {
    if (!_initialized) await init();

    final exists = isBookmarked(conceptId);
    if (exists) {
      await deleteByConceptId(conceptId);
      return false;
    } else {
      await saveNote(
        conceptId: conceptId,
        conceptTitle: conceptTitle,
        category: category,
        note: defaultNote,
        preferredLocale: preferredLocale,
      );
      return true;
    }
  }

  Future<bool> deleteNote(String noteId) async {
    if (!_initialized) await init();

    final countBefore = _notes.length;
    _notes.removeWhere((n) => n.id == noteId);
    if (_notes.length != countBefore) {
      await _saveToStorage();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> deleteByConceptId(String conceptId) async {
    if (!_initialized) await init();

    final countBefore = _notes.length;
    _notes.removeWhere((n) => n.conceptId == conceptId);
    if (_notes.length != countBefore) {
      await _saveToStorage();
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> togglePin(String noteId) async {
    if (!_initialized) await init();

    final index = _notes.indexWhere((n) => n.id == noteId);
    if (index >= 0) {
      final current = _notes[index];
      _notes[index] = current.copyWith(
        isPinned: !current.isPinned,
        updatedAt: DateTime.now(),
      );
      await _saveToStorage();
      notifyListeners();
      return _notes[index].isPinned;
    }
    return false;
  }

  List<EducationalFinancialNote> searchNotes(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return notes;

    return notes.where((n) {
      return n.conceptTitle.toLowerCase().contains(q) ||
          n.note.toLowerCase().contains(q) ||
          n.category.toLowerCase().contains(q) ||
          n.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  @visibleForTesting
  void clearForTesting() {
    _notes.clear();
    _initialized = true;
    notifyListeners();
  }
}
