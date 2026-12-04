enum AccountRole { customer, tenant }

class Account {
  const Account({
    required this.id,
    required this.email,
    required this.role,
    required this.firstName,
    required this.lastName,
  });

  final int id;
  final String email;
  final AccountRole role;
  final String firstName;
  final String lastName;
}

class CustomerProfile {
  const CustomerProfile({
    required this.fullName,
    required this.email,
    required this.birthDate,
    required this.phoneNumber,
    required this.photo,
    required this.allergies,
    required this.eco,
  });

  final String fullName;
  final String email;
  final DateTime? birthDate;
  final String phoneNumber;
  final Uri? photo;
  final List<Allergy> allergies;
  final EcoSummary eco;
}

class TenantProfile {
  const TenantProfile({
    required this.fullName,
    required this.email,
    required this.name,
    required this.phoneNumber,
    required this.photo,
    required this.cuisines,
  });

  final String fullName;
  final String email;
  final String name;
  final String phoneNumber;
  final Uri? photo;
  final List<String> cuisines;
}

class Allergy {
  const Allergy({required this.id, required this.name});

  final int id;
  final String name;
}

class DietPreference {
  const DietPreference({
    required this.code,
    required this.label,
    required this.selected,
  });

  final String code;
  final String label;
  final bool selected;
}

class EcoSummary {
  const EcoSummary({required this.points, required this.co2Saved});

  final int points;
  final double co2Saved;
}

class EcoActivity {
  const EcoActivity({
    required this.description,
    required this.points,
    required this.co2Saved,
    required this.createdAt,
  });

  final String description;
  final int points;
  final double co2Saved;
  final DateTime createdAt;
}

class DietActivity {
  const DietActivity({required this.summary, required this.date});

  final String summary;
  final DateTime date;
}

class Recommendation {
  const Recommendation({
    required this.name,
    required this.description,
    required this.price,
    required this.tenantName,
    required this.allergenInfo,
    required this.vegetarian,
    required this.photo,
  });

  final String name;
  final String description;
  final int price;
  final String tenantName;
  final String allergenInfo;
  final bool vegetarian;
  final Uri? photo;
}

class Recommendations {
  const Recommendations({required this.items, required this.unsupportedDiets});

  final List<Recommendation> items;
  final List<String> unsupportedDiets;
}

class AccountPhoto {
  const AccountPhoto({
    required this.name,
    required this.contentType,
    required this.bytes,
  });

  final String name;
  final String contentType;
  final List<int> bytes;
}
