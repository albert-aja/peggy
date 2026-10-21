import 'package:sqflite/sqflite.dart';
import 'package:peggy/data/datasources/local/app_database.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/subcategory.dart';

class LocalCategoryRepository {
  final AppDatabase _appDatabase;

  LocalCategoryRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db => _appDatabase.database;

  /// Retrieve all user custom categories
  Future<List<Category>> getCustomCategories(String userId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_custom_categories',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at ASC',
    );

    final List<Category> categories = [];
    for (final map in maps) {
      final subcats = await getSubcategories(map['id'] as String);
      categories.add(Category.fromMap(map, subcategories: subcats));
    }
    return categories;
  }

  /// Save or update a custom category
  Future<void> saveCustomCategory(Category category, String userId) async {
    final db = await _db;
    await db.insert(
      'local_custom_categories',
      category.toMap()..['user_id'] = userId,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Delete a custom category and its subcategories
  Future<void> deleteCustomCategory(String categoryId, String userId) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'local_subcategories',
        where: 'category_id = ?',
        whereArgs: [categoryId],
      );
      await txn.delete(
        'local_custom_categories',
        where: 'id = ? AND user_id = ?',
        whereArgs: [categoryId, userId],
      );
    });
  }

  /// Retrieve all subcategories for a category
  Future<List<Subcategory>> getSubcategories(String categoryId) async {
    final db = await _db;
    final List<Map<String, dynamic>> maps = await db.query(
      'local_subcategories',
      where: 'category_id = ?',
      whereArgs: [categoryId],
      orderBy: 'created_at ASC',
    );
    return maps.map((m) => Subcategory.fromMap(m)).toList();
  }

  /// Save a subcategory
  Future<void> saveSubcategory(Subcategory subcategory) async {
    final db = await _db;
    await db.insert(
      'local_subcategories',
      subcategory.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Delete a subcategory
  Future<void> deleteSubcategory(String subcategoryId) async {
    final db = await _db;
    await db.delete(
      'local_subcategories',
      where: 'id = ?',
      whereArgs: [subcategoryId],
    );
  }
}
