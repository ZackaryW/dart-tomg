# tomg

Runtime for **dart-tomg**: annotations consumed by
[`tomgen`](https://pub.dev/packages/tomgen), the `Obfuscated<D>` interface,
and the reversible codec behind `.deobf`.

`tomg` is a regular (`dependencies:`) package - the only part of it an app
actually calls at runtime is decoding (`.deobf`). Compiling TOML into `const`
Dart and encoding `@Obfus` fields is `tomgen`'s job, at build time.

## What this is for

`dart-tomg` compiles a build-input TOML file into a `const` Dart registry,
optionally storing chosen fields as ciphertext instead of plaintext so they
don't appear as readable bytes in a shipped build artifact (`main.dart.js`,
`libapp.so`, a native/desktop binary). This is **obfuscation, not
encryption**: it defeats a `strings`/`grep` pass over the artifact, not a
determined reverse-engineer.

## Usage

Add both packages (see
[`tomgen`'s README](https://pub.dev/packages/tomgen) for the full setup)
and annotate a class:

```dart
import 'package:tomg/tomg.dart';

part 'api_endpoint.g.dart';

@TomgRegistry('api_endpoint.toml', key: 'id')
class ApiEndpoint implements Obfuscated<ApiEndpointDeobf> {
  const ApiEndpoint({
    required this.id,
    required this.name,
    @Obfus() required this.url,
    this.visible = true,
  });

  final String id;
  final String name;

  @Obfus()
  final String url;

  final bool visible;

  // The one line you write by hand: build_runner generators can only emit
  // top-level symbols into a part file, never a member of this class, so
  // `tomgen` generates `ApiEndpointDeobf` but you declare this getter
  // yourself.
  @override
  ApiEndpointDeobf get deobf => ApiEndpointDeobf(this);
}
```

The build-input TOML can optionally repeat the policy for review and drift
checking:

```toml
[__tomg]
obfuscate = ["url"]

[us-east]
id = "us-east"
name = "US East"
url = "https://api.us-east.example.com"
```

When present, `tomgen` requires this list to match the Dart `@Obfus` fields
exactly. The metadata does not replace the annotations or the
`Obfuscated<D>` contract, and it is not emitted into generated Dart.

`tomgen` generates `api_endpoint.g.dart` containing a `const Map<String,
ApiEndpoint>` (with `url` stored as ciphertext) and the `ApiEndpointDeobf`
companion class.

Generator fields may be supported scalars, Dart enums, nullable scalar or enum
types, or one-dimensional lists of those values. Enum names match TOML strings
exactly, and optional omitted nullable parameters keep their Dart defaults. See
[`tomgen`'s setup guide](https://pub.dev/packages/tomgen) for the complete type
matrix and collection limits.

At the call site:

```dart
final endpoint = endpointRegistry['us-east']!;
endpoint.url;        // ciphertext - the const, at rest
endpoint.deobf.url;  // "https://api.us-east.example.com" - decoded, at runtime
```

`endpoint.deobf.url` is **not** usable in a `const` context - decoding only
happens at runtime. `endpoint.url` (the ciphertext) stays a real `const`.

## What's exported

- `@TomgRegistry(source, {required key, digest, salt})` - marks a class as `tomgen`'s
  generation target. The optional digest is emitted by tomgen for TOML shared
  from outside a package and normally is not written by hand.
- `@Obfus({salt})` - marks a scalar field as obfuscated; a field salt overrides
  the registry salt.
- `Obfuscated<D>` - the interface an annotated class implements to expose its
  generated decode companion `D` via `deobf`.
- `TomgCodec` - the reversible, deterministic encode/decode codec (`tomgen`
  calls the encode side at build time).
- `.deobf` - extension getters on `String`, `int`, and `double` that decode a
  single ciphertext value produced with the default zero salt. Use
  `.decode(salt: value)` for custom salts.
- `tomgEquals(a, b)` and `tomgHash(value)` - recursive list equality and hashing
  used by generated value models. Lists must be acyclic.

See [`example/`](https://pub.dev/packages/tomg/example) for a minimal,
standalone, runnable demo of these pieces, and the
[full end-to-end example](https://github.com/ZackaryW/dart-tomg/tree/main/example)
in this repo for a real generated registry.

## Custom salts

```dart
final encoded = TomgCodec.encodeString('example', salt: 0x12345678);
assert(encoded.decode(salt: 0x12345678) == 'example');
```

`String`, `int`, and `double` codec operations accept `salt:`, defaulting to
zero for compatibility. Annotation salts are signed or unsigned 32-bit integers.
Use `@TomgRegistry(..., salt: 42)` for a registry, or `@Obfus(salt: 7)`
for an individual scalar. The generator uses the same effective salt to encode
and decode. Salt diversifies obfuscation; it is not a secret encryption key.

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

Release history and upgrade notes: [Changelog](https://pub.dev/packages/tomg/changelog).

## License

MIT - see [LICENSE](https://github.com/ZackaryW/dart-tomg/blob/main/tomg/LICENSE).
