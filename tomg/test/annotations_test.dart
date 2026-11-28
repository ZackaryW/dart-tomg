import 'package:test/test.dart';
import 'package:tomg/tomg.dart';

void main() {
  test('salts default to null and preserve custom values', () {
    expect(const TomgRegistry('a.toml', key: 'id').salt, isNull);
    expect(const Obfus().salt, isNull);
    expect(const TomgRegistry('a.toml', key: 'id', salt: 42).salt, 42);
    expect(const Obfus(salt: -1).salt, -1);
  });
  test('TomgRegistry keeps digest optional and exposes a supplied pin', () {
    const local = TomgRegistry('config.toml', key: 'id');
    const external = TomgRegistry(
      '../../config/items.toml',
      key: 'id',
      digest:
          'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    );

    expect(local.digest, isNull);
    expect(external.digest, startsWith('sha256:'));
  });
}
