import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/account.dart';

class AccountModel {
  const AccountModel(this.baseUrl);

  final Uri baseUrl;

  Account account(Map<String, dynamic> json) => Account(
    id: json['id'] as int,
    email: json['email'] as String,
    role: switch (json['account_type']) {
      'customer' => AccountRole.customer,
      'tenant' => AccountRole.tenant,
      _ => throw const AppFailure('Tipe akun tidak didukung.'),
    },
    firstName: json['first_name'] as String,
    lastName: json['last_name'] as String,
  );

  CustomerProfile customer(Map<String, dynamic> json) => CustomerProfile(
    fullName: json['full_name'] as String,
    email: json['email'] as String,
    birthDate: json['birth_date'] == null
        ? null
        : DateTime.parse(json['birth_date'] as String),
    phoneNumber: json['phone_number'] as String,
    photo: _photo(json['photo']),
    allergies: (json['allergies'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(allergy)
        .toList(),
    eco: ecoSummary(json),
  );

  TenantProfile tenant(Map<String, dynamic> json) => TenantProfile(
    fullName: json['full_name'] as String,
    email: json['email'] as String,
    name: json['name'] as String,
    phoneNumber: json['phone_number'] as String,
    photo: _photo(json['photo']),
    cuisines: List<String>.from(json['cuisines'] as List<dynamic>),
  );

  Allergy allergy(Map<String, dynamic> json) =>
      Allergy(id: json['id'] as int, name: json['name'] as String);

  DietPreference diet(Map<String, dynamic> json) => DietPreference(
    code: json['code'] as String,
    label: json['label'] as String,
    selected: json['selected'] as bool,
  );

  EcoSummary ecoSummary(Map<String, dynamic> json) => EcoSummary(
    points: json['eco_points'] as int,
    co2Saved: double.parse(json['co2_saved'].toString()),
  );

  EcoActivity ecoActivity(Map<String, dynamic> json) => EcoActivity(
    description: json['description'] as String,
    points: json['points'] as int,
    co2Saved: double.parse(json['co2_saved'].toString()),
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  DietActivity dietActivity(Map<String, dynamic> json) => DietActivity(
    summary: json['summary'] as String,
    date: DateTime.parse(json['activity_date'] as String),
  );

  Recommendations recommendations(Map<String, dynamic> json) => Recommendations(
    items: (json['recommendations'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(_recommendation)
        .toList(),
    unsupportedDiets: List<String>.from(
      json['unsupported_diets'] as List<dynamic>,
    ),
  );

  Recommendation _recommendation(Map<String, dynamic> json) => Recommendation(
    name: json['name'] as String,
    description: json['description'] as String,
    price: json['price'] as int,
    tenantName: json['tenant_name'] as String,
    allergenInfo: json['allergen_info'] as String,
    vegetarian: json['vegetarian'] as bool,
    photo: _photo(json['photo_url']),
  );

  Uri? _photo(Object? path) =>
      path is String && path.isNotEmpty ? baseUrl.resolve(path) : null;
}
