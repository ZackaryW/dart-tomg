## 0.3.0

- **Breaking change** — The public `tomgen` entry point exports the builder,
  `TomgenApp`, and `TomgenException`. Remove the `generator:` and `initializer:`
  arguments from `TomgenApp` calls.
- **Breaking change** — Generated code requires `tomg: ^0.3.0`. For checked-in
  TOML-first models, run `dart run tomgen generate` then `dart run tomgen clean` with
  the old generator and matching inputs. Upgrade both packages to 0.3.0, then run
  `dart run tomgen build`.
- Configure obfuscation salts per registry or field. Migrate cached ciphertext and
  encoded keys before switching salts. JavaScript now decodes native-generated
  negative and wide integer keys consistently.
- Generate decoded companions for nested models and encode obfuscated constructor
  defaults. Registries sharing a nested model in one library must use compatible
  field salts.
- Generated models compare and hash by field value, including list contents and
  fields named `other`. This affects sets, map keys, and state comparisons.
- Use Dart defines for supported configuration values and `tomgen watch` for registry
  rebuilds. Generated files suppress lints.
- Support compatible build 4.x and 5.x toolchains. Both packages include documented
  public APIs and runnable examples and exclude development files from their
  archives.
- See the [runtime release notes](tomg/CHANGELOG.md) and [generator release
  notes](tomgen/CHANGELOG.md) for package-specific changes.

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
