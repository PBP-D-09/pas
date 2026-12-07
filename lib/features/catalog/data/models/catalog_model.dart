import '../../domain/entities/catalog.dart';

class TenantCuisineModel {
  const TenantCuisineModel({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory TenantCuisineModel.fromJson(Map<String, dynamic> json) {
    return TenantCuisineModel(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }

  TenantCuisine toEntity() {
    return TenantCuisine(
      id: id,
      name: name
    );
  }
}

class AllergenIngredientModel {
  const AllergenIngredientModel({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory AllergenIngredientModel.fromJson(Map<String, dynamic> json) {
    return AllergenIngredientModel(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }

  AllergenIngredient toEntity() {
    return AllergenIngredient(
      id: id,
      name: name
    );
  }
}

class AllergenIngredient {
  const AllergenIngredient({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;
}

class MenuItemModel {
  const MenuItemModel({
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

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    return MenuItemModel(
      id: json['id'] as String,
      tenantId: json['tenantId'] as int,
      name: json['name'] as String,
      description: json['description'] as String,
      photo: json['photo'] as String?,
      category: json['category'] as int?,
      allergenInfo: json['allergen_info'] as String?,
      vegetarian: json['vegetarian'] as bool,
      price: json['price'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tenantId': tenantId,
      'name': name,
      'description': description,
      'photo': photo,
      'category': category,
      'allergen_info': allergenInfo,
      'vegetarian': vegetarian,
      'price': price,
    };
  }

  // MenuItemModel -> MenuItem entity
  MenuItem toEntity() {
    return MenuItem(
      id: id,
      tenantId: tenantId,
      name: name,
      description: description,
      photo: photo,
      category: category,
      allergenInfo: allergenInfo,
      vegetarian: vegetarian,
      price: price,
    );
  }
}

class MenuCategoryModel{
  const MenuCategoryModel({
    required this.id,
    required this.tenantId,
    required this.name,
  });

  final int id;
  final int tenantId;
  final String name;

  factory MenuCategoryModel.fromJson(Map<String, Object?> json) {
    return MenuCategoryModel(
      id: json['id'] as int,
      tenantId: json['tenantId'] as int,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "tenantId": tenantId,
      "name": name,
    };
  }

  MenuCategory toEntity() {
    return MenuCategory(
      id: id,
      tenantId: tenantId,
      name: name
    );
  }
}