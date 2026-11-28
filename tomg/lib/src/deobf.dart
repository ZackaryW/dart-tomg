import 'codec.dart';

/// Decodes a ciphertext [String] produced by `tomgen`'s field obfuscation
/// back to its original plaintext, at runtime.
extension TomgStringDeobf on String {
  /// Decodes using the default zero salt.
  String get deobf => decode();

  /// Decodes using the same [salt] used during encoding.
  String decode({int salt = 0}) => TomgCodec.decodeString(this, salt: salt);
}

/// Decodes a ciphertext [int] produced by `tomgen`'s field obfuscation back
/// to its original plaintext, at runtime.
extension TomgIntDeobf on int {
  /// Decodes using the default zero salt.
  int get deobf => decode();

  /// Decodes using the same [salt] used during encoding.
  int decode({int salt = 0}) => TomgCodec.decodeInt(this, salt: salt);
}

/// Decodes a ciphertext [double] produced by `tomgen`'s field obfuscation
/// back to its original plaintext, at runtime.
extension TomgDoubleDeobf on double {
  /// Decodes using the default zero salt.
  double get deobf => decode();

  /// Decodes using the same [salt] used during encoding.
  double decode({int salt = 0}) => TomgCodec.decodeDouble(this, salt: salt);
}
