import 'dart:convert';
import 'dart:typed_data';

/// The reversible, deterministic codec behind `tomg`'s field obfuscation.
///
/// This is obfuscation, not encryption: the goal is keeping a value out of a
/// `strings`/`grep` pass over a shipped build artifact (`main.dart.js`,
/// `libapp.so`, a native/desktop binary), not withstanding a determined
/// reverse-engineer. The keystream below is fixed and public - it exists so
/// the generator's encode and the runtime's decode agree, not to keep a
/// secret.
///
/// Encoding is deterministic for a given salt: equal plaintext and salt yield
/// equal ciphertext, so fields encoded with that salt can be compared without
/// decoding either one first. Different salts can produce the same ciphertext
/// for short strings that use only part of the keystream.
///
/// Integer encoding changes only the low 32 bits. Web consumers should use
/// integers within JavaScript's safe integer range.
abstract final class TomgCodec {
  static const List<int> _keystream = <int>[
    0x5A,
    0x3C,
    0x91,
    0xE7,
    0x2F,
    0x6D,
    0xB8,
    0x14,
    0xC5,
    0x79,
    0x02,
    0xAD,
    0x4B,
    0xF3,
    0x8E,
    0x61,
  ];

  static const int _intKey = 0x6D2FB814;
  static const int _doubleKeyHi = 0x5A3C91E7;
  static const int _doubleKeyLo = 0x6D2FB814;

  /// Encodes [value] to an opaque ciphertext string. Reversed by
  /// [decodeString].
  static String encodeString(String value, {int salt = 0}) {
    final bytes = utf8.encode(value);
    return base64Url.encode(_xorBytes(bytes, salt));
  }

  /// Decodes ciphertext produced by [encodeString] back to the original
  /// value.
  static String decodeString(String value, {int salt = 0}) {
    final xored = base64Url.decode(value);
    return utf8.decode(_xorBytes(xored, salt));
  }

  /// Encodes [value] to an opaque ciphertext int. Reversed by [decodeInt].
  ///
  /// XOR is its own inverse, so encode and decode are the same operation.
  static int encodeInt(int value, {int salt = 0}) {
    final low = value & 0xFFFFFFFF;
    final mask = _intKey ^ (salt & 0xFFFFFFFF);
    // Web bitwise operators truncate to 32 bits. Restore the signed high part.
    return (value - low) + (low ^ mask);
  }

  /// Decodes ciphertext produced by [encodeInt] back to the original value.
  static int decodeInt(int value, {int salt = 0}) =>
      encodeInt(value, salt: salt);

  /// Encodes [value] to an opaque ciphertext double. Reversed by
  /// [decodeDouble].
  ///
  /// Bit-XOR is its own inverse, so encode and decode are the same
  /// operation.
  static double encodeDouble(double value, {int salt = 0}) =>
      _xorDoubleBits(value, salt);

  /// Decodes ciphertext produced by [encodeDouble] back to the original
  /// value.
  static double decodeDouble(double value, {int salt = 0}) =>
      _xorDoubleBits(value, salt);

  static Uint8List _xorBytes(List<int> bytes, int salt) {
    final out = Uint8List(bytes.length);
    for (var i = 0; i < bytes.length; i++) {
      out[i] =
          bytes[i] ^
          _keystream[i % _keystream.length] ^
          ((salt >> ((i % 4) * 8)) & 0xFF);
    }
    return out;
  }

  static double _xorDoubleBits(double value, int salt) {
    final bd = ByteData(8)..setFloat64(0, value);
    final normalized = salt & 0xFFFFFFFF;
    // Split the multiplication so its low 32 bits are exact on web backends.
    final lowSalt =
        (((normalized & 0xFFFF) * 0x9E3779B1) +
            (((normalized >> 16) * 0x79B1 & 0xFFFF) << 16)) &
        0xFFFFFFFF;
    final hi = bd.getUint32(0) ^ _doubleKeyHi ^ normalized;
    final lo = bd.getUint32(4) ^ _doubleKeyLo ^ lowSalt;
    return (ByteData(8)
          ..setUint32(0, hi)
          ..setUint32(4, lo))
        .getFloat64(0);
  }
}
