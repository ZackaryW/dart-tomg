import 'package:dart_tomg_example/generated/app_settings.dart';
import 'package:dart_tomg_example/generated/service_plans.dart';
import 'package:test/test.dart';

void main() {
  test('root and nested models compare structurally with distinct lists', () {
    final stored = servicePlanRegistry[PlanTier.starter]!;
    final copy = ServicePlan(
      tier: PlanTier.starter,
      limits: const ServicePlanLimits(projects: 3, storageGb: 10),
      locations: [
        const ServicePlanLocationsItem(code: 'us-east', primary: true),
        const ServicePlanLocationsItem(code: 'eu-west', primary: false),
      ],
      regions: ['us-east', 'eu-west'],
      transports: [Transport.https],
    );
    expect(identical(stored.locations, copy.locations), isFalse);
    expect(copy, stored);
    expect(copy.hashCode, stored.hashCode);
    expect(copy.toString(), stored.toString());
    expect(copy.toString(), contains('ServicePlan(tier: PlanTier.starter'));
    expect(copy.toString(), contains('ServicePlanLimits(projects: 3'));
    expect(
      copy.limits.toString(),
      'ServicePlanLimits(projects: 3, storageGb: 10.0)',
    );
    final changed = ServicePlan(
      tier: copy.tier,
      limits: copy.limits,
      locations: copy.locations,
      regions: ['different'],
      transports: copy.transports,
    );
    expect(changed, isNot(copy));
    expect({stored, copy}, hasLength(1));
  });

  test('nullable list fields retain structural equality and hashing', () {
    final stored = appSettingsRegistry['development']!;
    final copy = AppSettings(
      id: 'development',
      enabled: false,
      host: 'localhost',
      labels: ['local'],
      port: 8081,
    );
    expect(copy, stored);
    expect(copy.hashCode, stored.hashCode);
    expect(copy.toString(), stored.toString());
    expect(copy.database, isNull);
    expect(copy.replicas, isNull);
    expect(copy.deobf.database, isNull);
    expect(copy.deobf.replicas, isNull);
  });
}
