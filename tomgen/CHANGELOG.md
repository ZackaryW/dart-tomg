## 0.3.0

- **Breaking change:** `package:tomgen/tomgen.dart` now exports only the builder, `TomgenApp`, and
  `TomgenException`. Code relying on the previously re-exported implementation
  types must migrate to the supported public APIs.
- **Breaking change:** Remove `generator:` and `initializer:` from calls to
  `TomgenApp`. The dispatcher creates both services. Use `workingDirectory:`
  to select a project and `processRunner:` to customize the build_runner invocation.
- **Breaking change:** Generated code now requires `tomg: ^0.3.0`. Upgrade both packages and regenerate
  model libraries and registry parts with `dart run tomgen build`.

- `tomgen watch`: generate model libraries once, then launch `build_runner watch`
  with forwarded arguments, standard I/O, and the child process exit status.
- Structural `==`, `hashCode`, and `toString()` on generated root and nested
  models, including recursive list equality and hashing.
- `$?VAR` and `$?VAR=default` references that emit Dart compile-time environment
  expressions for non-key, non-obfuscated strings, integers, booleans, and
  their list items. Dart defines can change these values without regeneration.
- Nested scalar obfuscation, dotted metadata paths, and recursive decoded
  companions for nullable objects and model lists.
- Registry salts, field salt overrides, and validation that TOML metadata and
  annotation salts agree. Effective salt is field, then registry, then zero.
- A runnable package example demonstrating the public CLI runner.

- Support `build >=4.0.4 <6.0.0`, admitting compatible build 4.x and 5.x stacks.
- Broaden development tooling to `build_runner >=2.15.0 <3.0.0` and
  `build_test >=3.5.15 <4.0.0`. Verify the minimum stack through normal exact
  constraints shared by isolated consumers, preserving transitive compatibility.
- Emit `// ignore_for_file: type=lint` in generated models and part output.
- Exclude tests and analyzer configuration from the published archive.

- Upgrade `tomg` together with `tomgen`, then regenerate both model libraries
  and registry parts with `dart run tomgen build`.
- Generated models now compare by field value. Sets, map keys, and state
  comparisons therefore use structural equality, including list contents.
- Imports that relied on internal implementation types being re-exported by
  `package:tomgen/tomgen.dart` must use the supported public APIs. Libraries
  under `lib/src/` remain implementation details.
- All-string TOML fields remain `String`, even when a reference contains a
  numeric-looking default. Supply numeric or boolean evidence in another row
  or a `g.toml` default to infer the corresponding type.
- Compile-time references reject keys, obfuscated fields, enums, doubles, and
  malformed defaults. Existing build-time `$VAR` references remain supported.
- Re-run phase-one generation after structural TOML changes; `tomgen watch`
  starts phase one once before watching phase-two inputs.
- Before changing an effective salt, regenerate configuration and migrate any
  cached ciphertext or encoded keys. Automatic salt rotation and persisted-data
  migration are not provided.

## 0.2.1

- Recognize pub workspace glob members such as `apps/*` when bounding shared
  external TOML sources in both CLI generation and build_runner generation.
- Preserve package-only boundaries for nonmatching, invalid, absolute, and
  symlink-escaping workspace declarations.

## 0.2.0

- Widen analyzer, source_gen, and dart_style ranges to their verified lower
  bounds and enforce those bounds in CI.
- Document and test ciphertext-keyed registries for obfuscated key fields.
- Support digest-pinned TOML-first sources outside a package but inside its
  enclosing pub workspace, including fresh-clone build_runner generation and
  actionable stale-source errors.
- Add safe, idempotent `tomgen init` scaffolding for a starter registry or an
  existing TOML source, including dependency diagnostics, external build input
  configuration, conflict preflight, and rollback-capable file updates.

## 0.1.0

- Initial release.

- `source_gen`/`build_runner` builder triggered by
  [`tomg`](https://pub.dev/packages/tomg)'s `@TomgRegistry` annotation:
  parses a build-input TOML file and generates a `const Map<K, T>` registry,
  one file to one generated `part` (1:1).
- TOML tables map to constructor arguments by name; a table may omit a field
  that has a class default, and a missing required field fails the build
  naming the class, field, and table.
- `@Obfus` fields are encoded to ciphertext at build time via `tomg`'s
  codec, and a typed `<Class>Deobf` companion is generated exposing them
  decoded (and every other field passed through unchanged).
- `source` accepts a plain relative path (resolved from the annotated
  library's directory) or a `package:<pkg>/<path>` URI (resolved from the
  target package's `lib/` root), so the TOML doesn't have to sit next to
  the annotated class.
- Clear build errors, and no partial output, for a missing/unreadable TOML
  file, a TOML parse error, or a missing required field.
- Validation errors for unknown TOML fields, duplicate registry keys, and
  obfuscated doubles that cannot be represented as finite bit-preserving Dart
  constants.
- Pub workspace support keeps local sibling resolution and publishable hosted
  dependency constraints in the same checked-in manifest.
- Build-time environment substitution with required `$VAR`, fallback
  `$VAR=default`, and literal-dollar `$$` syntax; resolved values support every
  scalar field type and flow through key validation and `@Obfus` encoding.
- Nullable scalar and enum declarations while preserving optional defaults and
  required named-argument checks.
- Exact, case-sensitive Dart enum mapping, including enum registry keys and
  duplicate-key validation.
- Typed constant one-dimensional lists of supported scalars and enums, with
  per-item environment substitution and indexed validation errors.
- Clear rejection of collection registry keys, nested lists, and `@Obfus` on
  enum or collection fields.
- Optional reserved `[__tomg]` metadata with `obfuscate = ["field"]`, exact
  agreement checks against Dart `@Obfus`, metadata-safe diagnostics, and no
  generated registry entry or runtime output for the declaration.
- `tomgen` executable with `generate`, `build`, and `clean` commands for a
  two-phase TOML-first workflow configured by root `g.toml`.
- Deterministic model inference for scalars, numeric widening, nullable fields,
  defaults, flat lists, and explicitly declared scalar or list enums.
- Recursive TOML-first inference and const emission for nested tables, inline
  tables, arrays of tables, and model lists, with deterministic path-derived
  model names and no schema lock file.
- Dotted defaults and enum hints for nested leaves, including fields inside
  model-list items.
- Recursive model-first registry generation for local or imported const nested
  classes, with indexed diagnostics and validation for constructors, cycles,
  keys, and obfuscation boundaries.
- Safe generated-model ownership with content hashes, checked-in output
  adoption, atomic multi-file updates, stale cleanup, and edited-file refusal.
