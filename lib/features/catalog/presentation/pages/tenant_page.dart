import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sustainabowl_mobile/core/errors/app_failure.dart';

import '../../../accounts/domain/entities/account.dart';
import '../../../accounts/presentation/providers/accounts_provider.dart';
import '../../domain/entities/catalog.dart';
import '../providers/fetch_provider.dart';
import '../providers/manage_provider.dart';
import '../pages/tenant_manage.dart';

class TenantPage extends StatefulWidget {
  const TenantPage({
    super.key,
    required this.tenantId,
    required this.tenant,
    required this.readToken,
  });

  final int tenantId;
  final TenantProfile tenant;
  final Future<String?> Function()? readToken;

  @override
  State<TenantPage> createState() => _TenantPageState();
}

class _TenantPageState extends State<TenantPage> {
  final ScrollController _scrollController = ScrollController();

  final GlobalKey _allItemsKey = GlobalKey();

  // Keep category keys in State so they survive widget rebuilds.
  final Map<int, GlobalKey> _categoryKeys = {};

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      context.read<CatalogFetchProvider>().setActiveTenant(widget.tenantId);

      _loadMenu();
    });
  }

  Future<void> _loadMenu() async {
    final provider = context.read<CatalogFetchProvider>();

    try {
      await Future.wait([
        provider.fetchMenuItems(widget.tenantId),
        provider.fetchMenuCategories(widget.tenantId),
      ]);
    } catch (_) {}
  }

  // Maintain stable GlobalKeys for the currently available categories.
  void _syncCategoryKeys(List<MenuCategory> categories) {
    final categoryIds = categories.map((category) => category.id).toSet();

    // Remove keys belonging to categories that no longer exist.
    _categoryKeys.removeWhere(
      (categoryId, _) => !categoryIds.contains(categoryId),
    );

    // Create keys only for newly added categories.
    for (final category in categories) {
      _categoryKeys.putIfAbsent(category.id, () => GlobalKey());
    }
  }

  Future<void> _scrollTo(GlobalKey key) async {
    final targetContext = key.currentContext;

    if (targetContext == null) return;

    await Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      alignment: 0.05,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final fetchProvider = context.watch<CatalogFetchProvider>();
    final manageProvider = context.watch<CatalogManageProvider>();
    final accounts = context.watch<AccountsProvider>();

    // Check whether the currently logged-in account owns this tenant.
    final currentAccount = accounts.account;

    final canManage =
        currentAccount?.role == AccountRole.tenant &&
        currentAccount?.email.trim().toLowerCase() ==
            widget.tenant.email.trim().toLowerCase();

    final categories = fetchProvider.menuCategories;

    // Keep category keys synchronized with the fetched categories.
    _syncCategoryKeys(categories);

    final isLoading =
        fetchProvider.isLoadingMenuItems ||
        fetchProvider.isLoadingMenuCategories;

    final hasError =
        fetchProvider.menuItemsError != null ||
        fetchProvider.menuCategoriesError != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tenant.name),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      body: RefreshIndicator(
        onRefresh: _loadMenu,
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTenantHeader(context, canManage, manageProvider),

              if (hasError)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    fetchProvider.menuItemsError ??
                        fetchProvider.menuCategoriesError!,
                    style: TextStyle(color: colorScheme.error),
                  ),
                ),

              if (isLoading &&
                  fetchProvider.menuItems.isEmpty &&
                  categories.isEmpty)
                const SizedBox(
                  height: 250,
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                _buildCategoryNavigation(
                  context,
                  categories,
                  _categoryKeys,
                ),

                _buildAllItemsSection(
                  context,
                  fetchProvider.menuItems,
                ),

                ...categories.map(
                  (category) => _buildCategorySection(
                    context,
                    category,
                    fetchProvider.menuItems,
                    _categoryKeys[category.id]!,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Restaurant header
  Widget _buildTenantHeader(
    BuildContext context,
    bool canManage,
    CatalogManageProvider provider,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              width: double.infinity,
              height: 220,
              child: widget.tenant.photo != null
                  ? Image.network(
                      widget.tenant.photo.toString(),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _buildTenantPlaceholder(),
                    )
                  : _buildTenantPlaceholder(),
            ),
          ),

          const SizedBox(height: 20),

          Text(
            widget.tenant.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),

          if (widget.tenant.cuisines.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: widget.tenant.cuisines.map((cuisine) {
                return Chip(
                  label: Text(cuisine),
                  backgroundColor: colorScheme.primaryContainer,
                  labelStyle: TextStyle(
                    color: colorScheme.onPrimaryContainer,
                  ),
                  side: BorderSide.none,
                );
              }).toList(),
            ),
          ],

          if (canManage) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TenantManagePage(
                        tenantId: widget.tenantId,
                        tenantName: widget.tenant.name,

                        onCreateCategory: (name) async {
                          final token = await widget.readToken?.call();

                          if (token == null) {
                            throw const AppFailure(
                              'Authentication token is unavailable.',
                            );
                          }

                          await provider.createMenuCategoryData(
                            tenantId: widget.tenantId,
                            name: name,
                            token: token,
                          );
                        },

                        onUpdateCategory:
                            ({required categoryId, required name}) async {
                              final token = await widget.readToken?.call();

                              if (token == null) {
                                throw const AppFailure(
                                  'Authentication token is unavailable.',
                                );
                              }

                              await provider.updateMenuCategoryData(
                                menuCategoryId: categoryId,
                                tenantId: widget.tenantId,
                                name: name,
                                token: token,
                              );
                            },

                        onCreateMenuItem:
                            ({
                              required name,
                              required description,
                              required price,
                              required vegetarian,
                              category,
                              allergenInfo,
                            }) async {
                              final token = await widget.readToken?.call();

                              if (token == null) {
                                throw const AppFailure(
                                  'Authentication token is unavailable.',
                                );
                              }

                              await provider.createMenuItemData(
                                tenantId: widget.tenantId,
                                name: name,
                                description: description,
                                price: price,
                                vegetarian: vegetarian,
                                category: category,
                                allergenInfo: allergenInfo,
                                token: token,
                              );
                            },

                        onUpdateMenuItem:
                            ({
                              required menuItemId,
                              required name,
                              required description,
                              required price,
                              required vegetarian,
                              category,
                              allergenInfo,
                            }) async {
                              final token = await widget.readToken?.call();

                              if (token == null) {
                                throw const AppFailure(
                                  'Authentication token is unavailable.',
                                );
                              }

                              await provider.updateMenuItemData(
                                menuItemId: menuItemId,
                                tenantId: widget.tenantId,
                                name: name,
                                description: description,
                                price: price,
                                vegetarian: vegetarian,
                                category: category,
                                allergenInfo: allergenInfo,
                                token: token,
                              );
                            },

                        onDeleteCategory: (id) async {
                          final token = await widget.readToken?.call();

                          if (token == null) {
                            throw const AppFailure(
                              'Authentication token is unavailable.',
                            );
                          }

                          await provider.deleteMenuCategoryData(
                            menuCategoryId: id,
                            token: token,
                          );
                        },

                        onDeleteMenuItem: (id) async {
                          final token = await widget.readToken?.call();

                          if (token == null) {
                            throw const AppFailure(
                              'Authentication token is unavailable.',
                            );
                          }

                          await provider.deleteMenuItemData(
                            menuItemId: id,
                            token: token,
                          );
                        },
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.settings),
                label: const Text('Manage Restaurant'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTenantPlaceholder() {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      color: colorScheme.primaryContainer,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant,
            size: 56,
            color: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(height: 8),
          Text(
            'Restaurant',
            style: TextStyle(color: colorScheme.onPrimaryContainer),
          ),
        ],
      ),
    );
  }

  // Category navigation
  Widget _buildCategoryNavigation(
    BuildContext context,
    List<MenuCategory> categories,
    Map<int, GlobalKey> categoryKeys,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Menu',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: const Text('All items'),
                      onPressed: () => _scrollTo(_allItemsKey),
                      backgroundColor: colorScheme.primaryContainer,
                    ),
                  ),

                  ...categories.map((category) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(category.name),
                        onPressed: () =>
                            _scrollTo(categoryKeys[category.id]!),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // All menu items
  Widget _buildAllItemsSection(
    BuildContext context,
    List<MenuItem> menuItems,
  ) {
    return Padding(
      key: _allItemsKey,
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'All items',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 16),

          if (menuItems.isEmpty)
            _buildEmptyMessage('No menu items available yet.')
          else
            ...menuItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: MenuItemCard(item: item),
              ),
            ),
        ],
      ),
    );
  }

  // Individual category section
  Widget _buildCategorySection(
    BuildContext context,
    MenuCategory category,
    List<MenuItem> menuItems,
    GlobalKey sectionKey,
  ) {
    final categoryItems = menuItems
        .where((item) => item.category == category.id)
        .toList();

    return Padding(
      key: sectionKey,
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            category.name,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),

          if (categoryItems.isEmpty)
            _buildEmptyMessage('No items in this category yet.')
          else
            ...categoryItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: MenuItemCard(item: item),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

// Menu item card
class MenuItemCard extends StatelessWidget {
  const MenuItemCard({super.key, required this.item});

  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.photo != null)
            SizedBox(
              width: double.infinity,
              height: 180,
              child: Image.network(
                item.photo.toString(),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildNoImage(context),
              ),
            )
          else
            _buildNoImage(context),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),

                    if (item.vegetarian)
                      Chip(
                        label: const Text('Vegetarian'),
                        backgroundColor: colorScheme.tertiaryContainer,
                        labelStyle: TextStyle(
                          color: colorScheme.onTertiaryContainer,
                        ),
                        side: BorderSide.none,
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),

                const SizedBox(height: 12),

                Text(
                  item.description,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),

                if (item.allergenInfo != null &&
                    item.allergenInfo!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),

                  Text(
                    'Allergens',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),

                  const SizedBox(height: 4),

                  Text(
                    item.allergenInfo!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],

                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),

                Text(
                  'Rp ${item.price}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoImage(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      height: 180,
      color: colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Text(
        'No image available',
        style: TextStyle(color: colorScheme.onSurfaceVariant),
      ),
    );
  }
}
