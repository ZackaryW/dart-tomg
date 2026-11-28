# Spec Delta

## ADDED Requirements

### Requirement: Generated part files suppress consumer lints

The generator SHALL emit `// ignore_for_file: type=lint` in generated part output so consuming packages with custom or strict analyzer lint rules do not report lint warnings on generated registry or companion declarations.

#### Scenario: Consumer enables strict lint rules on generated part

- **WHEN** a consuming package enables rules such as `prefer_single_quotes` or `public_member_api_docs` without excluding `.g.dart` files
- **THEN** `dart analyze` reports no lint issues from the generated part file

## MODIFIED Requirements

### Requirement: Reserved TOML generator metadata

The generator SHALL treat an optional top-level `__tomg` table as build-time metadata rather than a registry entry. The metadata table SHALL require an `obfuscate` key whose value is an array of unique strings (root field names or dotted nested leaf field paths) and MAY include an optional `salt` key whose value is a 32-bit signed or unsigned integer (`0` to `0xFFFFFFFF`, or `-0x80000000` to `0x7FFFFFFF`). It SHALL NOT appear in the generated registry or generated model data.

#### Scenario: Valid metadata is excluded from the registry

- **WHEN** a registry TOML contains `[__tomg]` with a valid `obfuscate` array and optional integer `salt`
- **THEN** the generator processes the declaration before registry rows and does not emit a `__tomg` registry entry or metadata value

#### Scenario: Metadata is absent

- **WHEN** a registry TOML has no top-level `__tomg` table
- **THEN** generation preserves the existing row mapping and Dart-only obfuscation behavior

#### Scenario: Reserved name is not a table

- **WHEN** the top-level `__tomg` value is not a TOML table
- **THEN** generation fails with an error naming the source and reserved metadata key

#### Scenario: Metadata key is missing or unknown

- **WHEN** the `__tomg` table omits `obfuscate` or contains a key other than `obfuscate` and `salt`
- **THEN** generation fails with an error naming the source and missing or unknown metadata key

#### Scenario: Obfuscate metadata has an invalid value

- **WHEN** `obfuscate` is not an array of unique strings or `salt` is not a valid 32-bit integer
- **THEN** generation fails with an error naming the source and the invalid value location without exposing registry field values

#### Scenario: Reserved table name cannot be a registry row

- **WHEN** a TOML document uses `__tomg` as an ordinary registry table
- **THEN** generation interprets it as metadata and reports any metadata schema error rather than constructing a registry entry
