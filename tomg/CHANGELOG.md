## 0.3.0

- Optional `salt` arguments on `TomgRegistry` and `Obfus` annotations.
- Salt-aware string, integer, and double codec operations and scalar
  `.decode(salt: ...)` extension methods.
- Public `tomgEquals` and `tomgHash` helpers for recursive list value equality
  and hashing, including nullable values, without additional dependencies.

- Preserve the exact existing ciphertext format when salt is zero. Existing
  codec calls and `.deobf` extension getters continue using zero salt.
- Complete public API documentation and exclude tests and analyzer configuration
  from the published archive.

- Use the same effective salt for encoding and decoding. Salt is not embedded
  in ciphertext; custom-salt values require `.decode(salt: ...)` rather than
  the zero-salt `.deobf` getter.
- Changing an effective salt changes stored ciphertext and encoded registry
  keys. Regenerate configuration and migrate or invalidate any persisted encoded
  values before switching salts. Existing persisted values need their original
  salt to decode.
- Salts diversify reversible obfuscation; they are not secret encryption keys.

## 0.2.0

- Add the optional `TomgRegistry.digest` content pin used by tomgen for
  workspace-external TOML sources while preserving existing annotation calls.

## 0.1.0

- Initial release.

- `@TomgRegistry(source, {required key})` and `@Obfus()` annotations,
  consumed by [`tomgen`](https://pub.dev/packages/tomgen) to generate a
  `const` registry from a TOML file.
- `Obfuscated<D>` - the interface an annotated class implements to expose a
  generated decode companion via `deobf`.
- `TomgCodec` - a reversible, deterministic codec for `String`, `int`, and
  `double` (obfuscation, not encryption: defeats `strings`/`grep` on a
  shipped build artifact, not a determined reverse-engineer).
- `.deobf` extension getters on `String`, `int`, and `double` that decode a
  ciphertext value produced by `TomgCodec`.
- Bit-level round-trip coverage for signed zero, finite boundaries, infinities,
  and NaN payloads.
- Documentation for `tomgen`'s optional TOML-side `[__tomg]` obfuscation
  declaration, which must match this package's Dart `@Obfus` annotations.
