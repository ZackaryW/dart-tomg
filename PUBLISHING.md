# Publishing tomg and tomgen

Maintainer checklist for validating and publishing the two packages in this
workspace. For user-facing release history and upgrade instructions, start with
[CHANGELOG.md](CHANGELOG.md), [tomg/CHANGELOG.md](tomg/CHANGELOG.md), and
[tomgen/CHANGELOG.md](tomgen/CHANGELOG.md).

This repo holds two packages. When both advance, they must be published **in
order**, because `tomgen` depends on `tomg`:

```
  tomg (no deps on tomgen)  -->  publish first
       |
       v
  tomgen depends on tomg    -->  publish second, only once tomg is live
```

The repository is a Pub workspace. `tomgen` declares the publishable hosted
constraint `tomg: ^0.3.0`, while workspace resolution automatically uses the
local `tomg` package during development. No manifest rewriting is required.

## Validate the workspace

GitHub Actions runs analysis, tests, generation, and archive validation on the
minimum supported Dart SDK (`3.12.2`) and the current stable SDK. Formatting is
checked once with the current stable SDK because Dart formatter output can change
between SDK releases. From a clean repository checkout, run the same gates from
the repository root, using the current stable SDK for the format command:

```
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze
dart test tomg
dart test -p node tomg/test/int_codec_test.dart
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

The `ci_test/` package creates isolated consumers for starter and custom
`tomgen init` builds and verifies the CI workflow contract itself. The generated
diff gate proves the checked-in example matches its TOML inputs. Publication
warnings fail CI; do not use `--ignore-warnings` or `--skip-validation`.

Then inspect the complete working tree. Publishing warns about uncommitted
files, so perform release dry runs from the exact commit intended for release.

## Verify declared lower bounds

The dedicated CI job pins the declared generator lower bounds together with
compatible development runner/test versions, using normal constraints so Pub
checks transitive compatibility. Isolated consumer tests inherit these pins.
Reproduce it from a scratch checkout so temporary manifest pins never affect
the working repository:

```sh
scratch_dir="$(mktemp -d)"
git archive HEAD | tar -x -C "$scratch_dir"
cd "$scratch_dir"
cp -R example/lib/generated "$scratch_dir/generated-before"
dart pub add --dev \
  analyzer:10.0.1 \
  build:4.0.4 \
  source_gen:4.2.3 \
  dart_style:3.1.7 \
  build_runner:2.15.0 \
  build_test:3.5.15 \
  test:1.31.0
dart pub get
dart analyze
dart test tomgen
dart test ci_test
cd example
dart run tomgen build
dart test
cd ..
diff -ru "$scratch_dir/generated-before" example/lib/generated
```

Both stacks must pass analysis, generator and isolated-consumer tests, and
example generation and tests with identical generated output. Inspect temporary
files and remove the scratch directory after verification.

## Prepare release notes

Each publishable package keeps its own `CHANGELOG.md`; pub.dev displays that
file on the package's Changelog tab. The root changelog groups workspace changes by version and links to the
package histories.

Before a release:

1. Give each version its own section. Follow the
   [Dart changelog format](https://dart.dev/tools/pub/package-layout#changelog):
   version headings use a consistent level (H1 or H2) and contain the package
   version, optionally prefixed with `v`. This repository uses H2 headings such
   as `## 0.3.0`, followed by a single flat bullet list. Do not add category
   subheadings or nested lists; include breaking-change and upgrade information
   directly in the relevant bullets.
2. Match each package's version heading to its `pubspec.yaml` version.
3. Describe user-visible additions, changes, fixes, and removals. Call out
   breaking changes and explain migration for dependency floors, public APIs,
   generated behavior, and persisted-data compatibility when applicable.
4. Update the root entry for the same version. Preserve previous version notes.
   Dates are optional; record an actual date only after publication succeeds.

## Publish the verified packages

When both packages advance, publish the runtime first:

```sh
dart pub -C tomg publish
```

Verify that the runtime version is available from pub.dev and resolves in a clean
hosted consumer without a local path override. Then publish the generator:

```sh
dart pub -C tomgen publish
```

For the upcoming 0.3.0 release, `tomgen` requires `tomg: ^0.3.0`. Workspace
resolution uses the local runtime, so passing workspace tests or publication
previews does not establish hosted runtime availability.

For an uncommitted change, use a clean temporary snapshot for publication dry
runs; do not suppress warnings. A generated-output diff should compare against
the newly regenerated release snapshot, rather than the preceding release.

## Releasing a new version of both

Bump `tomg`'s version, update `tomgen`'s hosted `tomg: ^x.y.z` constraint and
its own version, resolve and test the workspace, then publish in the same order.
Workspace resolution continues to use the local compatible package throughout.
