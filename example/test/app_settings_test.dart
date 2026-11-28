import 'dart:convert';
import 'dart:io';

import 'package:dart_tomg_example/generated/app_settings.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:tomg/tomg.dart';

void main() {
  test('nested objects and lists decode with the registry salt', () {
    final stored = appSettingsRegistry['production']!;
    expect(
      stored.database!.password,
      TomgCodec.encodeString('example-password', salt: 42),
    );
    expect(stored.deobf.database!.password, 'example-password');
    expect(stored.deobf.database!.credentials.token, 'example-token');
    expect(stored.deobf.replicas!.first.token, 'example-replica-token');
    expect(stored.deobf.replicas!.first.label, 'replica-one');
    expect(stored.database!.deobf, isA<AppSettingsDatabaseDeobf>());
    expect(
      stored.deobf.database!.credentials,
      isA<AppSettingsDatabaseCredentialsDeobf>(),
    );
  });

  test(
    'compile-time configuration changes without regenerating Dart',
    () async {
      final root = _packageRoot();
      final generated = File(
        p.join(root.path, 'lib/generated/app_settings.g.dart'),
      );
      final before = generated.readAsBytesSync();
      final baseline = await Process.run(Platform.resolvedExecutable, [
        'run',
        'bin/defines.dart',
      ], workingDirectory: root.path);
      expect(baseline.exitCode, 0, reason: '${baseline.stderr}');
      expect(jsonDecode('${baseline.stdout}'), {
        'host': 'https://api.example.com',
        'port': 8080,
        'enabled': true,
        'labels': ['us-east'],
      });
      final configured = await Process.run(Platform.resolvedExecutable, [
        'run',
        '-DTOMG_APP_HOST=https://custom.example.com',
        '-DTOMG_APP_PORT=9090',
        '-DTOMG_APP_ENABLED=false',
        '-DTOMG_APP_REGION=eu-west',
        'bin/defines.dart',
      ], workingDirectory: root.path);
      expect(configured.exitCode, 0, reason: '${configured.stderr}');
      expect(jsonDecode('${configured.stdout}'), {
        'host': 'https://custom.example.com',
        'port': 9090,
        'enabled': false,
        'labels': ['eu-west'],
      });
      expect(generated.readAsBytesSync(), orderedEquals(before));
    },
  );

  test('generated libraries and parts pass strict consumer lints', () async {
    final root = _packageRoot();
    final options = File(
      p.join(root.path, 'analysis_options.yaml'),
    ).readAsStringSync();
    expect(options, contains('public_member_api_docs: true'));
    expect(options, isNot(contains('exclude:')));
    final result = await Process.run(Platform.resolvedExecutable, [
      'analyze',
      'lib/generated',
    ], workingDirectory: root.path);
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    expect('${result.stdout}', contains('No issues found!'));
  });
}

Directory _packageRoot() {
  final local = File('g.toml');
  return local.existsSync() ? Directory.current : Directory('example').absolute;
}
