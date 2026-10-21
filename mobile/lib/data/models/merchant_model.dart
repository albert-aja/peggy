class MerchantModel {
  final String id;
  final String name;
  final String normalizedName;
  final String categoryId;
  final String? subcategoryId;
  final String countryCode;
  final bool isVerified;
  final int popularityScore;
  final String? iconLogo;

  MerchantModel({
    required this.id,
    required this.name,
    required this.normalizedName,
    required this.categoryId,
    this.subcategoryId,
    this.countryCode = 'ID',
    this.isVerified = true,
    this.popularityScore = 100,
    this.iconLogo,
  });

  factory MerchantModel.fromJson(Map<String, dynamic> json) {
    return MerchantModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '') as String,
      normalizedName: (json['normalizedName'] ?? json['normalized_name'] ?? json['name'] ?? '') as String,
      categoryId: (json['categoryId'] ?? json['category_id'] ?? 'other').toString(),
      subcategoryId: json['subcategoryId']?.toString() ?? json['subcategory_id']?.toString(),
      countryCode: (json['countryCode'] ?? json['country_code'] ?? 'ID').toString().toUpperCase(),
      isVerified: json['isVerified'] == true || json['is_verified'] == true || json['is_verified'] == 1,
      popularityScore: json['popularityScore'] != null
          ? (json['popularityScore'] as num).toInt()
          : (json['popularity_score'] != null ? (json['popularity_score'] as num).toInt() : 100),
      iconLogo: (json['iconLogo'] ?? json['icon_logo']) as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'normalizedName': normalizedName,
      'categoryId': categoryId,
      if (subcategoryId != null) 'subcategoryId': subcategoryId,
      'countryCode': countryCode,
      'isVerified': isVerified,
      'popularityScore': popularityScore,
      if (iconLogo != null) 'iconLogo': iconLogo,
    };
  }
}
