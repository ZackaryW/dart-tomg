## 0.3.0

- Set a registry-wide `TomgRegistry.salt` or override it on a scalar field with
  `Obfus.salt`. String, integer, and double codec methods accept a `salt:` argument.
- Decode custom-salt ciphertext with `.decode(salt: ...)` using the original salt.
  Existing calls and `.deobf` getters use zero salt and preserve the existing native
  ciphertext format.
- Preserve the sign and upper bits of native-generated integer ciphertext on
  JavaScript, including obfuscated registry keys. Web callers can round-trip integers
  in JavaScript’s safe integer range. If an older web client persisted truncated
  keys, rebuild those keys from their original plaintext.
- Migrate or invalidate persisted ciphertext and encoded keys before switching salts.
  Salts diversify reversible obfuscation and ship with the application.
- Use `tomgEquals` and `tomgHash` for recursive list equality and hashing, including
  nullable values, without additional dependencies.
- Document the public runtime API and exclude tests and analyzer configuration from
  the package archive.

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
