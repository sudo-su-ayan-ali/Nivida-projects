import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/features/predictions/presentation/controllers/prediction_wallet_controller.dart';

void main() {
  test('participates, prevents duplicates, distributes 2x reward, and converts points', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(predictionWalletProvider.notifier);
    final initialState = container.read(predictionWalletProvider);
    expect(initialState.pointsBalance, 500);

    final pred = initialState.predictions.first;
    final opt = pred.options.first;

    // Participate
    final err = notifier.participate(pred.id, opt.id);
    expect(err, isNull);
    expect(
      container.read(predictionWalletProvider).pointsBalance,
      500 - pred.entryAmount,
    );

    // Prevent duplicate participation
    final dupErr = notifier.participate(pred.id, opt.id);
    expect(dupErr, isNotNull);

    // Declare result with 1st place (2x)
    notifier.declareResult(pred.id, opt.id, rankIfWon: 1);
    final afterWin = container.read(predictionWalletProvider);
    expect(afterWin.pointsBalance, 500 - pred.entryAmount + (pred.entryAmount * 2));
    expect(afterWin.totalEarnedPoints, pred.entryAmount * 2);

    // Convert 100 pts -> ₹10
    final convErr = notifier.convertPointsToInr(100);
    expect(convErr, isNull);
    expect(container.read(predictionWalletProvider).withdrawableInr, 10.0);
  });
}
