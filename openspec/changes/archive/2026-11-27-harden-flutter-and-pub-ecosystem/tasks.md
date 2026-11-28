# Tasks

## 1. Runtime Package (`tomg`) — Salted Obfuscation & Structural Equality Helpers

- [x] 1.1 Add optional `int? salt` to `@TomgRegistry` and `@Obfus` in `tomg/lib/src/annotations.dart` and verify `dart test tomg/test/annotations_test.dart` passes with unit tests covering default and custom salt values.
- [x] 1.2 Add optional `{int salt = 0}` to `TomgCodec.encodeString`, `decodeString`, `encodeInt`, `decodeInt`, `encodeDouble`, and `decodeDouble` in `tomg/lib/src/codec.dart` plus `decode({int salt = 0})` methods on the `TomgStringDeobf`, `TomgIntDeobf`, and `TomgDoubleDeobf` extensions in `tomg/lib/src/deobf.dart`, and verify `dart test tomg/test/codec_test.dart` passes with tests for zero-salt compatibility and non-zero salt diversification.
- [x] 1.3 Add `tomgEquals(Object? a, Object? b)` and `tomgHash(Object? value)` structural/list equality helpers to `tomg` (exported from `package:tomg/tomg.dart`) and verify `dart test tomg` passes with tests for scalar, nullable, and list equality/hashing.
- [x] 1.4 Update `tomg/README.md`, `tomg/CHANGELOG.md`, and `tomg/pubspec.yaml` (version `0.3.0`), add `tomg/.pubignore` to exclude `test/` and `analysis_options.yaml`, and verify `dart doc --dry-run tomg` and `dart pub -C tomg publish --dry-run` succeed with 0 warnings and no `test/` files in the archive listing.

## 2. Dependency Bounds, Public API Surface, and `tomgen watch` CLI

- [x] 2.1 Widen `build` in `tomgen/pubspec.yaml` to `'>=4.0.4 <6.0.0'`, update `tomg: ^0.3.0` (and `tomgen` version `0.3.0`), update `.github/workflows/ci.yml` and `ci_test/test/workflow_contract_test.dart` to pin `build: 4.0.4`, `build_runner: 2.15.0`, and `build_test: 3.5.15` using normal constraints in the `lowest-bounds` job, relax development tooling ranges to `build_runner: >=2.15.0 <3.0.0` and `build_test: >=3.5.15 <4.0.0`, and verify `dart test ci_test/test/workflow_contract_test.dart` passes.
- [x] 2.2 Narrow `tomgen/lib/tomgen.dart` exports to `builder.dart`, `TomgenApp`, and `TomgenException` with complete dartdoc comments on all exported classes/members, add `tomgen/.pubignore` and `tomgen/example/example.dart`, and verify `dart doc --dry-run tomgen` succeeds with 0 warnings.
- [x] 2.3 Add the `watch` command to `TomgenCommand`, `TomgenInvocation`, and `TomgenApp` in `tomgen/lib/src/cli/app.dart` (running phase-one generation and then `dart run build_runner watch` with forwarded `--` arguments), add unit tests in `tomgen/test/cli_config_test.dart` and `tomgen/test/cli_app_test.dart`, and verify `dart test tomgen/test/cli_config_test.dart tomgen/test/cli_app_test.dart` passes.

## 3. Generated Model Ergonomics — Lint Suppression & Value Equality

- [x] 3.1 Update `TomgenEmitter` (`tomgen/lib/src/cli/emitter.dart`) to emit `// ignore_for_file: type=lint` after `generatedNotice` and generate `operator ==`, `hashCode` (using `tomgEquals` / `tomgHash` for list fields), and `toString()` on all emitted root and nested models, update `tomgen/test/goldens/api_endpoint.golden` and `tomgen/test/goldens/service_plan.golden`, and verify `dart test tomgen/test/schema_emitter_test.dart tomgen/test/ownership_test.dart` passes.
- [x] 3.2 Update `TomgGenerator` (`tomgen/lib/src/tomg_generator.dart`) to emit `// ignore_for_file: type=lint` in generated part output and verify `dart test tomgen/test/tomg_generator_test.dart` passes.

## 4. Compile-Time `--dart-define` Environment Substitution (`$?VAR`)

