## 0.3.0

- **Breaking change:** `tomgen` limits its public entry point to the builder, `TomgenApp`, and
  `TomgenException`. Previously re-exported implementation types are removed.
- **Breaking change:** `TomgenApp` now creates its own generator and initializer.
  Omit the `generator:` and `initializer:` named arguments when upgrading.
- **Breaking change:** Generated code requires `tomg: ^0.3.0`. Upgrade both packages together and
  regenerate model libraries and registry parts with `dart run tomgen build`.

- `tomg`: custom obfuscation salts, salt-aware decoding, and dependency-free
  structural list equality and hashing.
- `tomgen`: watch mode, Dart-define configuration, nested decoded companions,
  and value semantics and lint suppression for generated models.

- Admit compatible build 4.x and 5.x toolchains, with normal minimum-version
  constraints verified in both the workspace and isolated consumers.
- Complete public API documentation, add runnable examples, and exclude
  development files from package archives.

- Generated models now compare by field value, including lists, which affects
  sets, map keys, and state comparisons. Changing an effective salt requires
  regenerating configuration and migrating cached ciphertext and encoded keys.

- See the [tomg release notes](tomg/CHANGELOG.md) and
  [tomgen release notes](tomgen/CHANGELOG.md) for package-specific changes and
  migration details.

## 0.2.1

- `tomgen`: recognize Pub workspace glob members when resolving shared TOML
  sources, while preserving package and symlink boundaries.

- `tomg` remains at 0.2.0 for this generator-only version.

## 0.2.0

- `tomg`: optional source digest annotation.
- `tomgen`: digest-pinned workspace TOML, obfuscated registry keys, and safe
  project initialization through `tomgen init`.

- Verify the declared generator dependency lower bounds in CI.

## 0.1.0

- `tomg`: registry and obfuscation annotations, a reversible codec, scalar
  decoding extensions, and the typed decoded-companion interface.
- `tomgen`: annotation-driven typed const registries and a TOML-first CLI,
  including schema inference, nested models, enums, lists, environment
  substitution, and safe generated-file ownership.
