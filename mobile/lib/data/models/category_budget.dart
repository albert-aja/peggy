/// Data model representing a user's monthly budget cap for a category.
class CategoryBudget {
  final String categoryId;
  final double monthlyLimit;
  final bool rollover;
  final double warningThreshold; // e.g. 0.80 = 80%
  final DateTime updatedAt;

  const CategoryBudget({
    required this.categoryId,
    required this.monthlyLimit,
    this.rollover = false,
    this.warningThreshold = 0.80,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'categoryId': categoryId,
    'monthlyLimit': monthlyLimit,
    'rollover': rollover,
    'warningThreshold': warningThreshold,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory CategoryBudget.fromJson(Map<String, dynamic> json) => CategoryBudget(
    categoryId: json['categoryId'] as String,
    monthlyLimit: (json['monthlyLimit'] as num).toDouble(),
    rollover: json['rollover'] as bool? ?? false,
    warningThreshold: (json['warningThreshold'] as num?)?.toDouble() ?? 0.80,
    updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? DateTime.now(),
  );

  CategoryBudget copyWith({
    String? categoryId,
    double? monthlyLimit,
    bool? rollover,
    double? warningThreshold,
    DateTime? updatedAt,
  }) {
    return CategoryBudget(
      categoryId: categoryId ?? this.categoryId,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      rollover: rollover ?? this.rollover,
      warningThreshold: warningThreshold ?? this.warningThreshold,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