- [x] 4.1 Update `TomgenSchema` (`tomgen/lib/src/cli/schema.dart`) and `TomgGenerator` (`tomgen/lib/src/tomg_generator.dart`) to support `$?VAR` and `$?VAR=default` on non-key, non-obfuscated `String`, `int`, and `bool` fields and list items (emitting `const String.fromEnvironment(...)`, `const int.fromEnvironment(...)`, and `const bool.fromEnvironment(...)`), while rejecting `$?VAR` on registry keys, `@Obfus` fields, `double` fields, enum fields, or malformed defaults with contextual errors, and verify unit tests in `tomgen/test/tomg_generator_test.dart` and `tomgen/test/schema_emitter_test.dart` pass.

## 5. Nested Model Field Obfuscation & Custom Salt in `tomgen`

- [x] 5.1 Extend `TomgRegistryDocument` (`tomgen/lib/src/registry_document.dart`) to parse optional integer `salt` in `[__tomg]` alongside `obfuscate` (supporting dotted field paths for nested leaves), add unit tests in `tomgen/test/registry_document_test.dart`, and verify `dart test tomgen/test/registry_document_test.dart` passes.
- [x] 5.2 Update `TomgenSchema` and `TomgenEmitter` (`tomgen/lib/src/cli/schema.dart`, `tomgen/lib/src/cli/emitter.dart`) to validate dotted nested obfuscation paths and `salt`, emit `@Obfus()` on nested scalar fields, emit `implements Obfuscated<<Model>Deobf>` and `deobf` getters on nested models with direct or transitive obfuscated fields, and emit `salt:` on `@TomgRegistry`, and verify `dart test tomgen/test/schema_emitter_test.dart` passes.
- [x] 5.3 Update `TomgGenerator` (`tomgen/lib/src/tomg_generator.dart`) to validate `[__tomg]` `salt` agreement with `@TomgRegistry.salt`, encode obfuscated root and nested scalar fields with their effective salt (field `@Obfus.salt ?? @TomgRegistry.salt ?? 0`), and emit `<NestedModel>Deobf` companion classes wired into parent companions (including `List<NestedModelDeobf>` for model lists), and verify `dart test tomgen/test/tomg_generator_test.dart` passes.
- [x] 5.4 Update `README.md`, `tomgen/README.md`, `tomgen/CHANGELOG.md`, and `PUBLISHING.md` to document `tomgen watch`, structural model equality, `$?VAR` (`--dart-define`) references, nested model obfuscation, and custom obfuscation salts, and verify all documentation links and examples match the implementation.

## 6. Workspace Integration, Example Regeneration & Release Readiness Verification

- [x] 6.1 Regenerate `example/lib/generated/*` with `dart run tomgen build` inside `example/`, add example tests in `example/test/` covering structural value equality (`==`, `hashCode`, `toString()`) and strict lint compliance, and verify `dart test` in `example/` and `git diff --exit-code -- example/lib/generated` pass.
- [x] 6.2 Run the full workspace verification suite (`dart format --output=none --set-exit-if-changed .`, `dart analyze`, `dart test tomg`, `dart test tomgen`, `dart test ci_test`, `dart pub -C tomg publish --dry-run`, `dart pub -C tomgen publish --dry-run`) and the lowest-bounds verification check (`analyzer: 10.0.1`, `build: 4.0.4`, `source_gen: 4.2.3`, `dart_style: 3.1.7`, `test: 1.31.0`, `build_runner: 2.15.0`, `build_test: 3.5.15`, using normal constraints inherited by isolated consumer fixtures) and verify every gate passes with zero warnings.

## 7. Simplify the CLI and compile-time reference parsing

- [x] 7.1 Remove the unused `generator:` and `initializer:` parameters from `TomgenApp` and construct both services internally. Document the breaking constructor change and how callers migrate in the 0.3.0 release notes. Verify the public signature, run `dart analyze` and `dart test tomgen/test/cli_app_test.dart`, and keep the existing build/watch checks for argument forwarding, failure ordering, and child exit status.
- [x] 7.2 Share the internal compile-time reference parser and fallback conversion between TOML-first inference and model-first generation. Exercise both entry points with a typed default, an empty string default, an invalid name or typed default, and an escaped reference. Run `dart test tomgen/test/schema_emitter_test.dart tomgen/test/tomg_generator_test.dart` and the example's `app_settings_test.dart` to verify diagnostics and compiled values.
