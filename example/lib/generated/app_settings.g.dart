// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_settings.dart';

// **************************************************************************
// TomgGenerator
// **************************************************************************

// ignore_for_file: type=lint

const Map<String, AppSettings> $AppSettings = <String, AppSettings>{
  "production": AppSettings(
    id: "production",
    database: AppSettingsDatabase(
      credentials: AppSettingsDatabaseCredentials(
        token: "FUTwinUB3TmbFmnIDw==",
      ),
      password: "FUTwinUB3TmfGHHeFpz8BQ==",
    ),
    enabled: const bool.fromEnvironment("TOMG_APP_ENABLED", defaultValue: true),
    host: const String.fromEnvironment(
      "TOMG_APP_HOST",
      defaultValue: "https://api.example.com",
    ),
    labels: const <String>[
      const String.fromEnvironment("TOMG_APP_REGION", defaultValue: "us-east"),
    ],
    port: const int.fromEnvironment("TOMG_APP_PORT", defaultValue: 8080),
    replicas: const <AppSettingsReplicasItem>[
      AppSettingsReplicasItem(
        label: "replica-one",
        token: "FUTwinUB3TmdHHLBCJDvTART-oJr",
      ),
    ],
  ),
  "development": AppSettings(
    id: "development",
    enabled: false,
    host: "localhost",
    labels: const <String>["local"],
    port: 8081,
  ),
};

/// Decoded view of [AppSettingsDatabaseCredentials] and its obfuscated descendants.
class AppSettingsDatabaseCredentialsDeobf {
  const AppSettingsDatabaseCredentialsDeobf(this._o);

  final AppSettingsDatabaseCredentials _o;

  String get token => _o.token.decode(salt: 42);
}

/// Decoded view of [AppSettingsDatabase] and its obfuscated descendants.
class AppSettingsDatabaseDeobf {
  const AppSettingsDatabaseDeobf(this._o);

  final AppSettingsDatabase _o;

  AppSettingsDatabaseCredentialsDeobf get credentials => _o.credentials.deobf;
  String get password => _o.password.decode(salt: 42);
}

/// Decoded view of [AppSettingsReplicasItem] and its obfuscated descendants.
class AppSettingsReplicasItemDeobf {
  const AppSettingsReplicasItemDeobf(this._o);

  final AppSettingsReplicasItem _o;

  String get label => _o.label;
  String get token => _o.token.decode(salt: 42);
}

/// Decoded view of [AppSettings] and its obfuscated descendants.
class AppSettingsDeobf {
  const AppSettingsDeobf(this._o);

  final AppSettings _o;

  String get id => _o.id;
  AppSettingsDatabaseDeobf? get database => _o.database?.deobf;
  bool get enabled => _o.enabled;
  String get host => _o.host;
  List<String> get labels => _o.labels;
  int get port => _o.port;
  List<AppSettingsReplicasItemDeobf>? get replicas =>
      _o.replicas?.map((e) => e.deobf).toList(growable: false);
}
