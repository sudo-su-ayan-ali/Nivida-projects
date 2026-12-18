import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/features/admin/data/repositories/admin_repository.dart';
import 'package:trip_planner_app/features/admin/presentation/controllers/admin_controller.dart';

void main() {
  test('AdminRepository & AdminController load summary cleanly offline', () async {
    final container = ProviderContainer(
      overrides: [
        adminRepositoryProvider.overrideWithValue(AdminRepository()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(adminControllerProvider.notifier).loadAll();
    final state = container.read(adminControllerProvider);

    expect(state.isLoading, isFalse);
    expect(state.errorMessage, isNull);
    expect(state.summary.totalUsers, greaterThan(0));
    expect(state.healthChecks, isNotEmpty);
  });
}
