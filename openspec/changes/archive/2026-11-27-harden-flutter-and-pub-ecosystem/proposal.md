# Proposal

## Why

Consuming Flutter and Dart applications face dependency conflicts on modern `build_runner` (`2.17+` / `build 5.0.0`), pub.dev (`pana`) package-scoring and tarball bloat from un-documented internal CLI re-exports and bundled test suites, and analyzer friction when strict consumer lint rules (`flutter_lints` / `very_good_analysis`) scan generated code or when widgets compare model instances by value. Furthermore, Flutter applications lack a bridge between TOML registries and compile-time `--dart-define` / `--dart-define-from-file` configuration, cannot obfuscate scalar fields inside nested models, and cannot customize obfuscation key material per target or registry.

## What Changes

- **BREAKING** for callers that pass `generator:` or `initializer:` to `TomgenApp`. The dispatcher will construct both services internally. Its constructor will continue to accept the working directory, output and error sinks, and process runner used by CLI callers and tests.
- Use the same compile-time reference parser in TOML-first schema inference and model-first generation. Both entry points must agree on variable names and typed defaults. The existing `watch` command already generates models once and delegates subsequent builds to `build_runner watch`.
- **Widen `build` dependency and harden pub.dev packaging (`tomg` & `tomgen`)**:
  - Expand `tomgen`'s `build` constraint from `^4.0.0` to `'>=4.0.4 <6.0.0'` so consumers can resolve `build 5.x` and `build_runner 2.17+` while preserving verified lower-bound support (`build: 4.0.4`) in CI.
  - Relax development runner/test ranges and verify a mutually compatible minimum stack using normal constraints, inherited by isolated consumers, instead of bypassing transitive compatibility with dependency overrides.
  - Trim `package:tomgen/tomgen.dart` exports to the public builder entry point and documented CLI entry points (`TomgenApp`, `TomgenException`), keeping internal CLI implementation classes under `lib/src/` so public API dartdoc coverage reaches 100%.
  - Add `.pubignore` to `tomg` and `tomgen` so `test/` and `analysis_options.yaml` are excluded from published pub.dev archives, and add a runnable `tomgen/example/example.dart` entry point for pub.dev's automated example parser.
- **Flutter consumer DX & generated code ergonomics**:
  - Emit `// ignore_for_file: type=lint` in phase-one generated model libraries (`<target>.dart`) and phase-two generated part files (`<target>.g.dart`) so strict consumer analyzers never fail on generated code.
  - Emit `@immutable`-compatible structural value equality (`operator ==`, `hashCode`, including deep list equality for `List<T>` fields) and readable `toString()` on phase-one generated root and nested models so Flutter widgets, state management, and tests can compare constructed models by value.
  - Add `dart run tomgen watch` to run phase-one model generation and then launch `dart run build_runner watch` (forwarding arguments after `--`) for continuous development workflows.
- **Compile-time `--dart-define` environment substitution (`$?VAR` / `$?VAR=default`)**:
  - Extend environment reference syntax with `$?VAR` and `$?VAR=default` for non-obfuscated `String`, `int`, and `bool` fields (and scalar list items of those types), emitting Dart compile-time environment lookups (`String.fromEnvironment`, `int.fromEnvironment`, `bool.fromEnvironment`) directly in the generated `const` registry so Flutter `--dart-define` and `--dart-define-from-file` work without re-running `build_runner`.
- **Nested model field obfuscation & per-registry custom obfuscation salt**:
  - Support `@Obfus()` on scalar (`String`, `int`, `double`) fields inside nested const models (both model-first and TOML-first via dotted field paths in `__tomg.obfuscate`, e.g., `"database.password"` or `"replicas.token"`), generating typed `<NestedModel>Deobf` companions and exposing them recursively through the parent companion (`entry.deobf.database.password`, `entry.deobf.replicas[0].token`).
  - Support an optional `salt` integer in `@TomgRegistry(source, key: ..., salt: 0x...)`, `@Obfus(salt: 0x...)`, and `[__tomg]` (`salt = 0x...`) mixed into `TomgCodec` encode/decode operations so applications can diversify ciphertext across projects or targets instead of sharing only the single global static keystream.

## Capabilities

### New Capabilities

None. All additions extend existing cohesive capabilities.

### Modified Capabilities

- `release-readiness`: Widen `build` to `'>=4.0.4 <6.0.0'`, pin `build: 4.0.4` in the lowest-bounds CI job, exclude `test/` and `analysis_options.yaml` from published archives via `.pubignore`, enforce 100% public API documentation coverage on `tomg` and `tomgen`, and provide a runnable `tomgen/example/example.dart`.
- `toml-first-generation`: Emit `// ignore_for_file: type=lint`, structural `operator ==`, `hashCode`, and `toString()` on generated root and nested models, add the `tomgen watch` CLI command, and support dotted nested paths plus optional `salt` in `[__tomg]` during phase-one model emission.
- `toml-codegen`: Emit `// ignore_for_file: type=lint` in generated part output and support compile-time `--dart-define` environment expressions (`String.fromEnvironment`, `int.fromEnvironment`, `bool.fromEnvironment`) in generated `const` constructions.
- `environment-substitution`: Add `$?VAR` and `$?VAR=default` syntax for compile-time `--dart-define` lookup on non-obfuscated `String`, `int`, and `bool` fields and list items, with clear validation errors for unsupported types (`double`, enums, registry keys, or `@Obfus` fields).
- `field-obfuscation`: Allow `@Obfus` on scalar fields inside reachable nested models (and dotted field paths in `__tomg.obfuscate`), generate recursive `<NestedModel>Deobf` views accessible through parent companions (including `List<NestedModelDeobf>` for model lists), and support optional custom `salt` diversification in `TomgCodec`, `@TomgRegistry`, `@Obfus`, and `[__tomg]`.

## Impact

- **`tomg`**:
  - `TomgRegistry` and `Obfus` annotations gain an optional `int? salt` parameter.
  - `TomgCodec` and `.deobf` helpers support an optional `int salt = 0` parameter while remaining 100% backward-compatible with existing 0-salt calls and extension getters.
  - Added `tomg/.pubignore`.
- **`tomgen`**:
  - `pubspec.yaml` widens `build: '>=4.0.4 <6.0.0'` and bumps `tomg` dependency accordingly.
  - `lib/tomgen.dart` narrows public exports to documented public entry points.
  - `TomgenEmitter` emits lint-ignore headers, `operator ==`, `hashCode`, `toString()`, nested `@Obfus` annotations, `Obfuscated<D>` on obfuscated nested models, and `salt` arguments.
  - `TomgGenerator` emits lint-ignore headers, `$?VAR` `.fromEnvironment` constant expressions, salted ciphertext and decode calls, and nested `<Model>Deobf` companion classes.
  - `TomgenApp` and `TomgenInvocation` add the `watch` subcommand.
  - Added `tomgen/.pubignore` and `tomgen/example/example.dart`.
- **CI & Verification (`ci_test`, `example`, `.github/workflows/ci.yml`)**:
  - `lowest-bounds` job pins `build: 4.0.4`.
  - Golden files and `example/lib/generated/*` updated to reflect the enhanced generated model and part output.
