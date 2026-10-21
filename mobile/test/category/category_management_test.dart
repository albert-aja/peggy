import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/datasources/local/local_category_repository.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/subcategory.dart';
import 'package:peggy/domain/services/category_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late LocalCategoryRepository repo;
  late CategoryService service;

  setUp(() async {
    db = AppDatabase();
    await db.initInMemory();
    repo = LocalCategoryRepository(appDatabase: db);
    service = CategoryService(localRepository: repo);
  });

  tearDown(() async {
    await db.close();
  });

  group('Category & Subcategory Tests', () {
    test('Default CategoryManager returns preset categories with subcategories', () {
      final all = CategoryManager.getAllCategories();
      expect(all, isNotEmpty);

      final food = CategoryManager.getCategoryById('food');
      expect(food.id, 'food');
      expect(food.type, 'expense');
      expect(food.subcategories, isNotEmpty);
      expect(food.subcategories.any((s) => s.name == 'Groceries'), isTrue);

      final salary = CategoryManager.getCategoryById('salary');
      expect(salary.type, 'income');
      expect(salary.subcategories.any((s) => s.name == 'Monthly Salary'), isTrue);
    });

    test('Creating a custom category persists to SQLite and CategoryManager', () async {
      const userId = 'user_test_123';
      final created = await service.createCustomCategory(
        name: 'Photography Equipment',
        type: 'expense',
        icon: Icons.camera_alt,
        color: Colors.amber,
        userId: userId,
      );

      expect(created.isCustom, isTrue);
      expect(created.label, 'Photography Equipment');

      // Verify in CategoryManager
      final fromManager = CategoryManager.getCategoryById(created.id);
      expect(fromManager.label, 'Photography Equipment');

      // Verify in local SQLite repository
      final inDb = await repo.getCustomCategories(userId);
      expect(inDb.length, 1);
      expect(inDb.first.id, created.id);
      expect(inDb.first.label, 'Photography Equipment');
      expect(inDb.first.isCustom, isTrue);
    });

    test('Adding and deleting subcategories dynamically', () async {
      const categoryId = 'food';
      final sub = await service.addSubcategory(
        categoryId: categoryId,
        name: 'Late Night Snacks',
        isEssential: false,
        userId: 'user_test_123',
      );

      expect(sub.name, 'Late Night Snacks');
      expect(sub.categoryId, categoryId);

      // Verify added in CategoryManager
      final updatedCat = CategoryManager.getCategoryById(categoryId);
      expect(updatedCat.subcategories.any((s) => s.id == sub.id), isTrue);

      // Verify in SQLite
      final inDb = await repo.getSubcategories(categoryId);
      expect(inDb.any((s) => s.id == sub.id), isTrue);

      // Delete subcategory
      await service.deleteSubcategory(categoryId, sub.id);
      final afterDelete = CategoryManager.getCategoryById(categoryId);
      expect(afterDelete.subcategories.any((s) => s.id == sub.id), isFalse);
    });

    test('Deleting a custom category removes it and its subcategories', () async {
      const userId = 'user_test_delete';
      final created = await service.createCustomCategory(
        name: 'Hobbies',
        type: 'expense',
        icon: Icons.palette,
        color: Colors.purple,
        userId: userId,
      );

      await service.addSubcategory(
        categoryId: created.id,
        name: 'Painting Supplies',
        isEssential: false,
        userId: userId,
      );

      // Delete category
      await service.deleteCustomCategory(created.id, userId: userId);

      final inDb = await repo.getCustomCategories(userId);
      expect(inDb.isEmpty, isTrue);

      final subsInDb = await repo.getSubcategories(created.id);
      expect(subsInDb.isEmpty, isTrue);
    });
  });
}
