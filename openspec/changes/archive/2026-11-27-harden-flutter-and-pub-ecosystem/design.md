# Design

## Context

See `proposal.md` for motivation. `dart-tomg` consists of two published packages in a Pub workspace:
- `tomg`: zero-dependency runtime library (`@TomgRegistry`, `@Obfus`, `Obfuscated<D>`, `TomgCodec`, `.deobf` extensions).
- `tomgen`: CLI (`init`, `generate`, `build`, `clean`) and `source_gen` `SharedPartBuilder` (`TomgGenerator`).

Currently:
1. `tomgen/pubspec.yaml` constrains `build: ^4.0.0`, blocking `build 5.0.0` and `build_runner 2.17+`.
2. `tomgen/lib/tomgen.dart` re-exports internal CLI implementation files without dartdoc comments, and neither package has a `.pubignore` to exclude `test/` from published archives.
3. Phase-one (`TomgenEmitter`) and phase-two (`TomgGenerator`) outputs lack `// ignore_for_file: type=lint`, and phase-one models do not implement `operator ==`, `hashCode`, or `toString()`.
4. Environment substitution (`$VAR` / `$VAR=default`) only reads `Platform.environment` during `build_runner`, with no syntax for emitting Dart's compile-time `String.fromEnvironment` / `int.fromEnvironment` / `bool.fromEnvironment` (`--dart-define`).
5. `@Obfus` is rejected on fields inside nested models, and `TomgCodec` uses only a fixed static keystream with no per-project or per-field salt customization.

## Goals / Non-Goals

**Goals:**
- Allow `tomgen` to resolve with both `build 4.x` (pinned at `4.0.4` in `lowest-bounds` CI) and `build 5.x` (`build_runner 2.17+`).
- Ensure 100% public API dartdoc coverage on `tomg` and `tomgen`, lean published tarballs via `.pubignore`, and runnable `example/example.dart` in both packages.
- Make generated code zero-warning under strict Flutter/Dart lint suites and support value equality (`==`, `hashCode`, `toString()`) on generated models.
- Add `tomgen watch` for continuous `build_runner watch` development.
- Add `$?VAR` and `$?VAR=default` syntax to emit `const String/int/bool.fromEnvironment(...)` expressions in generated registries.
- Support `@Obfus` on scalar fields inside nested models (including dotted paths in `__tomg.obfuscate`) and optional 32-bit `salt` diversification in `TomgCodec`, `@TomgRegistry`, `@Obfus`, and `[__tomg]`.

**Non-Goals:**
- Runtime TOML parsing or `.env` file parsing at runtime (`tomg` remains zero-dependency and compile-time-constant focused).
- Cryptographic encryption (salted obfuscation remains deterministic reversible XOR/base64url obfuscation to defeat static binary string scans).
- Obfuscating `double` values that produce non-finite or non-round-tripping IEEE-754 literals under the selected salt.

## Decisions

### 1. Dependency Range & Public API Surface
- **Decision**: Widen `build` in `tomgen/pubspec.yaml` to `'>=4.0.4 <6.0.0'` and add `build: 4.0.4` to `.github/workflows/ci.yml` (`lowest-bounds` job) and `ci_test/test/workflow_contract_test.dart`.
- **Rationale**: `source_gen 4.3.1` already supports `build: >=3.0.2 <6.0.0`. Widening `build` unblocks `build 5.0.0` and `build_runner 2.17.1` immediately while keeping lower-bound verification intact.
- **Compatible ranges and verification pins**: Keep runtime generator dependency ranges broad (`analyzer: >=10.0.1 <15.0.0`, `build: >=4.0.4 <6.0.0`, `source_gen: >=4.2.3 <5.0.0`, `dart_style: >=3.1.7 <4.0.0`). Relax development tooling to `build_runner: >=2.15.0 <3.0.0` and `build_test: >=3.5.15 <4.0.0`. Pin the compatible minimum stack using normal root development dependencies via `dart pub add --dev` in CI, including `build_runner: 2.15.0`, `build_test: 3.5.15`, and `test: 1.31.0`; do not force incompatible tooling with dependency overrides. Isolated consumers inherit these normal verification constraints. The default job resolves current compatible releases, including build 5.x.
- **Evidence for the minimum**: `build 4.0.0` requires analyzer below 9 and imports the removed `element2.dart` API; `build 4.0.4` supports analyzer 10. Newer build_runner releases need newer build APIs, so a coherent older runner/test pair is necessary for minimum-stack verification. The minimum is raised only to the compatible API floor; consumer dependencies remain ranges.
- **Public Exports**: Narrow `tomgen/lib/tomgen.dart` to `export 'builder.dart';`, `export 'src/cli/app.dart' show TomgenApp;`, and `export 'src/cli/errors.dart' show TomgenException;`, and ensure every exported symbol has dartdoc comments. Internal tests already import `package:tomgen/src/...` directly.

