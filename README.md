# dart-tomg

Generate typed, compile-time-constant Dart registries from TOML.

`dart-tomg` is useful when an application has a small registry of endpoints,
feature definitions, plans, regions, or similar records that is easier to edit
as TOML but should ship as typed Dart objects without runtime file I/O.

## TOML-first workflow

Add `tomg` as a dependency and `tomgen` plus `build_runner` as development
dependencies:

```sh
dart pub add tomg
dart pub add --dev tomgen build_runner
```

For a working starter target, initialize and build from anywhere inside the
package:

```sh
dart run tomgen init
dart run tomgen build
```

`init` creates `g.toml`, `config/items.toml`, and the external TOML entry in
`build.yaml`. It never adds runtime assets, changes dependencies, generates Dart
files, or overwrites conflicting files. Running the same command again reuses
the initialized files without rewriting them.

To initialize an existing TOML source instead, provide the complete target
contract:

```sh
dart run tomgen init \
  --source config/api_endpoints.toml \
  --target api_endpoints \
  --model ApiEndpoint \
  --key id
```

`--output` optionally replaces the default `lib/generated`. The source must
already exist, and the output must remain beneath `lib/`.

For multiple targets or defaults and enums, edit the versioned root `g.toml`
directly:

```toml
version = 1
output = "lib/generated"

[targets.api_endpoints]
source = "config/api_endpoints.toml"
model = "ApiEndpoint"
key = "id"

[targets.api_endpoints.defaults]
visible = true
enabled = true

[targets.service_plans]
source = "config/service_plans.toml"
model = "ServicePlan"
key = "tier"

[targets.service_plans.enums.tier]
name = "PlanTier"
values = ["starter", "enterprise"]
```

Run both generation phases with one command:

```sh
dart run tomgen build
```

Phase one infers model shapes and writes annotated Dart libraries beneath the
configured `lib/` directory. Phase two runs build_runner to produce typed const
registries and decoded companions. Use `dart run tomgen generate` for phase one
only and `dart run tomgen clean` to remove unchanged phase-one files owned by
tomgen. Use `dart run tomgen watch -- --delete-conflicting-outputs` to generate
models once and launch `build_runner watch`; arguments after `--` on `build`
and `watch` are forwarded to build_runner. Re-run tomgen after structural TOML
changes that require phase-one model updates.

Inference examines every row. Fields present everywhere are required; fields
omitted by a row become nullable unless `g.toml` supplies a compatible default.
Integers and doubles widen to `double`, and homogeneous flat arrays become
`List<T>`. String data remains `String` unless an explicit enum declaration
supplies its Dart name and allowed members. Nested tables and inline tables
become nested const model classes, while arrays of tables become
`List<Model>`. tomgen derives those classes afresh from the current TOML on
every run; it neither requires nor creates a schema lock file.

Nested names come from the configured root model and complete field path. For
example, `Service.database.tls` becomes `ServiceDatabaseTls`, and a
`Service.replicas` array of tables uses `ServiceReplicasItem`. Defaults and enum
declarations can target nested leaves with quoted dotted keys:

```toml
[targets.services.defaults]
"database.port" = 5432

[targets.services.enums."replicas.transport"]
name = "Transport"
values = ["https", "grpc"]
```

A structural TOML edit changes the generated Dart API on the next run. Commit
and review the generated Dart diff when consumers need an API review boundary.

TOML under a root directory such as `config/` remains outside `lib/` and is not
a runtime asset. `tomgen init` adds an exact source entry automatically. For a
manual setup, include the directory in the package build graph:

```yaml
targets:
  $default:
    sources:
      - $package$
      - lib/**
      - bin/**
      - test/**
      - config/**
```

tomgen records phase-one ownership in `.dart_tool/tomgen/manifest.json` and
uses content hashes, generated notices, atomic replacement, and stale-file
cleanup. It will not overwrite handwritten or edited files. An identical
checked-in generated model can be adopted without being rewritten on a fresh
clone.

### TOML shared from a pub workspace

A workspace package may reference committed TOML outside the package but inside
its nearest enclosing pub workspace. Both literal workspace members and glob
members such as `apps/*` are supported. For example, with the consumer at
`apps/consumer` and shared data at `config/tenants.toml`:

```toml
[targets.tenants]
source = "../../config/tenants.toml"
model = "Tenant"
key = "code"
```

Phase one embeds the source's SHA-256 digest in the generated model. Phase two
reads the shared file directly and rejects a missing, changed, or escaping path.
Both lexical and symlink escapes beyond the workspace root fail; a standalone
package retains the package-only boundary. External workspace sources do not
need `build.yaml` coverage and are never runtime assets.

Commit both the TOML and generated model. A fresh clone can run plain
`build_runner build` using the checked-in digest. After every external TOML
edit, run `dart run tomgen build` to refresh that digest before compiling.

## Model-first workflow

The annotation-driven workflow remains available when you want to write the
model API yourself:

```toml
[__tomg]
obfuscate = ["url"]

[us-east]
id = "us-east"
name = "US East"
url = "https://api.us-east.example.com"
```

