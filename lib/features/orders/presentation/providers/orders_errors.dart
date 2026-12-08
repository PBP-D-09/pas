import 'package:http/http.dart' as http;

import '../../../../core/errors/app_failure.dart';

/// True jika error berarti user perlu login (belum login atau sesi berakhir).
/// 403 (mis. akun tenant) tidak termasuk: pesannya ditampilkan apa adanya.
bool isUnauthorized(Object error) {
  return error is AppFailure && error.statusCode == 401;
}

/// Pesan yang aman ditampilkan ke pengguna untuk error dari lapisan data.
String describeError(Object error) {
  if (error is AppFailure) return error.message;
  if (error is http.ClientException) {
    return "Can't reach the SustainaBowl server. Check your connection.";
  }
  if (error is FormatException) {
    return 'The server sent an unexpected response.';
  }
  return error.toString();
}
