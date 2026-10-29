import 'dart:convert';

class EducationalFinancialNote {
  final String id;
  final String conceptId;
  final String conceptTitle;
  final String category;
  final String note;
  final List<String> tags;
  final String preferredLocale; // 'id' or 'en'
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPinned;

  const EducationalFinancialNote({
    required this.id,
    required this.conceptId,
    required this.conceptTitle,
    required this.category,
    required this.note,
    this.tags = const [],
    this.preferredLocale = 'id',
    required this.createdAt,
    required this.updatedAt,
    this.isPinned = false,
  });

  EducationalFinancialNote copyWith({
    String? id,
    String? conceptId,
    String? conceptTitle,
    String? category,
    String? note,
    List<String>? tags,
    String? preferredLocale,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPinned,
  }) {
    return EducationalFinancialNote(
      id: id ?? this.id,
      conceptId: conceptId ?? this.conceptId,
      conceptTitle: conceptTitle ?? this.conceptTitle,
      category: category ?? this.category,
      note: note ?? this.note,
      tags: tags ?? this.tags,
      preferredLocale: preferredLocale ?? this.preferredLocale,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPinned: isPinned ?? this.isPinned,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'conceptId': conceptId,
      'conceptTitle': conceptTitle,
      'category': category,
      'note': note,
      'tags': tags,
      'preferredLocale': preferredLocale,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isPinned': isPinned ? 1 : 0,
    };
  }

  factory EducationalFinancialNote.fromMap(Map<String, dynamic> map) {
    return EducationalFinancialNote(
      id: map['id']?.toString() ?? '',
      conceptId: map['conceptId']?.toString() ?? '',
      conceptTitle: map['conceptTitle']?.toString() ?? '',
      category: map['category']?.toString() ?? 'Macroeconomics',
      note: map['note']?.toString() ?? '',
      tags: map['tags'] is List
          ? (map['tags'] as List).map((e) => e.toString()).toList()
          : [],
      preferredLocale: map['preferredLocale']?.toString() ?? 'id',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      isPinned: map['isPinned'] == 1 || map['isPinned'] == true,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory EducationalFinancialNote.fromJson(String source) =>
      EducationalFinancialNote.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
