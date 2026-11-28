## 0.3.0

- **Breaking change** — `package:tomgen/tomgen.dart` now exports only the builder,
  `TomgenApp`, and `TomgenException`. Migrate imports that relied on previously
  exported implementation types to those public APIs.
- **Breaking change** — Remove `generator:` and `initializer:` from `TomgenApp`
  calls. The dispatcher creates both services. Use `workingDirectory:` to select a
  project and `processRunner:` to customize the build_runner invocation.
- **Breaking change** — Generated code requires `tomg: ^0.3.0`. For a checkout with
  checked-in TOML-first models, start with unedited models and matching TOML,
  configuration, and build-time environment. With the old generator, run
  `dart run tomgen generate` to establish ownership, then `dart run tomgen clean` to
  remove those models. Upgrade both packages to 0.3.0 and run `dart run tomgen build`
  to regenerate models and registry parts. Model-first projects can upgrade both
  packages and rebuild directly.
- Run `tomgen watch` to generate models once and launch `build_runner watch` with
  forwarded arguments, standard I/O, and exit status. Rerun phase-one generation
  after structural TOML changes.
- Generated root and nested models implement structural `==`, `hashCode`, and
  `toString()`. Sets, map keys, and state comparisons use field values, including
  list contents and fields named `other`.
- Use `$?VAR` and `$?VAR=default` for Dart defines on non-key, non-obfuscated
  strings, integers, booleans, and their list items. All-string fields stay strings
  unless another row or a `g.toml` default supplies type evidence. Unsupported fields
  and malformed defaults fail generation. Existing build-time `$VAR` references
  remain supported.
- Obfuscate nested scalar fields with dotted metadata paths. Decoded companions
  support nullable objects and model lists. TOML-first constructor defaults for
  obfuscated fields use the field’s effective salt.
- Set salts per registry or override them per field. TOML and annotation salts must
  agree. Regenerate and migrate cached ciphertext or encoded keys before switching
  salts.
- Registries in the same Dart library reuse the decoded companion for a shared model
  when its fields use the same effective salts. Conflicting decoders produce a build
  error identifying both registries.
- Support `build >=4.0.4 <6.0.0`, `build_runner >=2.15.0 <3.0.0`, and
  `build_test >=3.5.15 <4.0.0`. CI tests the minimum supported stack in the
  workspace and isolated consumers.
- Emit `// ignore_for_file: type=lint` in generated model libraries and registry
  parts.
- Document the builder, include a runnable CLI example, and exclude tests and
  analyzer configuration from the package archive.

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
