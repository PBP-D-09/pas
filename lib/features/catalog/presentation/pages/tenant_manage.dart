import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/catalog.dart';
import '../providers/fetch_provider.dart';
import '../widgets/catalog_form.dart';

typedef DeleteCatalogRecord<T> = Future<void> Function(T id);

typedef SaveMenuCategory = Future<void> Function(String name);

typedef UpdateMenuCategory = Future<void> Function({
  required int categoryId,
  required String name,
});

typedef SaveMenuItem = Future<void> Function({
  required String name,
  required String description,
  required int price,
  required bool vegetarian,
  int? category,
  String? allergenInfo,
});

typedef UpdateMenuItem = Future<void> Function({
  required String menuItemId,
  required String name,
  required String description,
  required int price,
  required bool vegetarian,
  int? category,
  String? allergenInfo,
});

class TenantManagePage extends StatefulWidget {
  const TenantManagePage({
    super.key,
    required this.tenantId,
    required this.tenantName,
    required this.onDeleteCategory,
    required this.onDeleteMenuItem,
    required this.onCreateCategory,
    required this.onUpdateCategory,
    required this.onCreateMenuItem,
    required this.onUpdateMenuItem,
  });

  final int tenantId;
  final String tenantName;

  final DeleteCatalogRecord<int> onDeleteCategory;
  final DeleteCatalogRecord<String> onDeleteMenuItem;
  final SaveMenuCategory onCreateCategory;
  final UpdateMenuCategory onUpdateCategory;
  final SaveMenuItem onCreateMenuItem;
  final UpdateMenuItem onUpdateMenuItem;

  @override
  State<TenantManagePage> createState() => _TenantManagePageState();
}

class _TenantManagePageState extends State<TenantManagePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMenu();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMenu() async {
    final provider = context.read<CatalogFetchProvider>();