```dart
@TomgRegistry('api_endpoint.toml', key: 'id')
class ApiEndpoint implements Obfuscated<ApiEndpointDeobf> {
  const ApiEndpoint({
    required this.id,
    required this.name,
    @Obfus() required this.url,
  });

  final String id;
  final String name;

  @Obfus()
  final String url;

  @override
  ApiEndpointDeobf get deobf => ApiEndpointDeobf(this);
}

const endpoints = $ApiEndpoint;
```

After `dart run build_runner build`, `endpoints` is a `const
Map<String, ApiEndpoint>`. Marked fields are stored as deterministic ciphertext
and decoded at runtime through `endpoint.deobf.url`.

The optional `[__tomg]` table makes the same obfuscation policy visible beside
the TOML data. When present, `obfuscate` must list exactly the fields carrying
`@Obfus` in Dart. A missing, extra, duplicate, unknown, or unsupported field
fails generation. TOML metadata confirms the Dart contract; it does not enable
obfuscation by itself. Files without this table keep the Dart-only behavior.

`__tomg` is reserved for generator metadata and cannot also be a registry entry.

## Packages

- [`tomg`](tomg/) contains the annotations, runtime codec, `.deobf`
  extensions, and `Obfuscated<D>` interface. Applications add it as a regular
  dependency.
- [`tomgen`](tomgen/) provides the TOML-first executable and the `build_runner`
  generator. Applications add it as a development dependency.
- [`example`](example/) is a runnable package that keeps TOML in an external
  `config/` directory, adds it to the build graph, and verifies the generated
  registries with integration tests.
- [`ci_test`](ci_test/) is a non-published workspace package that builds
  isolated starter and custom initializer consumers and validates the GitHub
  Actions contract.

See the [tomgen setup guide](tomgen/README.md) for complete installation and
usage instructions.

## Environment values

A whole TOML string beginning with `$` can read the environment of the
`build_runner` process:

```toml
url = "$API_URL"
region = "$REGION=us-east"
label = "$$REGION"
```

- `$API_URL` requires `API_URL` and fails generation when it is absent.
- `$REGION=us-east` uses `REGION` when present and `us-east` when absent.
- `$$REGION` generates the literal string `$REGION` without a lookup.

References must occupy the whole string. Text such as `prefix-$VAR` stays
literal. Defaults split at the first `=`, are not recursively expanded, and can
be empty. Resolved text is converted to the target `String`, `int`, `double`, or
`bool` constructor parameter before generation and optional obfuscation.

Environment values are embedded into generated constants. Changing only an
environment variable might not invalidate build_runner's asset graph. To
guarantee regeneration after such a change, run:

```sh
dart run build_runner clean
dart run build_runner build
```

This package does not read `.env` files.

## Supported field types

Registry constructors can use `String`, `int`, `double`, `bool`, Dart enums,
const nested model classes, and one-dimensional `List<T>` values whose element
type is a supported leaf or nested model. A nested model must be a concrete,
non-generic class with a const unnamed constructor containing only named
parameters. Nullable forms are accepted for present values. When an optional
nullable parameter is absent from TOML, the generated call omits it so its Dart
default applies; a `required T?` parameter remains required because TOML has no
synthetic null value.

Enum values are case-sensitive TOML strings that exactly match Dart member
names. TOML arrays become typed constant lists, and environment references can
appear as individual string items:

```toml
tier = "production"
transports = ["$PRIMARY_TRANSPORT=https", "grpc"]
```

An environment reference cannot represent or split into an entire list.
Nested lists, arbitrary maps, sets, records, generic or cyclic models, factory
or positional construction, and TOML date/time values are not supported.
Registry keys must remain scalar or enum values. `@Obfus` is limited to
supported root or nested scalar strings and numbers and cannot appear on
objects, lists, enums, or booleans.

## Obfuscation limits

`@Obfus` is reversible obfuscation. It keeps readable plaintext out of a simple
`strings` or `grep` scan of generated source and compiled artifacts. The decode
algorithm and key material ship with the application, so a determined person
can recover the original value. Do not use it as a secret store.

TOML can repeat the policy as checked metadata:

```toml
[__tomg]
obfuscate = ["url"]
```

Root field names and dotted nested leaf paths are accepted, omitting list
indices. The list is file-wide, order-independent, and must match the complete
Dart model graph's `@Obfus` field paths exactly.

### Obfuscated registry keys

A scalar registry key may also be marked `@Obfus` (or named in
`__tomg.obfuscate` for TOML-first generation). The generated map is keyed by
ciphertext, so encode the lookup candidate with the matching public codec:

```dart
final entry = tenantRegistry[TomgCodec.encodeString(accessCode)];
final numeric = regionRegistry[TomgCodec.encodeInt(regionId)];
```

The decoded key remains available through `entry.deobf`. Key obfuscation is
deterministic and reversible; it prevents simple plaintext scans but is not
encryption or secret storage.


## Compile-time configuration and generated values

