import 'package:test/test.dart';
import 'package:tomg/tomg.dart';

void main() {
  test('native ciphertext keys round-trip on VM and JavaScript', () {
    // Fixed keys produced by the original native XOR algorithm with salt 42.
    const registry = {-1831843864: -42, 6126811199: 4294967297};
    for (final entry in registry.entries) {
      expect(TomgCodec.decodeInt(entry.key, salt: 42), entry.value);
      expect(registry[TomgCodec.encodeInt(entry.value, salt: 42)], entry.value);
    }
    for (final value in [-9007199254740991, -1, 0, 9007199254740991]) {
      final encoded = TomgCodec.encodeInt(value, salt: 0xffffffff);
      expect(TomgCodec.decodeInt(encoded, salt: 0xffffffff), value);
    }
  });
}
