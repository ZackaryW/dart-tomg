import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:tomg/tomg.dart';
import 'package:tomgen/src/cli/config.dart';
import 'package:tomgen/src/cli/emitter.dart';
import 'package:tomgen/src/cli/errors.dart';
import 'package:tomgen/src/cli/project.dart';
import 'package:tomgen/src/cli/schema.dart';
import 'package:tomgen/src/registry_document.dart';

import 'test_support.dart';

void main() {
  late TestPackage package;

  setUp(() => package = TestPackage.create(name: 'schema_example'));
  tearDown(() => package.dispose());

  test('nested obfuscation propagates companions and registry salt', () {
    final schema = _schema(
      package,
      model: 'Service',
      toml: '''
[__tomg]
obfuscate = ["database.credentials.password", "replicas.token"]
salt = 305419896
[one]
id = "one"
database = { credentials = { password = "secret" }, host = "db" }
replicas = [{ token = "replica-secret" }]
[two]
id = "two"
''',
    );
    final output = TomgenEmitter()
        .emit(schema, packageName: 'schema_example')
        .replaceAll(RegExp(r'\s+'), ' ');
    for (final name in [
      'Service',
      'ServiceDatabase',
      'ServiceDatabaseCredentials',
      'ServiceReplicasItem',
    ]) {
      expect(
        output,
        contains('class $name implements Obfuscated<${name}Deobf>'),
      );
      expect(output, contains('${name}Deobf get deobf => ${name}Deobf(this)'));
    }
    expect(output, contains('salt: 305419896'));
    expect(output, contains('@Obfus() required this.password'));
    expect(output, contains('@Obfus() required this.token'));
    expect(output, isNot(contains('replica-secret')));
    expect(output, isNot(contains('"secret"')));
    expect(_field(schema, 'database').nullable, isTrue);
  });

  test(
    'encodes obfuscated scalar defaults and qualifies a field named other',
    () {
      final schema = _schema(
        package,
        toml: '''
[__tomg]
obfuscate = ["nested.secret", "count", "rate"]
salt = 42
[one]
id = "one"
other = ["value"]
nested = { visible = true }
''',
        defaults: '''
"nested.secret" = "default-text!"
count = -42
rate = 1.25
''',
      );
      final output = TomgenEmitter().emit(
        schema,
        packageName: 'schema_example',
      );
      expect(output, isNot(contains('default-text!')));
      expect(
        output,
        contains(TomgCodec.encodeString('default-text!', salt: 42)),
      );
      expect(
        output,
        contains('this.count = ${TomgCodec.encodeInt(-42, salt: 42)}'),
      );
      expect(
        output,
        contains('this.rate = ${TomgCodec.encodeDouble(1.25, salt: 42)}'),
      );
      expect(output, contains('tomgEquals(this.other, other.other)'));
    },
  );

  test('rejects invalid nested obfuscation paths and targets', () {
    for (final path in [
      'database.missing',
      'database',
      'database.enabled',
      'database.labels',
      'replicas',
      'replicas.missing',
      'database..password',
    ]) {
      expect(
        () => _schema(
          package,
          toml:
              '''
[__tomg]
obfuscate = ["$path"]
[one]
id = "one"
database = { password = "secret", enabled = true, labels = ["x"] }
replicas = [{ token = "secret" }]
''',
        ),
        throwsA(
          isA<TomgenException>().having(
            (e) => e.message,
            'field path',
            contains(path),
          ),
        ),
      );
    }
  });

  test('environment references adopt literal and default type evidence', () {
    final schema = _schema(
      package,
      toml: r'''
[one]
id = "one"
port = "$?PORT=8080"
enabled = "$?ENABLED=true"
labels = ["$?LABEL="]
ports = ["$?PORT=8080", 80]
flags = ["$?FLAG", false]
text = "$?TEXT=42"
[two]
id = "$$?literal"
port = 80
''',
      defaults: 'enabled = true',
    );
    expect(_field(schema, 'port').dartType, 'int');
    expect(_field(schema, 'enabled').dartType, 'bool');
    expect(_field(schema, 'labels').type.dartType, 'List<String>');
    expect(_field(schema, 'ports').type.dartType, 'List<int>');
    expect(_field(schema, 'flags').type.dartType, 'List<bool>');
    expect(_field(schema, 'text').type.dartType, 'String');
  });

  test('rejects unsupported compile-time schema references contextually', () {
    for (final fixture in [
      (
        toml:
            r'[one]'
            '\n'
            r'id = "$?ID"',
        defaults: '',
      ),
      (
        toml: '[one]\nid = "one"\nvalue = "\$?PORT=oops"',
        defaults: 'value = 80',
      ),
      (
        toml: '[one]\nid = "one"\nvalue = "\$?FLAG=yes"',
        defaults: 'value = true',
      ),
      (toml: '[one]\nid = "one"\nvalue = "\$?RATE"', defaults: 'value = 1.5'),
      (
        toml:
            '[__tomg]\nobfuscate = ["value"]\n[one]\nid = "one"\nvalue = "\$?SECRET"',
        defaults: '',
      ),
      (toml: '[one]\nid = "one"\nvalue = ["\$?1BAD"]', defaults: ''),
    ]) {
      expect(
        () => _schema(package, toml: fixture.toml, defaults: fixture.defaults),
        throwsA(
          isA<TomgenException>().having(
            (e) => e.message,
            'context',
            allOf(contains('items'), contains('one'), contains('field')),
          ),
        ),
      );
    }
    expect(
      () => _schema(
        package,
        toml: '[one]\nid = "one"\nvalue = "\$?MODE"',
        enums: '[targets.items.enums.value]\nname = "Mode"\nvalues = ["live"]',
      ),
      throwsA(isA<TomgenException>()),
    );
  });

  test('infers scalars, numeric widening, optional fields, and defaults', () {
    final schema = _schema(
      package,
      toml: '''
[one]
id = "one"
score = 1
note = "hello"
[two]
id = "two"
score = 2.5
''',
      defaults: 'enabled = true',
    );
    expect(schema.keyField.name, 'id');
    expect(_field(schema, 'score').type.dartType, 'double');
    expect(_field(schema, 'score').required, isTrue);
    expect(_field(schema, 'note').dartType, 'String?');
    expect(_field(schema, 'enabled').dartType, 'bool');
    expect(_field(schema, 'enabled').defaultValue, isTrue);
  });

  test('infers lists across rows and widens numeric items', () {
    final schema = _schema(
      package,
      toml: '''
[one]
id = "one"
values = [1, 2]
[two]
id = "two"
values = [2.5]
''',
    );
    expect(_field(schema, 'values').type.dartType, 'List<double>');
  });

  test('applies scalar and list enums, including environment placeholders', () {
    final schema = _schema(
      package,
      toml: '''
[one]
id = "one"
status = "live"
transports = []
[two]
id = "two"
status = "\$STATUS=disabled"
transports = ["https", "\$TRANSPORT=https"]
''',
      enums: '''
[targets.items.enums.status]
name = "Status"
values = ["live", "disabled"]
[targets.items.enums.transports]
name = "Transport"
values = ["https", "grpc"]
''',
    );
    expect(_field(schema, 'status').type.dartType, 'Status');
    expect(_field(schema, 'transports').type.dartType, 'List<Transport>');
    expect(schema.enumDeclarations.map((value) => value.name), <String>[
      'Status',
      'Transport',
    ]);
  });

  test('rejects conflicting reuse of an enum name', () {
    expect(
      () => _schema(
        package,
        toml: '''
[one]
id = "one"
status = "live"
mode = "fast"
''',
        enums: '''
[targets.items.enums.status]
name = "State"
values = ["live"]
[targets.items.enums.mode]
name = "State"
values = ["fast"]
''',
      ),
      throwsA(
        isA<TomgenException>().having(
          (error) => error.message,
          'message',
          contains('conflicting member lists'),
        ),
      ),
    );
  });

  test('reports conflicting and unsupported shapes with field context', () {
    for (final toml in <String>[
      '[one]\nid = "one"\nvalue = "x"\n[two]\nid = "two"\nvalue = 1',
      '[one]\nid = "one"\nvalue = [1]\n[two]\nid = "two"\nvalue = 1',
      '[one]\nid = "one"\nvalue = [[1]]',
      '[one]\nid = "one"\nvalue = []\n[two]\nid = "two"\nvalue = []',
      '[one]\nid = "one"\nvalue = 1979-05-27T07:32:00Z',
    ]) {
      expect(
        () => _schema(package, toml: toml),
        throwsA(
          isA<TomgenException>().having(
            (error) => error.message,
            'message',
            contains('value'),
          ),
        ),
        reason: toml,
      );
    }
  });

  test(
    'rejects empty registries, unknown keys, enums, and obfuscation targets',
    () {
      expect(
        () => _schema(package, toml: '[__tomg]\nobfuscate = []'),
        throwsA(isA<TomgenException>()),
      );
      expect(
        () => _schema(package, toml: '[one]\nother = "x"'),
        throwsA(isA<TomgenException>()),
      );
      expect(
        () => _schema(
          package,
          toml: '[one]\nid = "one"\nstatus = "unknown"',
          enums: '''
[targets.items.enums.status]
name = "Status"
values = ["live"]
''',
        ),
        throwsA(isA<TomgenException>()),
      );
      expect(
        () => _schema(
          package,
          toml: '''
[__tomg]
obfuscate = ["values"]
[one]
id = "one"
values = [1]
''',
        ),
        throwsA(isA<TomgenException>()),
      );
    },
  );

  test('emits the endpoint golden with the full obfuscation contract', () {
    final schema = _schema(
      package,
      model: 'ApiEndpoint',
      toml: '''
[__tomg]
obfuscate = ["url"]
[one]
id = "one"
name = "One"
url = "https://one.example"
[two]
id = "two"
name = "Two"
url = "https://two.example"
enabled = false
''',
      defaults: 'enabled = true',
    );
    final actual = TomgenEmitter().emit(schema, packageName: 'schema_example');
    final golden = _golden('api_endpoint.golden').readAsStringSync();
    expect(actual, golden);
    expect(actual, isNot(contains('https://one.example')));
    expect(actual, contains('implements Obfuscated<ApiEndpointDeobf>'));
  });

  test('emits the service plan enum and list golden', () {
    final schema = _schema(
      package,
      model: 'ServicePlan',
      toml: '''
[starter]
tier = "starter"
regions = ["us-east"]
transports = ["https"]
[enterprise]
tier = "enterprise"
regions = ["us-east", "eu-west"]
transports = ["https", "grpc"]
description = "Multi-region"
''',
      key: 'tier',
      enums: '''
[targets.items.enums.tier]
name = "PlanTier"
values = ["starter", "enterprise"]
[targets.items.enums.transports]
name = "Transport"
values = ["https", "grpc"]
''',
    );
    final actual = TomgenEmitter().emit(schema, packageName: 'schema_example');
    final golden = _golden('service_plan.golden').readAsStringSync();
    expect(actual, golden);
  });

  test('infers nested objects and model lists across every occurrence', () {
    final schema = _schema(
      package,
      model: 'Service',
      toml: '''
[one]
id = "one"
database = { host = "db-one", tls = { enabled = true } }
replicas = [{ host = "replica-one", transport = "https" }]
[two]
id = "two"
database = { host = "db-two" }
replicas = [{ host = "replica-two", transport = "grpc", priority = 1 }, { host = "replica-three", transport = "https" }]
''',
      defaults: '"database.port" = 5432',
      enums: '''
[targets.items.enums."replicas.transport"]
name = "Transport"
values = ["https", "grpc"]
''',
    );

    expect(schema.models.map((model) => model.name), <String>[
      'ServiceDatabaseTls',
      'ServiceDatabase',
      'ServiceReplicasItem',
      'Service',
    ]);
    expect(_field(schema, 'database').type.dartType, 'ServiceDatabase');
    expect(
      _field(schema, 'replicas').type.dartType,
      'List<ServiceReplicasItem>',
    );
    final database = schema.models.singleWhere(
      (model) => model.name == 'ServiceDatabase',
    );
    expect(_modelField(database, 'tls').dartType, 'ServiceDatabaseTls?');
    expect(_modelField(database, 'port').dartType, 'int');
    expect(_modelField(database, 'port').defaultValue, 5432);
    final replica = schema.models.singleWhere(
      (model) => model.name == 'ServiceReplicasItem',
    );
    expect(_modelField(replica, 'transport').dartType, 'Transport');
    expect(_modelField(replica, 'priority').dartType, 'int?');

    final output = TomgenEmitter().emit(schema, packageName: 'schema_example');
    expect(output, contains('class ServiceDatabaseTls'));
    expect(output, contains('class ServiceDatabase'));
    expect(output, contains('class ServiceReplicasItem'));
    expect(output, contains('final List<ServiceReplicasItem> replicas;'));
    for (final model in schema.models) {
      expect(output, contains('other is ${model.name}'));
      expect(output, contains("'${model.name}("));
    }
    expect(output, contains('tomgEquals(replicas, other.replicas)'));
    expect(output, contains('tomgHash(replicas)'));
    expect(output, startsWith('$generatedNotice// ignore_for_file: type=lint'));
  });

  test('rejects conflicting structured shapes with the full field path', () {
    expect(
      () => _schema(
        package,
        toml: '''
[one]
id = "one"
database = { port = 5432 }
[two]
id = "two"
database = { port = "5432" }
''',
      ),
      throwsA(
        isA<TomgenException>().having(
          (error) => error.message,
          'message',
          allOf(contains('database.port'), contains('two')),
        ),
      ),
    );
  });

  test('rejects object keys, object obfuscation, and all-empty lists', () {
    for (final fixture in <({String toml, String expected})>[
      (toml: '[one]\nid = { value = "one" }', expected: 'cannot be an object'),
      (
        toml:
            '[__tomg]\nobfuscate = ["database"]\n[one]\nid = "one"\ndatabase = { port = 5432 }',
        expected: 'unsupported type ItemDatabase',
      ),
      (toml: '[one]\nid = "one"\nreplicas = []', expected: 'only empty lists'),
    ]) {
      expect(
        () => _schema(package, toml: fixture.toml),
        throwsA(
          isA<TomgenException>().having(
            (error) => error.message,
            'message',
            contains(fixture.expected),
          ),
        ),
      );
    }
  });

  test('keeps inferred graph and output stable across row order', () {
    final first = _schema(
      package,
      model: 'Service',
      toml: '''
[one]
id = "one"
database = { host = "one", port = 1 }
[two]
id = "two"
database = { host = "two", port = 2.5 }
''',
    );
    final firstOutput = TomgenEmitter().emit(
      first,
      packageName: 'schema_example',
    );
    final second = _schema(
      package,
      model: 'Service',
      toml: '''
[two]
id = "two"
database = { port = 2.5, host = "two" }
[one]
id = "one"
database = { port = 1, host = "one" }
''',
    );
    final secondOutput = TomgenEmitter().emit(
      second,
      packageName: 'schema_example',
    );

    expect(secondOutput, firstOutput);
  });

  test('reports both paths when inferred model names collide', () {
    expect(
      () => _schema(
        package,
        toml: '''
[one]
id = "one"
foo_bar = { value = "one" }
fooBar = { value = "two" }
''',
      ),
      throwsA(
        isA<TomgenException>().having(
          (error) => error.message,
          'message',
          allOf(
            contains('foo_bar'),
            contains('fooBar'),
            contains('ItemFooBar'),
          ),
        ),
      ),
    );
  });

  test('rejects dotted hints that cannot reach an inferred leaf', () {
    for (final fixture in <({String defaults, String enums})>[
      (defaults: '"missing.value" = 1', enums: ''),
      (
        defaults: '',
        enums: '''
[targets.items.enums.database]
name = "DatabaseKind"
values = ["primary"]
''',
      ),
    ]) {
      expect(
        () => _schema(
          package,
          toml: '[one]\nid = "one"\ndatabase = { host = "db" }',
          defaults: fixture.defaults,
          enums: fixture.enums,
        ),
        throwsA(isA<TomgenException>()),
      );
    }
  });
}

TomgenSchema _schema(
  TestPackage package, {
  required String toml,
  String model = 'Item',
  String key = 'id',
  String defaults = '',
  String enums = '',
}) {
  package.write('config/items.toml', toml);
  package.write('g.toml', '''
version = 1
output = "lib/generated"
[targets.items]
source = "config/items.toml"
model = "$model"
key = "$key"
${defaults.isEmpty ? '' : '[targets.items.defaults]\n$defaults'}
$enums
''');
  final config = TomgenConfig.load(TomgenProject.discover(package.root));
  return TomgenSchema.infer(
    config.targets.single,
    TomgRegistryDocument.parse(toml, source: 'config/items.toml'),
  );
}

TomgenField _field(TomgenSchema schema, String name) =>
    schema.fields.singleWhere((field) => field.name == name);

TomgenField _modelField(TomgenModel model, String name) =>
    model.fields.singleWhere((field) => field.name == name);

File _golden(String name) {
  final packageLocal = File(p.join('test', 'goldens', name));
  if (packageLocal.existsSync()) return packageLocal;
  return File(p.join('tomgen', 'test', 'goldens', name));
}