Use `$?VAR` or `$?VAR=default` for a Dart compile-time environment lookup:

```toml
host = "$?API_HOST=https://api.example.com"
port = "$?PORT=8080"
enabled = "$?FEATURE_ENABLED=false"
labels = ["$?REGION=us-east"]
```

These emit `const String.fromEnvironment`, `const int.fromEnvironment`, or
`const bool.fromEnvironment` expressions, evaluated when the app is compiled.
For example, `flutter build web --dart-define=API_HOST=https://prod.example.com`
(or `--dart-define-from-file=config.json`) changes the compiled value without
running tomgen again. Missing values use the supplied default, or Dart's
`''`, `0`, and `false` defaults. Integer defaults must be base-10 integers;
boolean defaults must be exactly `true` or `false`.

Compile-time references work on non-key, non-obfuscated `String`, `int`, and
`bool` fields and individual list items. Keys, `double`, enums, and `@Obfus`
fields reject them. Use `$$?VAR` for the literal `$?VAR`. In TOML-first
inference, references adopt numeric or boolean evidence from another row or a
`g.toml` default; an all-string field stays `String`, even with `$?PORT=8080`.
For example, `[targets.services.defaults]` with `port = 8080` establishes `int`.
The existing `$VAR` syntax still resolves the build process environment during
generation, including when obfuscation is required.

Generated root and nested models implement `==`, `hashCode`, and `toString()`.
Lists compare recursively by element value, so two separately constructed
models with equal fields compare equal and have equal hashes. Field values in
`toString()` reflect stored data, including ciphertext for obfuscated fields.
Generated libraries and parts include `// ignore_for_file: type=lint` so strict
consumer lint rules can include them in analysis.

## Nested obfuscation and salts

Dotted metadata paths select scalar leaves inside objects and model lists:

```toml
[__tomg]
obfuscate = ["database.password", "replicas.token"]
salt = 305419896

[production]
id = "production"
database = { password = "example-password" }
replicas = [{ token = "example-token" }]
```

TOML-first generation adds the nested `@Obfus()` annotations, registry salt,
and `Obfuscated<ModelDeobf>` contracts automatically. Access plaintext through
`entry.deobf.database.password` or `entry.deobf.replicas[0].token`. Nullable
models and model lists produce nullable decoded views; ancestors with
obfuscated descendants also receive companions. Fields without obfuscated
descendants pass through unchanged.

For hand-written models, mark nested scalar `String`, `int`, or `double`
fields with `@Obfus()` and implement `Obfuscated<NestedModelDeobf>` with
`NestedModelDeobf get deobf => NestedModelDeobf(this)` on each enclosing model.
Objects, booleans, enums, and lists themselves cannot be obfuscated.

Use `@TomgRegistry('config.toml', key: 'id', salt: 305419896)` for a registry
salt, or `@Obfus(salt: 7)` to override an individual field. Effective salt is
`field.salt ?? registry.salt ?? 0`. Salts must fit signed or unsigned 32-bit
integers; TOML `__tomg.salt`, when present, must exactly match an explicitly
supplied annotation salt. Zero salt preserves existing ciphertext. Standalone
codec calls take `salt:` and decoded extensions offer `.decode(salt: ...)`;
`.deobf` uses zero salt. Obfuscated registry-key lookups must encode the key
with its effective salt as well. Salt diversifies reversible obfuscation and
provides no encryption or secret storage.

When two registries in one Dart library share a nested model, its obfuscated
fields must have the same effective salts in both registries. Use field-level
overrides or separate model types if the registry salts differ.

### Choosing and changing salts

Use a stable salt per project or registry when you want different ciphertext
for otherwise equal configuration. This codec provides no automatic rotation;
scheduled salt rotation adds no encryption-key protection because the codec
and its salt material ship with the app.

Changing a salt can change field ciphertext and encoded registry keys. Short
strings can have identical ciphertext with different salts. Field-level overrides keep
their own effective salt when only the registry salt changes. If a change is
needed, update matching TOML and annotation declarations, regenerate the models
and registry parts, and release the updated code together.

Ciphertext does not carry a salt identifier. Previously persisted ciphertext
still needs its original salt; migrate or invalidate cached encoded values and
keys before switching. Generated companions use the salt baked into their
version of the generated code and do not automatically detect old ciphertext.

## Development and verification

The repository is a Pub workspace. From its root:

```sh
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze
dart test tomg
dart test tomgen
dart test ci_test
cd example
dart run tomgen build
dart test
cd ..
git diff --exit-code -- example/lib/generated
dart pub -C tomg publish --dry-run
dart pub -C tomgen publish --dry-run
```

GitHub Actions runs analysis, tests, generation, and archive validation on Dart
3.12.2 and the current stable SDK. Stable owns the formatting check because
formatter output can change between SDK releases. See
[PUBLISHING.md](PUBLISHING.md) for failure reproduction and the required
`tomg`-before-`tomgen` release order.

Release history and upgrade notes: [Changelog](CHANGELOG.md).

## License

MIT. See [LICENSE](LICENSE).
