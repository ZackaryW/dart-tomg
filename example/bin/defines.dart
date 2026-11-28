import 'dart:convert';

import 'package:dart_tomg_example/generated/app_settings.dart';

void main() {
  final settings = appSettingsRegistry['production']!;
  print(
    jsonEncode({
      'host': settings.host,
      'port': settings.port,
      'enabled': settings.enabled,
      'labels': settings.labels,
    }),
  );
}
