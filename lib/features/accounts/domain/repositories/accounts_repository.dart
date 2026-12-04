import '../entities/account.dart';

abstract interface class AccountsRepository {
  Future<Account?> restoreAccount();
  Future<Account> login({required String email, required String password});
  Future<Account> registerCustomer({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  });
  Future<Account> registerTenant({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String tenantName,
    required String phoneNumber,
  });
  Future<bool> logout();
  Future<void> clearSession();

  Future<CustomerProfile> getCustomerProfile();
  Future<CustomerProfile> updateCustomerProfile({
    required String fullName,
    required String email,
    required DateTime? birthDate,
    required String phoneNumber,
  });
  Future<TenantProfile> getTenantProfile();
  Future<TenantProfile> updateTenantProfile({
    required String fullName,
    required String email,
    required String name,
    required String phoneNumber,
  });
  Future<void> uploadPhoto(AccountRole role, AccountPhoto photo);

  Future<List<DietPreference>> getDiets();
  Future<void> toggleDiet(String code);
  Future<void> addAllergy(String name);
  Future<void> deleteAllergy(int id);
  Future<EcoSummary> resetEcoPoints();
  Future<List<EcoActivity>> getEcoHistory();
  Future<List<DietActivity>> getDietHistory();
  Future<Recommendations> getRecommendations();
}
