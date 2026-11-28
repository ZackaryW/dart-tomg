# field-obfuscation Specification

## Purpose

Store selected object fields as obfuscated ciphertext in the generated `const`
so their plaintext never appears in the shipped artifact, while exposing the
decoded values at runtime through a typed companion, keeping storage constant
and decode runtime-only.

## Requirements

### Requirement: Ciphertext-as-const for marked fields

For each field marked as obfuscated on the annotated class, the generator SHALL
store the field's value as a reversibly encoded ciphertext literal in the
generated `const` construction, such that the plaintext value is absent from the
generated source and the shipped artifact.

#### Scenario: Marked field is stored encoded

- **WHEN** a field is marked obfuscated and its TOML value is a string or number
- **THEN** the generated construction assigns that field a ciphertext literal
  produced by the codec, not the plaintext value

#### Scenario: Plaintext absent from generated source

- **WHEN** the registry is generated with an obfuscated field
- **THEN** the plaintext value does not appear anywhere in the generated source,
  and a byte/string scan of the generated source does not reveal it

#### Scenario: Encoded field remains a compile-time constant

- **WHEN** an obfuscated field is stored as ciphertext
- **THEN** the ciphertext literal is a valid compile-time constant and the
  enclosing construction and collection remain `const`

### Requirement: Reversible codec shared by generator and runtime

The codec SHALL be reversible and deterministic — decoding a value the generator
encoded SHALL reproduce the original plaintext, and equal plaintext SHALL encode
to equal ciphertext — and the same codec SHALL be used to encode at build time
and decode at runtime.

#### Scenario: Round trip preserves value

- **WHEN** a value is encoded by the generator and decoded at runtime
- **THEN** the decoded result equals the original plaintext

#### Scenario: Equal plaintext yields equal ciphertext

- **WHEN** two fields hold the same plaintext value
- **THEN** they encode to identical ciphertext, so equality comparisons on the
  encoded fields hold without decoding

### Requirement: Typed decoded companion

The generator SHALL emit a typed companion for each annotated root class and each reachable nested model class that declares or transitively contains obfuscated fields, exposing each obfuscated scalar field decoded to its plaintext, each nested model with obfuscated descendants as its decoded companion (or `List<NestedModelDeobf>` for model lists), and each other field unchanged; each such root or nested class SHALL expose its companion through the shared `Obfuscated<D>` interface so the return type is determined by the class.

#### Scenario: Decoded access returns plaintext

- **WHEN** consumer code reads an obfuscated field on the root model or inside a nested model or model-list item through the decoded companion
- **THEN** it receives the original plaintext value with the field's declared type

#### Scenario: Companion return type is statically the concrete companion

- **WHEN** consumer code accesses the decode entry point on an instance of the annotated root class or an obfuscated nested model class
- **THEN** the static type of the result is that class's concrete companion type, and the instance satisfies `Obfuscated<D>` for that companion

#### Scenario: Non-obfuscated fields pass through undecoded

- **WHEN** consumer code reads a non-obfuscated field or a nested model without obfuscated descendants through the companion
- **THEN** it receives the stored value unchanged, without decoding

### Requirement: Decode is runtime-only

Decoding SHALL occur only at runtime; the decoded plaintext SHALL NOT be
required to be a compile-time constant.

#### Scenario: Decoded value is not usable in a const context

- **WHEN** a decoded plaintext value is produced at runtime
- **THEN** it is a runtime value and is not offered as a compile-time constant,
  while the encoded field it derives from remains `const`

### Requirement: Obfuscation rejects enum and collection fields

The generator SHALL reject `@Obfus` on boolean, enum, collection, or object-valued fields because the runtime codec supports scalar strings and numbers (`String`, `int`, `double`) only. Scalar `String`, `int`, and `double` fields inside reachable nested models SHALL be supported when the nested model implements `Obfuscated<<NestedClass>Deobf>`, while unsupported nested field types (boolean, enum, list, object) SHALL still be rejected with their complete path.

#### Scenario: Obfuscated enum is rejected

- **WHEN** a Dart enum field is marked `@Obfus`
- **THEN** generation fails with an error identifying the field path, enum type, and unsupported obfuscation

#### Scenario: Obfuscated list is rejected

- **WHEN** a `List<T>` field is marked `@Obfus`
- **THEN** generation fails with an error identifying the field path, collection type, and unsupported obfuscation

#### Scenario: Obfuscated object is rejected

- **WHEN** a custom-model field itself (rather than a scalar leaf inside it) is marked `@Obfus`
- **THEN** generation fails with an error identifying the field path, model type, and unsupported obfuscation

#### Scenario: Obfuscation inside nested model is rejected

- **WHEN** a constructor-bound field inside a reachable nested model is marked `@Obfus` on an unsupported type (such as a boolean, enum, list, or nested object) or without the nested `Obfuscated` contract
- **THEN** generation fails before registry output with the complete path from the root model to the annotated nested field

#### Scenario: Obfuscated scalar inside nested model succeeds

- **WHEN** a scalar `String`, `int`, or `double` field inside a reachable nested model is marked `@Obfus`
- **THEN** generation stores that nested field as ciphertext and emits a `<NestedModel>Deobf` companion wired into the parent companion

### Requirement: TOML obfuscation declaration agrees with Dart

When a TOML document includes `__tomg.obfuscate`, the generator SHALL require the unique field paths in that array to equal the annotated registry graph's `@Obfus` field paths exactly (using top-level field names for root fields and dotted field paths for nested model fields, omitting list indices). TOML metadata SHALL NOT enable or disable obfuscation independently of the Dart annotations.

#### Scenario: TOML and Dart declarations match

