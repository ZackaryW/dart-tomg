# Spec Delta

## ADDED Requirements

### Requirement: Compile-time Dart environment lookup syntax (`$?VAR`)

The generator SHALL interpret a complete TOML string matching `$?VAR` or `$?VAR=default` on a non-key, non-obfuscated `String`, `int`, or `bool` field or list element as a compile-time Dart environment lookup (`String.fromEnvironment`, `int.fromEnvironment`, or `bool.fromEnvironment`) emitted directly into the generated `const` constructor call.

#### Scenario: Compile-time string lookup without default

- **WHEN** a non-obfuscated `String` field has TOML value `$?API_HOST`
- **THEN** the generated constructor argument is `const String.fromEnvironment("API_HOST")`

#### Scenario: Compile-time typed lookup with default

- **WHEN** non-obfuscated `String`, `int`, and `bool` fields have TOML values `$?API_HOST=https://api.example.com`, `$?PORT=8080`, and `$?ENABLED=true`
- **THEN** the generated constructor arguments are `const String.fromEnvironment("API_HOST", defaultValue: "https://api.example.com")`, `const int.fromEnvironment("PORT", defaultValue: 8080)`, and `const bool.fromEnvironment("ENABLED", defaultValue: true)`

#### Scenario: Invalid default conversion for compile-time lookup

- **WHEN** `$?PORT=not_an_int` targets an `int` field or `$?ENABLED=yes` targets a `bool` field
- **THEN** generation fails with an error naming the variable, target type, source, table, and field

#### Scenario: Unsupported field target for compile-time lookup

- **WHEN** `$?VAR` is used on a `double` field, an enum field, a registry key field, or an `@Obfus` field
- **THEN** generation fails with an error explaining that compile-time `--dart-define` references are supported only on non-key, non-obfuscated `String`, `int`, and `bool` fields and list items
