import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/errors/app_failure.dart';

class AccountsLocalDataSource {
  AccountsLocalDataSource({required String baseUrl, required this.storage})
    : key = 'accounts.token.${baseUrl.replaceFirst(RegExp(r'/+$'), '')}';

  final FlutterSecureStorage storage;
  final String key;

  Future<String?> readToken() => _run(() => storage.read(key: key));
  Future<void> writeToken(String token) =>
      _run(() => storage.write(key: key, value: token));
  Future<void> deleteToken() => _run(() => storage.delete(key: key));

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException {
      throw const AppFailure(
        'Penyimpanan sesi di perangkat tidak dapat diakses.',
      );
    } on MissingPluginException {
      throw const AppFailure(
        'Penyimpanan sesi tidak tersedia di perangkat ini.',
      );
    }
  }
}