- **WHEN** `__tomg.obfuscate` and the root/nested models' `@Obfus` annotations name the same supported field paths regardless of array order
- **THEN** generation succeeds and stores those fields using the existing ciphertext and typed companion behavior

#### Scenario: TOML omits a Dart-obfuscated field

- **WHEN** a root or nested field has `@Obfus` in Dart but its path is absent from the TOML `obfuscate` array
- **THEN** generation fails before output with an error naming the source and field path missing from the TOML declaration

#### Scenario: TOML adds an unannotated field

- **WHEN** the TOML `obfuscate` array names a constructor field path that lacks `@Obfus` in Dart
- **THEN** generation fails before output with an error naming the source and field path missing the Dart annotation

#### Scenario: TOML names an unknown field

- **WHEN** the TOML `obfuscate` array names no constructor leaf field path in the annotated model graph
- **THEN** generation fails before output with an error naming the source, class, and unknown field path

#### Scenario: TOML names an unsupported obfuscation target

- **WHEN** TOML and Dart both mark a field whose type cannot be obfuscated
- **THEN** generation fails with the existing contextual unsupported-type error and emits no partial output

#### Scenario: TOML declaration is optional

- **WHEN** the TOML document has no `__tomg` table
- **THEN** Dart `@Obfus` annotations remain authoritative and generation behaves as it did before TOML metadata support

### Requirement: Environment values are resolved before obfuscation

For a field marked as obfuscated whose TOML value is an environment reference,
the generator SHALL resolve and convert the environment value first, then encode
that resolved value with the field's normal codec.

#### Scenario: Obfuscated environment-backed string

- **WHEN** an `@Obfus` string field contains `$SECRET_VALUE` and the variable
  is present
- **THEN** the generated constant contains ciphertext for the resolved value,
  and contains neither the resolved plaintext nor `$SECRET_VALUE`

### Requirement: Obfuscated double constants preserve supported values

For every `double` value accepted for obfuscation, the generator SHALL emit a
valid finite Dart `double` constant whose runtime decoding reproduces the
original IEEE-754 bit pattern. If the codec output cannot be represented by
such a constant, generation SHALL fail with an error identifying the field and
value.

#### Scenario: Finite value has a representable ciphertext

- **WHEN** an obfuscated TOML float encodes to a finite value that can be
  represented exactly by a Dart source literal
- **THEN** generation emits that literal and decoding it reproduces the
  original floating-point bit pattern

#### Scenario: Ciphertext cannot be represented safely

- **WHEN** an obfuscated TOML float would require a non-finite or non-round-trip
  ciphertext literal
- **THEN** generation fails with a contextual error instead of emitting invalid
  or lossy Dart source

#### Scenario: Signed zero

- **WHEN** positive or negative zero is accepted for obfuscation
- **THEN** decoding the generated constant preserves the zero's original sign

### Requirement: Obfuscated registry key

When the field named as the registry key is marked as obfuscated, the generator
SHALL key the generated registry map by that field's ciphertext, produced by the
same deterministic codec used for the field value. The plaintext key SHALL NOT
appear anywhere in the generated source. Consumers SHALL be able to look up an
entry by encoding a plaintext candidate with the public runtime codec, without
decoding every entry. The TOML table names SHALL NOT reach the generated source.

#### Scenario: Map keyed by ciphertext

- **WHEN** a registry's key field is a string marked obfuscated
- **THEN** each generated map key is identical to that entry's obfuscated
  key-field ciphertext, and neither the plaintext key nor the TOML table name
  appears in the generated source

#### Scenario: Lookup by encoded plaintext

- **WHEN** consumer code encodes a plaintext key with the public runtime codec
  and indexes the generated registry with the result
- **THEN** it receives the entry whose decoded key equals that plaintext, and
  an encoded value that matches no entry returns no entry

#### Scenario: Decoded key is available through the companion

- **WHEN** consumer code reads the key field through the decoded companion
- **THEN** it receives the original plaintext key

#### Scenario: Duplicate detection still applies

- **WHEN** two tables supply the same plaintext key for an obfuscated key field
- **THEN** generation fails with the existing duplicate-key error, because equal
  plaintext encodes to equal ciphertext

#### Scenario: TOML-first target obfuscates its key

- **WHEN** a TOML-first target's `__tomg.obfuscate` names the target's key field
- **THEN** phase-one generation emits `@Obfus` on that field and phase two
  produces a ciphertext-keyed registry under the same rules

### Requirement: Configurable obfuscation salt

`TomgCodec`, `@TomgRegistry`, `@Obfus`, and `[__tomg]` SHALL support an optional 32-bit integer `salt` (defaulting to `0`) that deterministically diversifies the keystream and numeric XOR masks. A field-level `@Obfus(salt: ...)` SHALL override a registry-level `@TomgRegistry(..., salt: ...)`, which in turn overrides the default `0`. When `[__tomg]` declares `salt`, the registry-level `@TomgRegistry` `salt` MUST match it.

#### Scenario: Salted encoding round-trips

- **WHEN** a string, int, or double is encoded with a non-zero `salt` and decoded with the same `salt`
- **THEN** decoding reproduces the exact original plaintext
- **AND** integer and double ciphertext bits differ from their zero-salt encoding
- **AND** string ciphertext differs when the salt changes a keystream byte used by the UTF-8 input

#### Scenario: Generated companion decodes using the effective salt

- **WHEN** a registry or field specifies a non-zero `salt`
- **THEN** the generator encodes ciphertext with that `salt` and the generated `<Class>Deobf` companion decodes with the same `salt`

#### Scenario: Mismatched TOML and Dart salt fails generation

- **WHEN** `[__tomg]` specifies `salt` and `@TomgRegistry` omits `salt` or specifies a different value
- **THEN** generation fails before output with an error naming the source, class, and mismatched salt
