import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/account.dart';
import '../../domain/repositories/accounts_repository.dart';
import '../datasources/accounts_local_data_source.dart';
import '../datasources/accounts_remote_data_source.dart';
import '../models/account_model.dart';

class AccountsRepositoryImpl implements AccountsRepository {
  AccountsRepositoryImpl(this.remote, this.local)
    : model = AccountModel(remote.client.resolve('/'));

  final AccountsRemoteDataSource remote;
  final AccountsLocalDataSource local;
  final AccountModel model;

  String? _token;

  String get _activeToken =>
      _token ??
      (throw const AppFailure('Silakan masuk kembali.', statusCode: 401));

  @override
  Future<Account?> restoreAccount() async {
    final token = await local.readToken();
    if (token == null || token.isEmpty) return null;
    final account = _object(await remote.get('me/', token), model.account);
    _token = token;
    return account;
  }

  @override
  Future<Account> login({required String email, required String password}) =>
      _authenticate('login/', {'email': email, 'password': password});

  @override
  Future<Account> registerCustomer({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) => _authenticate('register/', {
    'full_name': fullName,
    'email': email,
    'password': password,
    'password2': passwordConfirmation,
  });

  @override
  Future<Account> registerTenant({
    required String fullName,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String tenantName,
    required String phoneNumber,
  }) => _authenticate('register/tenant/', {
    'full_name': fullName,
    'email': email,
    'password': password,
    'password2': passwordConfirmation,
    'tenant_name': tenantName,
    'phone_number': phoneNumber,
  });

  Future<Account> _authenticate(String path, Map<String, Object?> body) async {
    final response = await remote.post(path, body: body);
    final session = _object(
      response,
      (json) => (
        account: model.account(json['user'] as Map<String, dynamic>),
        token: json['token'] as String,
      ),
    );
    if (session.token.isEmpty) throw const AppFailure('Token sesi kosong.');
    try {
      await local.writeToken(session.token);
    } on AppFailure {
      if (path.startsWith('register/')) {
        throw const AppFailure(
          'Akun sudah dibuat. Sesi gagal disimpan. Silakan masuk.',
        );
      }
      rethrow;
    }
    _token = session.token;
    return session.account;
  }

  @override
  Future<bool> logout() async {
    final token = _activeToken;
    var revoked = false;
    try {
      await remote.post('logout/', token: token);
      revoked = true;
    } on AppFailure catch (error) {
      revoked = error.statusCode == 401;
    }
    await clearSession();
    return revoked;
  }

  @override
  Future<void> clearSession() async {
    await local.deleteToken();
    _token = null;
  }

  @override
  Future<CustomerProfile> getCustomerProfile() async =>
      _object(await remote.get('profile/', _activeToken), model.customer);

  @override
  Future<CustomerProfile> updateCustomerProfile({
    required String fullName,
    required String email,
    required DateTime? birthDate,
    required String phoneNumber,
  }) async => _object(
    await remote.patch('profile/', _activeToken, {
      'full_name': fullName,
      'email': email,
      'birth_date': birthDate?.toIso8601String().split('T').first,
      'phone_number': phoneNumber,
    }),
    model.customer,
  );

  @override
  Future<TenantProfile> getTenantProfile() async =>
      _object(await remote.get('tenant/', _activeToken), model.tenant);

  @override
  Future<TenantProfile> updateTenantProfile({
    required String fullName,
    required String email,
    required String name,
    required String phoneNumber,
  }) async => _object(
    await remote.patch('tenant/', _activeToken, {
      'full_name': fullName,
      'email': email,
      'name': name,
      'phone_number': phoneNumber,
    }),
    model.tenant,
  );

  @override
  Future<void> uploadPhoto(AccountRole role, AccountPhoto photo) async {
    final path = role == AccountRole.customer
        ? 'profile/photo/'
        : 'tenant/photo/';
    await remote.uploadPhoto(path, _activeToken, photo);
  }

  @override
  Future<List<DietPreference>> getDiets() async =>
      _list(await remote.get('diets/', _activeToken), model.diet);

  @override
  Future<void> toggleDiet(String code) async {
    await remote.post(
      'diets/toggle/',
      token: _activeToken,
      body: {'code': code},
    );
  }

  @override
  Future<void> addAllergy(String name) async {
    await remote.post('allergies/', token: _activeToken, body: {'name': name});
  }

  @override
  Future<void> deleteAllergy(int id) async {
    await remote.delete('allergies/$id/', _activeToken);
  }

  @override
  Future<EcoSummary> resetEcoPoints() async => _object(
    await remote.post(
      'eco-points/reset/',
      token: _activeToken,
      body: {'confirm': true},
    ),
    model.ecoSummary,
  );

  @override
  Future<List<EcoActivity>> getEcoHistory() async => _list(
    await remote.get('eco-points/history/', _activeToken),
    model.ecoActivity,
  );

  @override
  Future<List<DietActivity>> getDietHistory() async => _list(
    await remote.get('diet-activities/', _activeToken),
    model.dietActivity,
  );

  @override
  Future<Recommendations> getRecommendations() async => _object(
    await remote.get('recommendations/', _activeToken),
    model.recommendations,
  );

  T _object<T>(Object? data, T Function(Map<String, dynamic>) parse) {
    try {
      return parse(data as Map<String, dynamic>);
    } on TypeError {
      throw const AppFailure('Respons Accounts tidak valid.');
    } on FormatException {
      throw const AppFailure('Format data Accounts tidak valid.');
    }
  }

  List<T> _list<T>(Object? data, T Function(Map<String, dynamic>) parse) {
    if (data is! List<dynamic>) {
      throw const AppFailure('Daftar Accounts tidak valid.');
    }
    return data.map((item) => _object(item, parse)).toList();
  }
}
