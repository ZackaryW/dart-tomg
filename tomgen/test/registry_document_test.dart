import 'package:test/test.dart';
import 'package:tomgen/src/registry_document.dart';

void main() {
  test('accepts 32-bit salts and dotted nested paths', () {
    for (final salt in [0, 42, -1, -0x80000000, 0xFFFFFFFF]) {
      final document = TomgRegistryDocument.parse(
        '[__tomg]\nobfuscate = ["database.password", "replicas.token"]\nsalt = $salt\n[one]\nid = "one"',
        source: 'salt.toml',
      );
      expect(document.salt, salt);
      expect(document.obfuscatedFields, {
        'database.password',
        'replicas.token',
      });
      expect(document.rows.keys, ['one']);
    }
    expect(
      TomgRegistryDocument.parse('[one]\nid = "one"', source: 'plain').salt,
      isNull,
    );
  });

  test('rejects non-integer and out-of-range salts without leaking values', () {
    for (final salt in [
      '"secret-invalid-salt"',
      'true',
      '1.5',
      '4294967296',
      '-2147483649',
    ]) {
      expect(
        () => TomgRegistryDocument.parse(
          '[__tomg]\nobfuscate = []\nsalt = $salt',
          source: 'invalid.toml',
        ),
        throwsA(
          isA<TomgDocumentException>().having(
            (e) => e.message,
            'context',
            allOf(
              contains('__tomg.salt'),
              contains('invalid.toml'),
              isNot(contains('secret-invalid-salt')),
            ),
          ),
        ),
      );
    }
  });
  test('removes valid metadata and preserves registry rows', () {
    final document = TomgRegistryDocument.parse('''
[__tomg]
obfuscate = ["url"]
[one]
id = "one"
url = "https://example.com"
''', source: 'items.toml');
    expect(document.obfuscatedFields, <String>{'url'});
    expect(document.rows.keys, <String>['one']);
  });

  test('distinguishes absent metadata from an explicit empty declaration', () {
    expect(
      TomgRegistryDocument.parse(
        '[one]\nid = "one"',
        source: 'a',
      ).obfuscatedFields,
      isNull,
    );
    expect(
      TomgRegistryDocument.parse(
        '[__tomg]\nobfuscate = []\n[one]\nid = "one"',
        source: 'b',
      ).obfuscatedFields,
      isEmpty,
    );
  });

  test('rejects malformed, unknown, and duplicate metadata', () {
    for (final source in <String>[
      '__tomg = "bad"',
      '[__tomg]\nunknown = []',
      '[__tomg]\nobfuscate = ["url", "url"]',
      '[__tomg]\nobfuscate = [1]',
    ]) {
      expect(
        () => TomgRegistryDocument.parse(source, source: 'bad.toml'),
        throwsA(isA<TomgDocumentException>()),
      );
    }
  });
}