### 2. Generated Model Lint Suppression & Structural Equality
- **Decision**:
  - Prepend `// ignore_for_file: type=lint` to `generatedNotice` in `TomgenEmitter` and at the top of `TomgGenerator.generateForAnnotatedElement` output.
  - In `TomgenEmitter`, generate `operator ==`, `hashCode`, and `toString()` on every emitted root and nested model class. For `List<T>` fields (including `List< T >?`), emit a small private or inline helper comparison in the generated library (or use a helper in `package:tomg/tomg.dart`, e.g., `tomgEquals` / `tomgHash`) so generated models remain dependency-free beyond `package:tomg/tomg.dart`!
- **Rationale**: Putting `tomgEquals(Object? a, Object? b)` and `tomgHash(Object? value)` in `package:tomg/tomg.dart` (which generated model files already import!) keeps generated model classes clean, concise, and readable without repeating list-equality loops in every generated file or adding `package:collection` to consuming apps.

### 3. Compile-Time `--dart-define` Syntax (`$?VAR` and `$?VAR=default`)
- **Decision**:
  - A TOML string starting with `$?` (e.g., `$?API_URL` or `$?PORT=8080`) denotes a Dart compile-time environment reference.
  - Supported on non-obfuscated, non-key `String`, `int`, and `bool` fields (and `List<String>`, `List<int>`, `List<bool>` items).
  - Phase-one schema inference (`TomgenSchema`) treats `$?VAR` strings as compatible with `String`—and when a default is provided (`$?PORT=8080`, `$?ENABLED=true`), or when another row supplies an `int`/`bool`, inference recognizes the target scalar type! Specifically, if a row has `$?PORT=8080` and no other row has a plain string, or if `g.toml` defaults specify an `int`/`bool`, or in single-row registries:
    - Keep `$?VAR` inference predictable: in TOML, `$?VAR` is written as a string literal. During phase-one inference, if all observations of a field are strings (including `$?VAR`), it infers `String` unless `g.toml` `[targets.<t>.defaults]` provides an `int` or `bool` default or another row provides an `int` or `bool` literal! Even better: allow `$VAR` and `$?VAR` strings to adopt `int`, `double` (for `$VAR`), or `bool` when another row or `g.toml` default provides `int`/`double`/`bool` evidence!
  - In phase-two (`TomgGenerator`), `$?VAR` emits:
    - `String`: `const String.fromEnvironment("VAR")` (or `const String.fromEnvironment("VAR", defaultValue: "...")`; inside an already-`const` map context, `String.fromEnvironment("VAR")` is a valid constant expression).
    - `int`: `int.fromEnvironment("VAR", defaultValue: 8080)`
    - `bool`: `bool.fromEnvironment("VAR", defaultValue: true)`
  - Reject `$?VAR` on registry keys (map keys could collide at compile time without generator visibility), `@Obfus` fields (ciphertext cannot be computed at build time for a value supplied later to `flutter build --dart-define`), `double` fields (Dart has no `double.fromEnvironment`), and enum fields.

