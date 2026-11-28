# Spec Delta

## ADDED Requirements

### Requirement: Generated models support structural value equality and string representation

Each phase-one generated root model and nested model SHALL implement structural value equality (`operator ==` and `hashCode`, including element-by-element equality for `List<T>` fields) and a deterministic `toString()` representation listing the model name and its field values.

#### Scenario: Two identically constructed models compare equal

- **WHEN** consumer code constructs a generated root or nested model with the same field and list values as a generated registry entry
- **THEN** `==` returns `true` and both instances produce identical `hashCode` and `toString()` values

#### Scenario: Models with differing list elements compare unequal

- **WHEN** two instances of a generated model differ only in one element of a `List<T>` field
- **THEN** `==` returns `false`

## MODIFIED Requirements

### Requirement: Complete generated model library

The CLI SHALL generate a formatted Dart library for each target containing a generated-file notice, a `// ignore_for_file: type=lint` directive, the `tomg` import, a `.g.dart` part directive, any enum declarations, an annotated model with a const named-parameter constructor, structural value equality (`operator ==`, `hashCode`, `toString()`), and a public `<lowerCamelModelName>Registry` alias for the phase-two registry. The annotation SHALL use an `asset:` URI containing the package name and configured source path (or the digest-pinned relative path for external sources) and any configured `salt` from `[__tomg]`. The generated library SHALL contain model structure and metadata, but SHALL NOT embed registry row values.

#### Scenario: Basic target generates a build_runner input library

- **WHEN** `tomgen generate` processes a valid target
- **THEN** its output is a formatted Dart library with lint suppression and structural value methods that analyzes cleanly after its declared `.g.dart` part is generated, even under strict consumer lint rules

#### Scenario: External TOML stays a build-time input

- **WHEN** a target source is outside `lib/`
- **THEN** the model annotation references it with a package-root `asset:` URI and the CLI does not copy the TOML into `lib/` or declare it as a runtime asset

#### Scenario: Registry alias is deterministic

- **WHEN** the model is named `ApiEndpoint`
- **THEN** the generated library exposes `const Map<KeyType, ApiEndpoint> apiEndpointRegistry = $ApiEndpoint`

### Requirement: TOML obfuscation produces the Dart contract

When a target source contains valid `__tomg.obfuscate` metadata (and optional `__tomg.salt`), phase-one generation SHALL emit matching `@Obfus` annotations on root or nested scalar fields, any configured `salt` on `@TomgRegistry`, and the complete `Obfuscated<...>` decoded-access contract on the root model and every nested model that declares or transitively contains obfuscated fields. Unsupported or unknown obfuscation fields or invalid `salt` values SHALL fail before any output change.

#### Scenario: Obfuscated scalar field is generated automatically

- **WHEN** `__tomg.obfuscate` names a supported string or numeric root or nested model field (using a dotted field path for nested leaves)
- **THEN** the generated constructor parameter and field carry `@Obfus`, the enclosing model and any ancestor models implement their generated companion types, and their `deobf` getters return those companions

#### Scenario: Obfuscation target is unsupported

- **WHEN** metadata names an enum, list, object, boolean, unknown field, or invalid dotted path
- **THEN** phase-one generation fails with the target and field path and does not leave Dart annotations that phase two cannot satisfy

#### Scenario: Custom obfuscation salt is propagated to the model annotation

- **WHEN** `[__tomg]` declares a valid integer `salt` alongside `obfuscate`
- **THEN** phase-one generation emits `salt: <value>` in the `@TomgRegistry` annotation

#### Scenario: Metadata is absent

- **WHEN** a target source has no `__tomg` table
- **THEN** the generated model contains no `@Obfus` fields or decoded-access contract

### Requirement: Generate, build, and clean commands

The `tomgen` executable SHALL expose `init`, `generate`, `build`, `watch`, and `clean`. `init` SHALL perform safe package initialization without running model or registry generation. `generate` SHALL perform phase-one model generation only. `build` SHALL complete phase one and then invoke `dart run build_runner build` from the package root, forwarding arguments after `--`, standard input/output, and the child exit status. `watch` SHALL complete phase one and then invoke `dart run build_runner watch` from the package root, forwarding arguments after `--`, standard input/output, and the child exit status. Neither `build` nor `watch` SHALL start phase two after a phase-one failure. `clean` SHALL remove only unchanged phase-one files proven by the ownership manifest and SHALL NOT remove build_runner-owned `.g.dart` files.

#### Scenario: Init performs scaffolding only

- **WHEN** a user runs `dart run tomgen init` with valid inputs
- **THEN** project inputs are initialized without generating model libraries, registry parts, or an ownership manifest

#### Scenario: Generate performs phase one only

- **WHEN** a user runs `dart run tomgen generate`
- **THEN** model libraries and the ownership manifest are updated without invoking build_runner

#### Scenario: Build runs both phases in order

- **WHEN** a user runs `dart run tomgen build` with valid inputs
- **THEN** all model libraries are committed before build_runner starts and the existing generator produces their `.g.dart` parts

#### Scenario: Watch runs phase one and launches build_runner watch

- **WHEN** a user runs `dart run tomgen watch` with valid inputs
- **THEN** all model libraries are committed before `dart run build_runner watch` starts with any forwarded arguments after `--`

#### Scenario: Phase one blocks phase two

- **WHEN** model generation fails for any target
- **THEN** `tomgen build` and `tomgen watch` exit nonzero without invoking build_runner

#### Scenario: Build runner failure is propagated

- **WHEN** phase one succeeds but build_runner exits nonzero, including when an external TOML source is absent from the package build graph
- **THEN** `tomgen build` or `tomgen watch` returns that failure while preserving the generated model source for diagnosis

#### Scenario: Clean preserves unowned and edited files

- **WHEN** `tomgen clean` encounters an unowned path or an owned file whose hash changed
- **THEN** it does not delete that file and reports the conflict
