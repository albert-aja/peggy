import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:peggy/data/datasources/local/local_category_repository.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/subcategory.dart';
import 'package:uuid/uuid.dart';

class CategoryService {
  final Dio _dio;
  final LocalCategoryRepository _localRepository;

  CategoryService({Dio? dio, LocalCategoryRepository? localRepository})
      : _dio = dio ?? Dio(),
        _localRepository = localRepository ?? LocalCategoryRepository();

  /// Fetch standard master categories from backend API with fallback to built-in presets
  Future<List<Category>> fetchCategories(int type, [String? lang]) async {
    // type: 0 => expense, 1 => income (per backend mapping)
    final base = dotenv.env['API_BASE_URL'];
    final typeStr = type == 1 ? 'INCOME' : 'EXPENSE';
    if (base != null && base.isNotEmpty) {
      try {
        var url = '$base/api/categories?type=$typeStr';
        if (lang != null && lang.isNotEmpty) {
          url = '$url&lang=$lang';
        }

        final resp = await _dio.get(url, options: Options(receiveTimeout: const Duration(milliseconds: 2000)));
        if (resp.statusCode == 200 && resp.data != null) {
          dynamic payload = resp.data;
          if (payload is Map && payload.containsKey('data')) {
            payload = payload['data'];
          }
          if (payload is List) {
            final apiCats = payload.map((e) => Category.fromJson(e as Map<String, dynamic>)).toList();
            if (apiCats.isNotEmpty) {
              CategoryManager.setFetchedCategories(apiCats);
              return apiCats;
            }
          }
        }
      } catch (_) {
        // Fallback to local presets
      }
    }

    return CategoryManager.getCategoriesByType(type == 1 ? 'income' : 'expense');
  }

  /// Load all categories including custom categories for a user
  Future<List<Category>> loadAllCategories({String? userId, String? type}) async {
    final effectiveUserId = userId ?? 'default_user';
    try {
      final customCats = await _localRepository.getCustomCategories(effectiveUserId);
      CategoryManager.setCustomCategories(customCats);
    } catch (_) {}

    if (type != null) {
      return CategoryManager.getCategoriesByType(type);
    }
    return CategoryManager.getAllCategories();
  }

  /// Create a new custom category
  Future<Category> createCustomCategory({
    required String name,
    required String type, // 'expense' or 'income'
    required IconData icon,
    required Color color,
    String? userId,
  }) async {
    final effectiveUserId = userId ?? 'default_user';
    final id = 'custom_${const Uuid().v4().substring(0, 8)}';
    final newCategory = Category(
      id: id,
      label: name,
      type: type.toLowerCase(),
      icon: icon,
      color: color,
      isCustom: true,
      userId: effectiveUserId,
      subcategories: [],
    );

    try {
      await _localRepository.saveCustomCategory(newCategory, effectiveUserId);
    } catch (_) {}

    CategoryManager.addCustomCategory(newCategory);
    return newCategory;
  }

  /// Delete a custom category
  Future<void> deleteCustomCategory(String id, {String? userId}) async {
    final effectiveUserId = userId ?? 'default_user';
    try {
      await _localRepository.deleteCustomCategory(id, effectiveUserId);
    } catch (_) {}
    CategoryManager.removeCustomCategory(id);
  }

  /// Add a subcategory to an existing category
  Future<Subcategory> addSubcategory({
    required String categoryId,
    required String name,
    bool isEssential = false,
    String? userId,
  }) async {
    final id = 'sub_${const Uuid().v4().substring(0, 8)}';
    final sub = Subcategory(
      id: id,
      categoryId: categoryId,
      name: name,
      isEssential: isEssential,
      userId: userId,
    );

    try {
      await _localRepository.saveSubcategory(sub);
    } catch (_) {}

    final currentCat = CategoryManager.getCategoryById(categoryId);
    final updatedSubs = List<Subcategory>.from(currentCat.subcategories)..add(sub);
    final updatedCat = currentCat.copyWith(subcategories: updatedSubs);
    CategoryManager.addCustomCategory(updatedCat);

    return sub;
  }

  /// Delete a subcategory
  Future<void> deleteSubcategory(String categoryId, String subcategoryId) async {
    try {
      await _localRepository.deleteSubcategory(subcategoryId);
    } catch (_) {}

    final currentCat = CategoryManager.getCategoryById(categoryId);
    final updatedSubs = currentCat.subcategories.where((s) => s.id != subcategoryId).toList();
    final updatedCat = currentCat.copyWith(subcategories: updatedSubs);
    CategoryManager.addCustomCategory(updatedCat);
  }
}
