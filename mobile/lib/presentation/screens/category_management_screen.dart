import 'package:flutter/material.dart';
import 'package:peggy/data/models/category.dart';
import 'package:peggy/data/models/subcategory.dart';
import 'package:peggy/domain/services/category_service.dart';
import 'package:peggy/gen_l10n/app_localizations.dart';
import 'package:peggy/presentation/widgets/master_data_icon.dart';

class CategoryManagementScreen extends StatefulWidget {
  final String userId;

  const CategoryManagementScreen({super.key, this.userId = 'default_user'});

  @override
  State<CategoryManagementScreen> createState() => _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final CategoryService _categoryService = CategoryService();
  bool _isLoading = false;
  List<Category> _expenseCategories = [];
  List<Category> _incomeCategories = [];
  final Set<String> _expandedCategoryIds = {};

  final List<IconData> _availableIcons = [
    Icons.restaurant,
    Icons.directions_car,
    Icons.shopping_bag,
    Icons.electric_bolt,
    Icons.movie,
    Icons.health_and_safety,
    Icons.school,
    Icons.flight,
    Icons.pets,
    Icons.fitness_center,
    Icons.card_giftcard,
    Icons.computer,
    Icons.coffee,
    Icons.sports_esports,
    Icons.monetization_on,
    Icons.trending_up,
  ];

  final List<Color> _availableColors = [
    Colors.orange,
    Colors.blue,
    Colors.pink,
    Colors.yellow.shade800,
    Colors.purple,
    Colors.red,
    Colors.indigo,
    Colors.teal,
    Colors.green,
    Colors.brown,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCategories();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    await _categoryService.loadAllCategories(userId: widget.userId);
    if (!mounted) return;
    setState(() {
      _expenseCategories = CategoryManager.getCategoriesByType('expense');
      _incomeCategories = CategoryManager.getCategoriesByType('income');
      _isLoading = false;
    });
  }

  void _showAddCategoryDialog({String initialType = 'expense'}) {
    final nameCtrl = TextEditingController();
    String selectedType = initialType;
    IconData selectedIcon = _availableIcons.first;
    Color selectedColor = _availableColors.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('New Custom Category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Category Name *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Category Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'expense', label: Text('Expense')),
                    ButtonSegment(value: 'income', label: Text('Income')),
                  ],
                  selected: {selectedType},
                  onSelectionChanged: (s) => setDlgState(() => selectedType = s.first),
                ),
                const SizedBox(height: 16),
                const Text('Select Icon', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableIcons.map((ic) {
                    final isSelected = ic == selectedIcon;
                    return InkWell(
                      onTap: () => setDlgState(() => selectedIcon = ic),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected ? selectedColor.withValues(alpha: 0.2) : Colors.grey.shade100,
                          border: Border.all(
                            color: isSelected ? selectedColor : Colors.transparent,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(ic, color: isSelected ? selectedColor : Colors.grey.shade700, size: 22),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text('Select Color', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableColors.map((cl) {
                    final isSelected = cl == selectedColor;
                    return InkWell(
                      onTap: () => setDlgState(() => selectedColor = cl),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: cl,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? Colors.black : Colors.white,
                            width: isSelected ? 2.5 : 1,
                          ),
                        ),
                        child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(ctx);
                await _categoryService.createCustomCategory(
                  name: name,
                  type: selectedType,
                  icon: selectedIcon,
                  color: selectedColor,
                  userId: widget.userId,
                );
                _loadCategories();
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSubcategoryDialog(Category category) {
    final nameCtrl = TextEditingController();
    bool isEssential = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Add Subcategory to "${category.label ?? category.id}"'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Subcategory Name *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Essential Expense', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: const Text('Mark as basic need (50/30/20 budget principle)', style: TextStyle(fontSize: 12)),
                value: isEssential,
                onChanged: (v) => setDlgState(() => isEssential = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(ctx);
                await _categoryService.addSubcategory(
                  categoryId: category.id,
                  name: name,
                  isEssential: isEssential,
                  userId: widget.userId,
                );
                _loadCategories();
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories & Subcategories'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.arrow_upward, size: 18), text: 'Expenses'),
            Tab(icon: Icon(Icons.arrow_downward, size: 18), text: 'Income'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildCategoryList(_expenseCategories, 'expense', l10n),
                _buildCategoryList(_incomeCategories, 'income', l10n),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddCategoryDialog(
          initialType: _tabController.index == 0 ? 'expense' : 'income',
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Category'),
      ),
    );
  }

  Widget _buildCategoryList(List<Category> categories, String type, AppLocalizations? l10n) {
    if (categories.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.category_outlined, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text('No $type categories found', style: const TextStyle(fontSize: 16, color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 12, right: 12, top: 12, bottom: 80),
      itemCount: categories.length,
      itemBuilder: (ctx, i) {
        final cat = categories[i];
        final isExpanded = _expandedCategoryIds.contains(cat.id);
        final displayName = l10n != null ? cat.getName(l10n) : (cat.label ?? cat.id);

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 1,
          child: Column(
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: cat.color.withValues(alpha: 0.15),
                  child: CategoryIcon(category: cat),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (cat.isCustom)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.purple.shade50,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.purple.shade200),
                        ),
                        child: Text(
                          'Custom',
                          style: TextStyle(fontSize: 10, color: Colors.purple.shade700, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
                subtitle: Text(
                  '${cat.subcategories.length} subcategories',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: Colors.grey.shade600,
                      ),
                      onPressed: () {
                        setState(() {
                          if (isExpanded) {
                            _expandedCategoryIds.remove(cat.id);
                          } else {
                            _expandedCategoryIds.add(cat.id);
                          }
                        });
                      },
                    ),
                    if (cat.isCustom)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('Delete Category'),
                              content: Text('Are you sure you want to delete "$displayName"?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                  onPressed: () => Navigator.pop(c, true),
                                  child: const Text('Delete', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await _categoryService.deleteCustomCategory(cat.id, userId: widget.userId);
                            _loadCategories();
                          }
                        },
                      ),
                  ],
                ),
              ),

              // Expandable Subcategory List
              if (isExpanded) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    children: [
                      if (cat.subcategories.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'No subcategories added yet',
                            style: TextStyle(color: Colors.grey.shade500, fontStyle: FontStyle.italic, fontSize: 13),
                          ),
                        ),
                      ...cat.subcategories.map((sub) => _buildSubcategoryRow(cat, sub)),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => _showAddSubcategoryDialog(cat),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Subcategory', style: TextStyle(fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildSubcategoryRow(Category parentCategory, Subcategory sub) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.subdirectory_arrow_right, size: 16, color: Colors.grey.shade500),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              sub.name,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          if (sub.isEssential)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Text(
                'Essential',
                style: TextStyle(fontSize: 10, color: Colors.green.shade800, fontWeight: FontWeight.w600),
              ),
            ),
          IconButton(
            icon: Icon(Icons.close, size: 16, color: Colors.grey.shade400),
            onPressed: () async {
              await _categoryService.deleteSubcategory(parentCategory.id, sub.id);
              _loadCategories();
            },
          ),
        ],
      ),
    );
  }
}
