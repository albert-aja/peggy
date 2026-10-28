import 'package:flutter/material.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/data/models/subcategory.dart';

// Category model used by UI and persistence.
// Supports both system categories and user-defined custom categories.

class Category {
  final String id;
  final IconData icon;
  final Color color;
  final String? label;
  final bool isCustom;
  final String type; // 'expense' or 'income'
  final String? userId;
  final List<Subcategory> subcategories;
  final String? svgPath;

  Category({
    required this.id,
    required this.icon,
    required this.color,
    this.label,
    this.isCustom = false,
    this.type = 'expense',
    this.userId,
    this.subcategories = const [],
    this.svgPath,
  });

  /// Get the localized or custom name for this category
  String getName(AppLocalizations localizations) {
    if (label != null && label!.isNotEmpty) return label!;

    switch (id) {
      case 'food':
        return localizations.categoryFood;
      case 'transport':
        return localizations.categoryTransport;
      case 'utilities':
        return localizations.categoryUtilities;
      case 'entertainment':
        return localizations.categoryEntertainment;
      case 'health':
        return localizations.categoryHealth;
      case 'salary':
        return localizations.categorySalary;
      case 'shopping':
        return localizations.categoryShopping;
      case 'investment':
        return localizations.categoryInvestment;
      case 'education':
        return localizations.categoryEducation;
      case 'gift':
      case 'gifts':
        return localizations.categoryGifts;
      case 'travel':
        return localizations.categoryTravel;
      case 'split':
        return 'Split (Multiple Categories)';
      case 'other':
        return localizations.categoryOther;
      default:
        return id;
    }
  }

