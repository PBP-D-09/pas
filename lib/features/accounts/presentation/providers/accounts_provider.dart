import 'package:flutter/foundation.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/account.dart';
import '../../domain/repositories/accounts_repository.dart';
import '../../domain/usecases/get_account.dart';

class AccountsProvider extends ChangeNotifier {
  AccountsProvider(this._repository) : _getAccount = GetAccount(_repository);

  final AccountsRepository _repository;
  final GetAccount _getAccount;

  Account? account;
  CustomerProfile? customer;
  TenantProfile? tenant;
  List<DietPreference> diets = const [];
  Recommendations? recommendations;
  String? sessionError;
  String? dashboardError;
  bool restoring = true;
  bool busy = false;
  bool _disposed = false;

  bool get signedIn => account != null;
  bool get isCustomer => account?.role == AccountRole.customer;

  Future<void> restore() async {
    if (busy) return;
    restoring = true;
    sessionError = null;
    try {
      await _run(() async {
        account = await _getAccount();
        await _refreshDashboard();
      });
    } on AppFailure catch (error) {
      if (error.statusCode != 401) sessionError = error.message;
    } finally {
      restoring = false;
      _notify();
    }
  }

  Future<void> login(String email, String password) =>
      _authenticate(() => _repository.login(email: email, password: password));

  Future<void> registerCustomer({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) => _authenticate(
    () => _repository.registerCustomer(
      fullName: fullName,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
    ),
  );

  Future<void> registerTenant({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String tenantName,
    required String phoneNumber,
  }) => _authenticate(
    () => _repository.registerTenant(
      fullName: fullName,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      tenantName: tenantName,
      phoneNumber: phoneNumber,
    ),
  );

  Future<void> _authenticate(Future<Account> Function() authenticate) =>
      _run(() async {
        _clearAccount();
        account = await authenticate();
        await _refreshDashboard();
      });

  Future<bool> logout() => _run(() async {
    final revoked = await _repository.logout();
    _clearAccount();
    return revoked;
  });

  Future<void> refresh() => _run(_refreshDashboard);

  Future<void> _refreshDashboard() async {
    if (!signedIn) return;
    dashboardError = null;
    try {
      if (isCustomer) {
        customer = await _repository.getCustomerProfile();
        diets = await _repository.getDiets();
        recommendations = await _repository.getRecommendations();
      } else {
        tenant = await _repository.getTenantProfile();
      }
    } on AppFailure catch (error) {
      if (error.statusCode == 401) rethrow;
      dashboardError = error.message;
    }
  }

  Future<void> updateCustomer({
    required String fullName,
    required String email,
    required DateTime? birthDate,
    required String phoneNumber,
  }) => _run(() async {
    customer = await _repository.updateCustomerProfile(
      fullName: fullName,
      email: email,
      birthDate: birthDate,
      phoneNumber: phoneNumber,
    );
  });

  Future<void> updateTenant({
    required String fullName,
    required String email,
    required String name,
    required String phoneNumber,
  }) => _run(() async {
    tenant = await _repository.updateTenantProfile(
      fullName: fullName,
      email: email,
      name: name,
      phoneNumber: phoneNumber,
    );
  });

  Future<void> uploadPhoto(AccountPhoto photo) =>
      _mutateDashboard(() => _repository.uploadPhoto(account!.role, photo));

  Future<void> toggleDiet(String code) =>
      _mutateDashboard(() => _repository.toggleDiet(code));

  Future<void> addAllergy(String name) =>
      _mutateDashboard(() => _repository.addAllergy(name));

  Future<void> deleteAllergy(int id) =>
      _mutateDashboard(() => _repository.deleteAllergy(id));

  Future<void> resetEcoPoints() => _mutateDashboard(() async {
    await _repository.resetEcoPoints();
  });

  Future<void> _mutateDashboard(Future<void> Function() mutate) =>
      _run(() async {
        try {
          await mutate();
        } on AppFailure catch (error) {
          if (error.statusCode == null ||
              error.statusCode == 404 ||
              (error.statusCode ?? 0) >= 500) {
            await _refreshDashboard();
          }
          rethrow;
        }
        await _refreshDashboard();
      });

  Future<({List<EcoActivity> eco, List<DietActivity> diet})> getHistory() =>
      _run(() async {
        final eco = await _repository.getEcoHistory();
        final diet = await _repository.getDietHistory();
        return (eco: eco, diet: diet);
      });

  Future<T> _run<T>(Future<T> Function() action) async {
    if (busy) {
      throw const AppFailure('Tunggu hingga permintaan sebelumnya selesai.');
    }
    busy = true;
    _notify();
    try {
      return await action();
    } on AppFailure catch (error) {
      if (error.statusCode == 401) {
        _clearAccount();
        await _repository.clearSession();
      }
      rethrow;
    } finally {
      busy = false;
      _notify();
    }
  }

  void _clearAccount() {
    account = null;
    customer = null;
    tenant = null;
    diets = const [];
    recommendations = null;
    dashboardError = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
