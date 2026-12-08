import '../../../../core/network/http_api_client.dart';
import '../../domain/entities/account.dart';

class AccountsRemoteDataSource {
  const AccountsRemoteDataSource(this.client);

  final HttpApiClient client;

  static const _prefix = '/api/v1/accounts/';

  Future<Object?> get(String path, String token) =>
      client.request('GET', '$_prefix$path', token: token);

  Future<Object?> post(
    String path, {
    String? token,
    Map<String, Object?>? body,
  }) => client.request('POST', '$_prefix$path', token: token, body: body);

  Future<Object?> patch(String path, String token, Map<String, Object?> body) =>
      client.request('PATCH', '$_prefix$path', token: token, body: body);

  Future<Object?> delete(String path, String token) =>
      client.request('DELETE', '$_prefix$path', token: token);

  Future<Object?> uploadPhoto(String path, String token, AccountPhoto photo) =>
      client.upload(
        '$_prefix$path',
        token: token,
        field: 'photo',
        filename: photo.name,
        contentType: photo.contentType,
        bytes: photo.bytes,
      );
}
