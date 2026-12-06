import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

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