    try {
      await Future.wait([
        provider.fetchMenuCategories(widget.tenantId),
        provider.fetchMenuItems(widget.tenantId),
      ]);
    } catch (_) {
      // Errors are stored in CatalogFetchProvider.
    }
  }

  Future<void> _openCategoryForm({
    MenuCategory? category,
  }) async {
    final saved = await showBlurredForm<bool>(
      context: context,
      child: MenuCategoryForm(
        initialName: category?.name,
        onSubmit: (name) async {
          if (category == null) {
            await widget.onCreateCategory(name);
          } else {
            await widget.onUpdateCategory(
              categoryId: category.id,
              name: name,
            );
          }
        },
      ),
    );

    if (saved == true && mounted) {
      await _loadMenu();
    }
  }

  Future<void> _openMenuItemForm({
    MenuItem? item,
  }) async {
    final categories = context
        .read<CatalogFetchProvider>()
        .menuCategories;

    final saved = await showBlurredForm<bool>(
      context: context,
      child: MenuItemForm(
        categories: {
          for (final category in categories)
            category.id: category.name,
        },
        initialName: item?.name,
        initialDescription: item?.description,
        initialPrice: item?.price,
        initialCategoryId: item?.category,
        initialVegetarian: item?.vegetarian ?? false,
        initialAllergenInfo: item?.allergenInfo,
        onSubmit: ({
          required name,
          required description,
          required price,
          required vegetarian,
          category,
          allergenInfo,
        }) async {
          if (item == null) {
            await widget.onCreateMenuItem(
              name: name,
              description: description,
              price: price,
              vegetarian: vegetarian,
              category: category,
              allergenInfo: allergenInfo,
            );
          } else {
            await widget.onUpdateMenuItem(
              menuItemId: item.id,
              name: name,
              description: description,
              price: price,
              vegetarian: vegetarian,
              category: category,
              allergenInfo: allergenInfo,
            );
          }
        },
      ),
    );

    if (saved == true && mounted) {
      await _loadMenu();
    }
  }

  Future<void> _confirmDelete<T>({
    required String name,
    required String type,
    required T id,
    required DeleteCatalogRecord<T> onDelete,
  }) async {
    String message;

    if (type == 'category') {
      final provider = context.read<CatalogFetchProvider>();

      final affectedItems = provider.menuItems
          .where((item) => item.category == id)
          .length;

      message = affectedItems == 0
          ? 'Are you sure you want to delete "$name"?'
          : 'Are you sure you want to delete "$name"? '
              '$affectedItems menu item(s) will become uncategorized. '
              'The menu items themselves will not be deleted.';
    } else {
      message = 'Are you sure you want to delete "$name"? '
          'This action cannot be undone.';
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Delete $type?'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await onDelete(id);

      if (!mounted) return;

      await _loadMenu();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$type deleted successfully.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete $type: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tenantName),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.category_outlined),
              text: 'Categories',
            ),
            Tab(
              icon: Icon(Icons.restaurant_menu),
              text: 'Menu Items',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCategoriesTab(),
          _buildMenuItemsTab(),
        ],
      ),
    );
  }

  // Categories
  Widget _buildCategoriesTab() {
    return Consumer<CatalogFetchProvider>(
      builder: (context, provider, _) {
        final categories = provider.menuCategories;

        if (provider.isLoadingMenuCategories && categories.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (provider.menuCategoriesError != null &&
            categories.isEmpty) {
          return _buildError(
            provider.menuCategoriesError!,
            _loadMenu,
          );
        }

        return RefreshIndicator(
          onRefresh: _loadMenu,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _buildSectionHeading(
                title: 'Menu Categories',
                description: 'Organize your menu into categories.',
                buttonLabel: 'New Category',
                onPressed: () => _openCategoryForm(),
              ),
              const SizedBox(height: 20),
              if (categories.isEmpty)
                _buildEmptyState(
                  icon: Icons.category_outlined,
                  title: 'No categories yet',
                  description:
                      'Create a category to organize your menu items.',
                  buttonLabel: 'Create your first category',
                  onPressed: () => _openCategoryForm(),
                )
              else
                ...categories.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildCategoryCard(category),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryCard(MenuCategory category) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openCategoryForm(category: category),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.list_alt,
                  color: colorScheme.onPrimaryContainer,
                  size: 28,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Menu category',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),

              IconButton(
                tooltip: 'Edit category',
                onPressed: () => _openCategoryForm(
                  category: category,
                ),
                icon: const Icon(Icons.edit_outlined),
                color: colorScheme.primary,
              ),

              IconButton(
                tooltip: 'Delete category',
                onPressed: () => _confirmDelete(
                  name: category.name,
                  type: 'category',
                  id: category.id,
                  onDelete: widget.onDeleteCategory,
                ),
                icon: const Icon(Icons.delete_outline),
                color: colorScheme.error,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Menu items
  Widget _buildMenuItemsTab() {
    return Consumer<CatalogFetchProvider>(
      builder: (context, provider, _) {
        final menuItems = provider.menuItems;

        if (provider.isLoadingMenuItems && menuItems.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (provider.menuItemsError != null && menuItems.isEmpty) {
          return _buildError(
            provider.menuItemsError!,
            _loadMenu,
          );
        }

        return RefreshIndicator(
          onRefresh: _loadMenu,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _buildSectionHeading(
                title: 'Menu Items',
                description:
                    'View and manage the dishes in your restaurant.',
                buttonLabel: 'New Item',
                onPressed: () => _openMenuItemForm(),
              ),

              const SizedBox(height: 20),

              if (menuItems.isEmpty)
                _buildEmptyState(
                  icon: Icons.restaurant_menu,
                  title: 'No menu items yet',
                  description:
                      'Add your first item to your restaurant menu.',
                  buttonLabel: 'Add your first item',
                  onPressed: () => _openMenuItemForm(),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount =
                        constraints.maxWidth >= 700 ? 2 : 1;

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: menuItems.length,
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 390,
                      ),
                      itemBuilder: (context, index) {
                        return _buildMenuItemCard(
                          menuItems[index],
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMenuItemCard(MenuItem item) {
    final colorScheme = Theme.of(context).colorScheme;

    final categoryName = context
        .read<CatalogFetchProvider>()
        .menuCategories
        .where((category) => category.id == item.category)
        .map((category) => category.name)
        .firstOrNull;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SizedBox(
                width: double.infinity,
                height: 170,
                child: item.photo != null
                    ? Image.network(
                        item.photo.toString(),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _buildNoImage(),
                      )
                    : _buildNoImage(),
              ),

              Positioned(
                top: 8,
                right: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    tooltip: 'Delete menu item',
                    onPressed: () => _confirmDelete(
                      name: item.name,
                      type: 'menu item',
                      id: item.id,
                      onDelete: widget.onDeleteMenuItem,
                    ),
                    icon: const Icon(Icons.delete_outline),
                    color: colorScheme.error,
                  ),
                ),
              ),
            ],
          ),

          Expanded(
            child: InkWell(
              onTap: () => _openMenuItemForm(item: item),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),

                        if (item.vegetarian)
                          const SizedBox(width: 8),

                        if (item.vegetarian)
                          _vegetarianBadge(),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Text(
                      item.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),

                    const Spacer(),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Rp ${item.price}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),

                        Flexible(
                          child: Text(
                            categoryName ?? 'Uncategorized',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),

                    if (item.allergenInfo != null &&
                        item.allergenInfo!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Allergens: ${item.allergenInfo}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vegetarianBadge() {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Vegetarian',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colorScheme.onTertiaryContainer,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }

  Widget _buildNoImage() {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      color: colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant,
            size: 40,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            'No photo available',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  // Shared UI
  Widget _buildSectionHeading({
    required String title,
    required String description,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),

        const SizedBox(height: 6),

        Text(
          description,
          style: Theme.of(context).textTheme.bodyMedium,
        ),

        const SizedBox(height: 16),

        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.add),
            label: Text(buttonLabel),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String description,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 48,
            color: colorScheme.onSurfaceVariant,
          ),

          const SizedBox(height: 16),

          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),

          const SizedBox(height: 8),

          Text(
            description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),

          const SizedBox(height: 20),

          FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.add),
            label: Text(buttonLabel),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message, VoidCallback onRetry) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}