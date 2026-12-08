import 'dart:ui';

import 'package:material_ui/material_ui.dart';

Future<T?> showBlurredForm<T>({
  required BuildContext context,
  required Widget child,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    builder: (context) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: child,
        ),
      );
    },
  );
}

class MenuCategoryForm extends StatefulWidget {
  const MenuCategoryForm({
    super.key,
    this.initialName,
    required this.onSubmit,
  });

  final String? initialName;
  final Future<void> Function(String name) onSubmit;

  @override
  State<MenuCategoryForm> createState() =>
      _MenuCategoryFormState();
}

class _MenuCategoryFormState
    extends State<MenuCategoryForm> {
  late final TextEditingController _nameController;
  final _formKey = GlobalKey<FormState>();

  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialName ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await widget.onSubmit(_nameController.text.trim());

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return _FormContainer(
      title: widget.initialName == null
          ? 'Create Category'
          : 'Edit Category',
      subtitle: 'Organize your menu items into categories.',
      isSubmitting: _isSubmitting,
      error: _error,
      onSubmit: _submit,
      child: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nameController,
          enabled: !_isSubmitting,
          decoration: const InputDecoration(
            labelText: 'Category name',
            hintText: 'e.g. Main Course',
            prefixIcon: Icon(Icons.category_outlined),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Category name is required.';
            }
            return null;
          },
        ),
      ),
    );
  }
}

class MenuItemForm extends StatefulWidget {
  const MenuItemForm({
    super.key,
    required this.categories,
    required this.onSubmit,
    this.initialName,
    this.initialDescription,
    this.initialPrice,
    this.initialCategoryId,
    this.initialVegetarian = false,
    this.initialAllergenInfo,
  });

  final Map<int, String> categories;

  final String? initialName;
  final String? initialDescription;
  final int? initialPrice;
  final int? initialCategoryId;
  final bool initialVegetarian;
  final String? initialAllergenInfo;

  final Future<void> Function({
    required String name,
    required String description,
    required int price,
    required bool vegetarian,
    int? category,
    String? allergenInfo,
  }) onSubmit;

  @override
  State<MenuItemForm> createState() => _MenuItemFormDialogState();
}

class _MenuItemFormDialogState extends State<MenuItemForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _allergenController;

  int? _categoryId;
  late bool _vegetarian;

  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.initialName ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.initialDescription ?? '',
    );
    _priceController = TextEditingController(
      text: widget.initialPrice?.toString() ?? '',
    );
    _allergenController = TextEditingController(
      text: widget.initialAllergenInfo ?? '',
    );

    _categoryId = widget.initialCategoryId;
    _vegetarian = widget.initialVegetarian;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _allergenController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await widget.onSubmit(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: int.parse(_priceController.text.trim()),
        vegetarian: _vegetarian,
        category: _categoryId,
        allergenInfo: _allergenController.text.trim().isEmpty
            ? null
            : _allergenController.text.trim(),
      );

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _FormContainer(
      title: widget.initialName == null
          ? 'Create Menu Item'
          : 'Edit Menu Item',
      subtitle: 'Enter the details of your menu item.',
      isSubmitting: _isSubmitting,
      error: _error,
      onSubmit: _submit,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              enabled: !_isSubmitting,
              decoration: const InputDecoration(
                labelText: 'Menu item name',
                prefixIcon: Icon(Icons.restaurant_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Name is required.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _descriptionController,
              enabled: !_isSubmitting,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Description is required.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _priceController,
              enabled: !_isSubmitting,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Price',
                prefixText: 'Rp ',
              ),
              validator: (value) {
                final price = int.tryParse(value ?? '');

                if (price == null || price <= 0) {
                  return 'Enter a valid price.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            DropdownButtonFormField<int>(
              value: _categoryId,
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: widget.categories.entries.map((entry) {
                return DropdownMenuItem<int>(
                  value: entry.key,
                  child: Text(entry.value),
                );
              }).toList(),
              onChanged: _isSubmitting
                  ? null
                  : (value) {
                      setState(() => _categoryId = value);
                    },
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _allergenController,
              enabled: !_isSubmitting,
              decoration: const InputDecoration(
                labelText: 'Allergen information (optional)',
                hintText: 'e.g. Contains peanuts, dairy',
              ),
            ),
            const SizedBox(height: 8),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Vegetarian'),
              subtitle: const Text(
                'Mark this item as suitable for vegetarians.',
              ),
              value: _vegetarian,
              onChanged: _isSubmitting
                  ? null
                  : (value) {
                      setState(() => _vegetarian = value);
                    },
            ),
          ],
        ),
      ),
    );
  }
}

class _FormContainer extends StatelessWidget {
  const _FormContainer({
    required this.title,
    required this.subtitle,
    required this.child,
    required this.isSubmitting,
    required this.onSubmit,
    this.error,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final bool isSubmitting;
  final String? error;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      constraints: const BoxConstraints(maxWidth: 480),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),

            child,

            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                error!,
                style: TextStyle(color: colorScheme.error),
              ),
            ],

            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: isSubmitting ? null : onSubmit,
                    child: isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}