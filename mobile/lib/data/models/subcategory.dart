class Subcategory {
  final String id;
  final String categoryId;
  final String name;
  final bool isEssential;
  final String? userId;
  final DateTime createdAt;

  Subcategory({
    required this.id,
    required this.categoryId,
    required this.name,
    this.isEssential = false,
    this.userId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'categoryId': categoryId,
      'name': name,
      'isEssential': isEssential,
      if (userId != null) 'userId': userId,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Subcategory.fromJson(Map<String, dynamic> json) {
    return Subcategory(
      id: (json['id'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? json['category_id'] ?? '').toString(),
      name: (json['name'] ?? '') as String,
      isEssential: json['isEssential'] == true ||
          json['is_essential'] == true ||
          json['is_essential'] == 1,
      userId: json['userId']?.toString() ?? json['user_id']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : (json['created_at'] != null
              ? DateTime.tryParse(json['created_at'].toString()) ??
                  DateTime.now()
              : DateTime.now()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category_id': categoryId,
      'user_id': userId,
      'name': name,
      'is_essential': isEssential ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Subcategory.fromMap(Map<String, dynamic> map) {
    return Subcategory(
      id: map['id']?.toString() ?? '',
      categoryId: map['category_id']?.toString() ?? '',
      name: map['name'] as String? ?? '',
      isEssential: map['is_essential'] == 1 || map['is_essential'] == true,
      userId: map['user_id']?.toString(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Subcategory copyWith({
    String? id,
    String? categoryId,
    String? name,
    bool? isEssential,
    String? userId,
    DateTime? createdAt,
  }) {
    return Subcategory(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      isEssential: isEssential ?? this.isEssential,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
