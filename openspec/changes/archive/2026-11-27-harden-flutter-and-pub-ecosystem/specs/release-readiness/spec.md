# Spec Delta

## ADDED Requirements

### Requirement: Published package archives exclude development-only files

Published archives for both the runtime and generator packages SHALL exclude repository test suites and analyzer configuration files, and both packages SHALL provide runnable Dart example entry points recognized by pub.dev.

#### Scenario: Dry-run publication excludes tests and analyzer config

- **WHEN** a maintainer performs a dry-run publication of `tomg` or `tomgen`
- **THEN** the resulting package archive excludes `test/` and `analysis_options.yaml` and passes publication validation with zero warnings

#### Scenario: Both packages provide runnable example files

- **WHEN** pub.dev or a user inspects the `example/` directory of `tomg` or `tomgen`
- **THEN** each package contains a valid `.dart` example file demonstrating its primary usage

### Requirement: Public library exports are documented

Every symbol exported by the public entry libraries of `tomg` and `tomgen` SHALL carry a dartdoc comment, and internal CLI implementation libraries SHALL NOT be re-exported from the public package entry point.

#### Scenario: Public entry point exposes only documented APIs

- **WHEN** a consumer imports `package:tomgen/tomgen.dart` or `package:tomg/tomg.dart`
- **THEN** only the documented public builder, CLI runner, exception, annotation, interface, and codec symbols are exported, and `dart doc` succeeds with zero warnings

### Requirement: Public CLI constructor options

The public `TomgenApp` constructor SHALL accept only the optional named parameters `workingDirectory`, `out`, `err`, and `processRunner`.

#### Scenario: A caller configures the command dispatcher

- **WHEN** a caller constructs `TomgenApp` with defaults or supplies a working directory, output sinks, and a process runner
- **THEN** it can run commands using the built-in generator and initializer through the public entry library

## MODIFIED Requirements

### Requirement: Declared generator dependency lower bounds are verified

The generator package SHALL declare version ranges for its analyzer, build, source generation, and formatter dependencies that any verified stack—including `build 4.x` and `build 5.x`—can satisfy. Automated verification SHALL resolve the workspace with each of those dependencies at its lowest declared version and SHALL run the generator, consumer, and example gates against that stack as well as the default resolution. Generated output SHALL be identical across the two stacks. Consumer-facing requirements SHALL remain version ranges that admit both compatible older and current toolchains. Minimum-stack verification SHALL use normal exact development dependency constraints, including compatible build_runner and build_test versions, without overriding their declared compatibility. Isolated consumer fixtures SHALL inherit the selected verification stack.

#### Scenario: Lowest-bounds stack passes

- **WHEN** verification resolves the declared lowest analyzer, build, source generation, and formatter versions
- **THEN** generator tests, consumer tests, and example generation succeed, and regenerated example output matches the checked-in files

#### Scenario: A lower bound is no longer satisfiable

- **WHEN** a code change uses an API that is missing at a declared lower bound
- **THEN** the lowest-bounds job fails, and the lower bound must be raised or the code must be changed before release

#### Scenario: Consumer on an older analyzer resolves the published generator

- **WHEN** a consuming package whose other dev dependencies cap the analyzer at 10.x adds the published generator
- **THEN** dependency resolution succeeds without dependency overrides

#### Scenario: Consumer on build 5.x resolves the published generator

- **WHEN** a consuming package whose other dev dependencies require `build 5.x` / `build_runner 2.17+` adds the published generator
- **THEN** dependency resolution succeeds without dependency overrides
