import '../../../../core/errors/app_failure.dart';

/// Pembaca JSON yang ketat: field yang hilang atau salah tipe dianggap
/// respons server tidak valid, bukan diam-diam diganti nilai default.
class JsonReader {
  const JsonReader(this.json, this.context);

  factory JsonReader.of(Object? value, String context) {
    if (value is Map<String, Object?>) return JsonReader(value, context);
    throw AppFailure('Respons $context dari server tidak valid.');
  }

  final Map<String, Object?> json;
  final String context;

  Never _invalid(String key) =>
      throw AppFailure('Respons $context dari server tidak valid ($key).');

  int integer(String key) => switch (json[key]) {
    final int value => value,
    _ => _invalid(key),
  };

  double number(String key) => switch (json[key]) {
    final num value => value.toDouble(),
    _ => _invalid(key),
  };

  String string(String key) => switch (json[key]) {
    final String value => value,
    _ => _invalid(key),
  };

  /// String opsional: `null` atau string kosong jika field tidak dikirim.
  String optionalString(String key) => switch (json[key]) {
    null => '',
    final String value => value,
    _ => _invalid(key),
  };

  bool boolean(String key) => switch (json[key]) {
    final bool value => value,
    _ => _invalid(key),
  };

  List<Object?> list(String key) => switch (json[key]) {
    final List<Object?> value => value,
    _ => _invalid(key),
  };

  JsonReader object(String key) => switch (json[key]) {
    final Map<String, Object?> value => JsonReader(value, context),
    _ => _invalid(key),
  };
}
