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

    // Convert 100 pts -> ₹100 (1 pt = ₹1)
    final convErr = notifier.convertPointsToInr(100);
    expect(convErr, isNull);
    expect(container.read(predictionWalletProvider).withdrawableInr, 100.0);
  });

  test('topUpWithUpi validates UPI ID and credits points at 1 pt = ₹1', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(predictionWalletProvider.notifier);
    final startPts = container.read(predictionWalletProvider).pointsBalance;

    final badVpa = await notifier.topUpWithUpi(
      amountInr: 100,
      upiVpa: 'invalid-upi',
      upiTxnRef: 'UTR123456',
    );
    expect(badVpa, isNotNull);

    final ok = await notifier.topUpWithUpi(
      amountInr: 100,
      upiVpa: 'yatri@okicici',
      upiTxnRef: 'UTR123456',
    );
    expect(ok, isNull);

    final updated = container.read(predictionWalletProvider);
    expect(updated.pointsBalance, startPts + 100);
    expect(updated.transactions.first.type, 'upi_topup');

    final spendErr = await notifier.spendPoints(
      points: 50,
      description: 'Booking payment',
    );
    expect(spendErr, isNull);
    expect(container.read(predictionWalletProvider).pointsBalance, startPts + 50);
  });
}