### 4. Nested Model Obfuscation & Custom Salt
- **Decision**:
  - **Custom Salt**:
    - `TomgRegistry(this.source, {required this.key, this.digest, this.salt})` and `Obfus({this.salt})`.
    - `[__tomg]` supports optional `salt = <int>`.
    - `TomgCodec` methods (`encodeString`, `decodeString`, `encodeInt`, `decodeInt`, `encodeDouble`, `decodeDouble`) accept `{int salt = 0}`.
    - When `salt != 0`, `salt` (masked to 32-bit unsigned `salt & 0xFFFFFFFF`) is mixed into the 16-byte keystream (`(_keystream[i] ^ ((salt >> ((i % 4) * 8)) & 0xFF)) & 0xFF`), `_intKey ^ (salt & 0xFFFFFFFF)`, and `_doubleKeyHi ^ (salt & 0xFFFFFFFF)` / `_doubleKeyLo ^ ((salt * 0x9E3779B1) & 0xFFFFFFFF)`. When `salt == 0`, the exact existing constants are used so all existing ciphertexts remain 100% identical.
  - **Nested `@Obfus`**:
    - A nested model class in a `@TomgRegistry` graph may have `@Obfus` on `String`, `int`, or `double` fields, or contain a child model/list-of-models with `@Obfus` fields.
    - For any nested model `M` that directly or transitively has `@Obfus` fields, `TomgGenerator` emits `class MDeobf` in the `.g.dart` part, and `TomgenEmitter` emits `implements Obfuscated<MDeobf>` and `MDeobf get deobf => MDeobf(this);` on `M`.
    - In the parent companion `ParentDeobf`:
      - If a field `child` has type `M` (or `M?`) where `M` has obfuscated descendants, `ParentDeobf` exposes `MDeobf get child => _o.child.deobf;` (or `MDeobf? get child => _o.child?.deobf;`).
      - If a field `items` has type `List<M>` (or `List<M>?`) where `M` has obfuscated descendants, `ParentDeobf` exposes `List<MDeobf> get items => _o.items.map((e) => e.deobf).toList(growable: false);` (or `List<MDeobf>? get items => _o.items?.map((e) => e.deobf).toList(growable: false);`).
    - In `[__tomg]`, `obfuscate` entries for nested fields use dotted paths matching the field hierarchy (e.g. `"database.password"`, `"replicas.token"`), consistent with `g.toml` defaults and enums.

### 5. CLI construction and compile-time reference parsing

`TomgenApp` constructs its generator and initializer. Repository callers only substitute the child process runner, working directory, or sinks. Keep that constructor surface and document the two removed named arguments in the 0.3.0 migration notes. The current build/watch dispatch already runs phase one once and forwards the child exit status. Its existing tests cover the watch contract.

Move the common `$?VAR` grammar and typed fallback conversion from `cli/schema.dart` and `tomg_generator.dart` into one internal Dart implementation used by both. Schema inference still chooses the scalar type from row and default evidence. The builder still emits the corresponding const expression. Each caller supplies its own source and field context for diagnostics. Preserve the distinction between an absent default and an empty string default, decimal integer parsing, exact lowercase booleans, `$$` escaping, and build-time `$VAR` lookup.

## Risks / Trade-offs

- **[Risk] Existing golden files and `example/lib/generated/*` will change due to `// ignore_for_file: type=lint` and `==`/`hashCode`/`toString()`** → Mitigation: Update golden files and regenerate `example/lib/generated/*` as part of the change tasks, and verify that both default and `lowest-bounds` stacks produce identical output.
- **[Risk] `OwnershipStore` checks `content.startsWith(generatedNotice)` when adopting or verifying phase-one files** → Mitigation: Keep `generatedNotice` as the first two lines (`// GENERATED CODE - DO NOT MODIFY BY HAND.\n// Generated by tomgen from g.toml.\n`) and emit `// ignore_for_file: type=lint` immediately after `generatedNotice` so existing ownership prefix checks remain 100% compatible.
