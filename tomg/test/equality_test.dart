import 'package:test/test.dart';
import 'package:tomg/tomg.dart';

void main() {
  test('scalars and null retain value semantics', () {
    for (final value in [null, 'x', 1, true, 1.5]) {
      expect(tomgEquals(value, value), isTrue);
      expect(tomgHash(value), value.hashCode);
    }
    expect(tomgEquals(null, 0), isFalse);
    expect(tomgEquals(1, '1'), isFalse);
    expect(tomgEquals(1, 1.0), isTrue);
    expect(tomgHash(1), tomgHash(1.0));
  });

  test('lists compare and hash recursively with nullable values', () {
    final a = <Object?>[
      1,
      null,
      [
        'a',
        [true],
      ],
    ];
    final b = <Object?>[
      1,
      null,
      [
        'a',
        [true],
      ],
    ];
    expect(identical(a, b), isFalse);
    expect(tomgEquals(a, b), isTrue);
    expect(tomgHash(a), tomgHash(b));
    expect(tomgEquals([], <String>[]), isTrue);
    expect(tomgHash([]), tomgHash(<String>[]));
    expect(
      tomgEquals(a, [
        1,
        null,
        [
          'a',
          [false],
        ],
      ]),
      isFalse,
    );
    expect(tomgEquals([1, 2], [2, 1]), isFalse);
    expect(tomgEquals([1], [1, 2]), isFalse);
    expect(tomgEquals(null, []), isFalse);
  });
}