  factory Category.fromJson(Map<String, dynamic> json) {
    final String id = (json['name'] as String?) ??
        (json['id'] as String? ?? (json['code'] as String? ?? 'other'));
    final String? translated = (json['translated_name'] as String?) ??
        (json['translatedName'] as String?) ??
        (json['label'] as String?);
    final bool custom = json['isCustom'] == true ||
        json['is_custom'] == true ||
        json['is_custom'] == 1;
    final String catType = (json['type'] as String?)?.toLowerCase() ?? 'expense';
    final int? iconCode = json['icon_code'] != null
        ? int.tryParse(json['icon_code'].toString())
        : (json['iconCode'] != null ? int.tryParse(json['iconCode'].toString()) : null);
    final int? colorVal = json['color_value'] != null
        ? int.tryParse(json['color_value'].toString())
        : (json['colorValue'] != null ? int.tryParse(json['colorValue'].toString()) : null);

    List<Subcategory> subs = [];
    if (json['subcategories'] is List) {
      subs = (json['subcategories'] as List)
          .map((s) => Subcategory.fromJson(s as Map<String, dynamic>))
          .toList();
    }

    return Category(
      id: id,
      icon: iconCode != null
          ? IconData(iconCode, fontFamily: 'MaterialIcons')
          : _iconForId(id),
      color: colorVal != null ? Color(colorVal) : _colorForId(id),
      label: translated,
      isCustom: custom,
      type: catType,
      userId: json['user_id']?.toString() ?? json['userId']?.toString(),
      subcategories: subs,
      svgPath: (json['svgPath'] ?? json['svg_path']) as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'isCustom': isCustom,
      'type': type,
      'icon_code': icon.codePoint,
      'color_value': color.toARGB32(),
      if (userId != null) 'user_id': userId,
      'subcategories': subcategories.map((s) => s.toJson()).toList(),
      if (svgPath != null) 'svgPath': svgPath,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'name': label ?? id,
      'type': type,
      'icon_code': icon.codePoint,
      'color_value': color.toARGB32(),
      'is_custom': isCustom ? 1 : 0,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  factory Category.fromMap(Map<String, dynamic> map, {List<Subcategory> subcategories = const []}) {
    final int? iconCode = map['icon_code'] as int?;
    final int? colorVal = map['color_value'] as int?;
    final String id = map['id'] as String;
    return Category(
      id: id,
      label: map['name'] as String?,
      type: (map['type'] as String?)?.toLowerCase() ?? 'expense',
      icon: iconCode != null
          ? IconData(iconCode, fontFamily: 'MaterialIcons')
          : _iconForId(id),
      color: colorVal != null ? Color(colorVal) : _colorForId(id),
      isCustom: map['is_custom'] == 1 || map['is_custom'] == true,
      userId: map['user_id']?.toString(),
      subcategories: subcategories,
    );
  }

  Category copyWith({
    String? id,
    IconData? icon,
    Color? color,
    String? label,
    bool? isCustom,
    String? type,
    String? userId,
    List<Subcategory>? subcategories,
    String? svgPath,
  }) {
    return Category(
      id: id ?? this.id,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      label: label ?? this.label,
      isCustom: isCustom ?? this.isCustom,
      type: type ?? this.type,
      userId: userId ?? this.userId,
      subcategories: subcategories ?? this.subcategories,
      svgPath: svgPath ?? this.svgPath,
    );
  }
}

class CategoryManager {
  // Cached categories fetched from backend (optional).
  static List<Category>? _fetchedCategories;
  static List<Category> _customCategories = [];

  // Return fetched categories; if none fetched, return empty list.
  static List<Category> getCategories() {
    return _fetchedCategories ?? [];
  }

  static List<Category> getAllCategories() {
    final List<Category> base = (_fetchedCategories != null && _fetchedCategories!.isNotEmpty)
        ? _fetchedCategories!
        : _defaultCategories();

    if (_customCategories.isEmpty) {
      return base;
    }

    // Merge custom categories without duplicates
    final Map<String, Category> map = {for (final c in base) c.id: c};
    for (final c in _customCategories) {
      map[c.id] = c;
    }
    return map.values.toList();
  }

  static List<Category> getCategoriesByType(String type) {
    return getAllCategories()
        .where((c) => c.type.toLowerCase() == type.toLowerCase())
        .toList();
  }

  static Category getCategoryById(String id) {
    final source = getAllCategories();
    return source.firstWhere(
      (cat) => cat.id.toLowerCase() == id.toLowerCase(),
      orElse: () => (source.isNotEmpty
          ? source.last
          : Category(id: 'other', icon: Icons.category, color: Colors.grey)),
    );
  }

  // Register categories fetched from backend
  static void setFetchedCategories(List<Category> items) {
    _fetchedCategories = items;
  }

  // Register user custom categories
  static void setCustomCategories(List<Category> items) {
    _customCategories = items;
  }

  static void addCustomCategory(Category category) {
    _customCategories.removeWhere((c) => c.id == category.id);
    _customCategories.add(category);
  }

  static void removeCustomCategory(String id) {
    _customCategories.removeWhere((c) => c.id == id);
  }

  static List<Category> _defaultCategories() {
    return [
      Category(
        id: 'split',
        icon: Icons.call_split_rounded,
        color: Colors.deepPurple,
        type: 'expense',
        label: 'Split (Multiple Categories)',
      ),
      Category(
        id: 'food',
        icon: Icons.restaurant,
        color: Colors.orange,
        type: 'expense',
        subcategories: [
          Subcategory(id: 'food_groceries', categoryId: 'food', name: 'Groceries', isEssential: true),
          Subcategory(id: 'food_dining', categoryId: 'food', name: 'Dining Out', isEssential: false),
          Subcategory(id: 'food_coffee', categoryId: 'food', name: 'Coffee & Drinks', isEssential: false),
          Subcategory(id: 'food_delivery', categoryId: 'food', name: 'Food Delivery', isEssential: false),
        ],
      ),
      Category(
        id: 'transport',
        icon: Icons.directions_car,
        color: Colors.blue,
        type: 'expense',
        subcategories: [
          Subcategory(id: 'trans_fuel', categoryId: 'transport', name: 'Fuel / Gas', isEssential: true),
          Subcategory(id: 'trans_public', categoryId: 'transport', name: 'Public Transit', isEssential: true),
          Subcategory(id: 'trans_taxi', categoryId: 'transport', name: 'Ride Hailing / Taxi', isEssential: false),
          Subcategory(id: 'trans_parking', categoryId: 'transport', name: 'Parking & Tolls', isEssential: false),
        ],
      ),
      Category(
        id: 'utilities',
        icon: Icons.electric_bolt,
        color: Colors.yellow[700]!,
        type: 'expense',
        subcategories: [
          Subcategory(id: 'util_elec', categoryId: 'utilities', name: 'Electricity (PLN)', isEssential: true),
          Subcategory(id: 'util_water', categoryId: 'utilities', name: 'Water (PDAM)', isEssential: true),
          Subcategory(id: 'util_net', categoryId: 'utilities', name: 'Internet & Wifi', isEssential: true),
          Subcategory(id: 'util_phone', categoryId: 'utilities', name: 'Mobile Data / Phone', isEssential: true),
        ],
      ),
      Category(
        id: 'entertainment',
        icon: Icons.movie,
        color: Colors.purple,
        type: 'expense',
        subcategories: [
          Subcategory(id: 'ent_stream', categoryId: 'entertainment', name: 'Streaming Services', isEssential: false),
          Subcategory(id: 'ent_games', categoryId: 'entertainment', name: 'Games & Apps', isEssential: false),
          Subcategory(id: 'ent_cinema', categoryId: 'entertainment', name: 'Cinema & Concerts', isEssential: false),
        ],
      ),
      Category(
        id: 'health',
        icon: Icons.health_and_safety,
        color: Colors.red,
        type: 'expense',
        subcategories: [
          Subcategory(id: 'hlth_meds', categoryId: 'health', name: 'Pharmacy / Medicine', isEssential: true),
          Subcategory(id: 'hlth_doc', categoryId: 'health', name: 'Doctor Consultation', isEssential: true),
          Subcategory(id: 'hlth_gym', categoryId: 'health', name: 'Gym & Fitness', isEssential: false),
        ],
      ),
      Category(
        id: 'shopping',
        icon: Icons.shopping_bag,
        color: Colors.pink,
        type: 'expense',
        subcategories: [
          Subcategory(id: 'shop_clothes', categoryId: 'shopping', name: 'Clothing & Shoes', isEssential: false),
          Subcategory(id: 'shop_gadgets', categoryId: 'shopping', name: 'Electronics & Gadgets', isEssential: false),
          Subcategory(id: 'shop_home', categoryId: 'shopping', name: 'Home Appliances', isEssential: false),
        ],
      ),
      Category(
        id: 'salary',
        icon: Icons.monetization_on,
        color: Colors.green,
        type: 'income',
        subcategories: [
          Subcategory(id: 'inc_wage', categoryId: 'salary', name: 'Monthly Salary', isEssential: false),
          Subcategory(id: 'inc_bonus', categoryId: 'salary', name: 'Bonus & Incentives', isEssential: false),
          Subcategory(id: 'inc_freelance', categoryId: 'salary', name: 'Freelance & Gigs', isEssential: false),
        ],
      ),
      Category(
        id: 'investment',
        icon: Icons.trending_up,
        color: Colors.teal,
        type: 'income',
        subcategories: [
          Subcategory(id: 'inv_div', categoryId: 'investment', name: 'Dividends', isEssential: false),
          Subcategory(id: 'inv_crypto', categoryId: 'investment', name: 'Crypto & Assets', isEssential: false),
          Subcategory(id: 'inv_interest', categoryId: 'investment', name: 'Bank Interest', isEssential: false),
        ],
      ),
      Category(
        id: 'other',
        icon: Icons.category,
        color: Colors.grey,
        type: 'expense',
        subcategories: [
          Subcategory(id: 'oth_gen', categoryId: 'other', name: 'General', isEssential: false),
        ],
      ),
    ];
  }
}

IconData _iconForId(String id) {
  switch (id.toLowerCase()) {
    case 'food':
      return Icons.restaurant;
    case 'transport':
      return Icons.directions_car;
    case 'utilities':
      return Icons.electric_bolt;
    case 'entertainment':
      return Icons.movie;
    case 'health':
      return Icons.health_and_safety;
    case 'salary':
      return Icons.monetization_on;
    case 'shopping':
      return Icons.shopping_bag;
    case 'investment':
      return Icons.trending_up;
    case 'education':
      return Icons.school;
    case 'gift':
    case 'gifts':
      return Icons.card_giftcard;
    case 'travel':
      return Icons.flight;
    case 'pet':
    case 'pets':
      return Icons.pets;
    case 'split':
      return Icons.call_split_rounded;
    default:
      return Icons.category;
  }
}

Color _colorForId(String id) {
  switch (id.toLowerCase()) {
    case 'food':
      return Colors.orange;
    case 'transport':
      return Colors.blue;
    case 'utilities':
      return Colors.yellow[700]!;
    case 'entertainment':
      return Colors.purple;
    case 'health':
      return Colors.red;
    case 'salary':
      return Colors.green;
    case 'shopping':
      return Colors.pink;
    case 'investment':
      return Colors.teal;
    case 'education':
      return Colors.indigo;
    case 'travel':
      return Colors.cyan;
    case 'split':
      return Colors.deepPurple;
    default:
      return Colors.blueGrey;
  }
}
