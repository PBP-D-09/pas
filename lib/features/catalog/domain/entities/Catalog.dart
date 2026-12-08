class TenantCuisine {
  const TenantCuisine({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;
}

class AllergenIngredient {
  const AllergenIngredient({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.description,
    required this.photo,
    required this.category,
    required this.allergenInfo,
    required this.vegetarian,
    required this.price,
  });

  final String id;
  final int tenantId;
  final String name;
  final String description;
  final String? photo;
  final int? category;
  final String? allergenInfo;
  final bool vegetarian;
  final int price;
}

class MenuCategory {
  const MenuCategory({
    required this.id,
    required this.tenantId,
    required this.name,
  });

  final int id;
  final int tenantId;
  final String name; 
}