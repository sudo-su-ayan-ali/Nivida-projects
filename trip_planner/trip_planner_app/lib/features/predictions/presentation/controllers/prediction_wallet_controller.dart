import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/prediction_models.dart';

class PredictionWalletState {
  final int pointsBalance;
  final double withdrawableInr;
  final int totalEarnedPoints;
  final List<MomentPrediction> predictions;
  final List<WalletTransaction> transactions;
  final List<WithdrawalRequest> withdrawals;

  const PredictionWalletState({
    required this.pointsBalance,
    required this.withdrawableInr,
    required this.totalEarnedPoints,
    required this.predictions,
    required this.transactions,
    required this.withdrawals,
  });

  PredictionWalletState copyWith({
    int? pointsBalance,
    double? withdrawableInr,
    int? totalEarnedPoints,
    List<MomentPrediction>? predictions,
    List<WalletTransaction>? transactions,
    List<WithdrawalRequest>? withdrawals,
  }) {
    return PredictionWalletState(
      pointsBalance: pointsBalance ?? this.pointsBalance,
      withdrawableInr: withdrawableInr ?? this.withdrawableInr,
      totalEarnedPoints: totalEarnedPoints ?? this.totalEarnedPoints,
      predictions: predictions ?? this.predictions,
      transactions: transactions ?? this.transactions,
      withdrawals: withdrawals ?? this.withdrawals,
    );
  }
}

final predictionWalletProvider =
    NotifierProvider<PredictionWalletController, PredictionWalletState>(
  PredictionWalletController.new,
);

class PredictionWalletController extends Notifier<PredictionWalletState> {
  /// Configurable conversion rate: 10 Points = ₹1
  static const int pointsPerInr = 10;
  static const double minWithdrawalInr = 100.0;

  @override
  PredictionWalletState build() {
    final now = DateTime.now();
    return PredictionWalletState(
      pointsBalance: 500,
      withdrawableInr: 0.0,
      totalEarnedPoints: 0,
      predictions: [
        MomentPrediction(
          id: 'pred-1',
          creatorName: 'Ambaji Yatra Official',
          question: 'How many views will this Ambaji Mangla Aarti reel reach in 24h?',
          mediaUrl:
              'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=800&q=80',
          options: const [
            PredictionOption(id: 'opt-a', label: 'A', text: '1,000 – 5,000 views', votesCount: 14),
            PredictionOption(id: 'opt-b', label: 'B', text: '5,000 – 10,000 views', votesCount: 28),
            PredictionOption(id: 'opt-c', label: 'C', text: '10,000 – 20,000 views', votesCount: 19),
          ],
          entryAmount: 100,
          maxParticipants: 500,
          startsAt: now.subtract(const Duration(hours: 2)),
          closesAt: now.add(const Duration(hours: 18)),
          status: PredictionStatus.active,
        ),
        MomentPrediction(
          id: 'pred-2',
          creatorName: 'Kashi Yatra Host',
          question: 'Which ghat will host the largest Dev Deepawali crowd tonight?',
          options: const [
            PredictionOption(id: 'opt-2a', label: 'A', text: 'Dashashwamedh Ghat', votesCount: 42),
            PredictionOption(id: 'opt-2b', label: 'B', text: 'Assi Ghat', votesCount: 21),
            PredictionOption(id: 'opt-2c', label: 'C', text: 'Manikarnika Ghat', votesCount: 9),
          ],
          entryAmount: 50,
          startsAt: now.subtract(const Duration(hours: 6)),
          closesAt: now.add(const Duration(hours: 4)),
          status: PredictionStatus.active,
        ),
      ],
      transactions: [
        WalletTransaction(
          id: 'tx-welcome',
          type: 'bonus',
          description: 'Welcome Yatri Prediction Points',
          pointsDelta: 500,
          createdAt: now,
        ),
      ],
      withdrawals: const [],
    );
  }

  /// Participates in an active prediction, enforcing deadline, no-duplicate,
  /// and sufficient balance rules. Returns `null` on success or an error string.
  String? participate(String predictionId, String optionId) {
    final idx = state.predictions.indexWhere((p) => p.id == predictionId);
    if (idx == -1) return 'Prediction not found.';

    final pred = state.predictions[idx];
    if (pred.isLocked) {
      return 'Participation is locked for this prediction.';
    }
    if (pred.hasParticipated) {
      return 'You have already participated in this prediction.';
    }
    if (pred.maxParticipants != null &&
        pred.totalParticipants >= pred.maxParticipants!) {
      return 'Maximum participants reached.';
    }
    if (state.pointsBalance < pred.entryAmount) {
      return 'Insufficient points balance (${pred.entryAmount} pts required).';
    }

    final updatedOptions = pred.options.map((o) {
      if (o.id == optionId) {
        return o.copyWith(votesCount: o.votesCount + 1);
      }
      return o;
    }).toList();

    final updatedPred = pred.copyWith(
      options: updatedOptions,
      userSelectedOptionId: optionId,
    );

    final updatedPreds = List<MomentPrediction>.from(state.predictions);
    updatedPreds[idx] = updatedPred;

    final tx = WalletTransaction(
      id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
      type: 'entry_debit',
      description: 'Joined: ${pred.question}',
      pointsDelta: -pred.entryAmount,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      pointsBalance: state.pointsBalance - pred.entryAmount,
      predictions: updatedPreds,
      transactions: [tx, ...state.transactions],
    );
    return null;
  }

  void createPrediction({
    required String creatorName,
    required String question,
    required List<String> optionTexts,
    required int entryAmount,
    required Duration duration,
    String? mediaUrl,
    int? maxParticipants,
  }) {
    final now = DateTime.now();
    final labels = ['A', 'B', 'C', 'D', 'E'];
    final options = <PredictionOption>[];
    for (var i = 0; i < optionTexts.length; i++) {
      final text = optionTexts[i].trim();
      if (text.isEmpty) continue;
      options.add(
        PredictionOption(
          id: 'opt-${now.millisecondsSinceEpoch}-$i',
          label: i < labels.length ? labels[i] : '${i + 1}',
          text: text,
        ),
      );
    }

    final pred = MomentPrediction(
      id: 'pred-${now.millisecondsSinceEpoch}',
      creatorName: creatorName,
      question: question.trim(),
      mediaUrl: mediaUrl?.trim().isNotEmpty == true ? mediaUrl!.trim() : null,
      options: options,
      entryAmount: entryAmount,
      maxParticipants: maxParticipants,
      startsAt: now,
      closesAt: now.add(duration),
      status: PredictionStatus.active,
    );

    state = state.copyWith(predictions: [pred, ...state.predictions]);
  }

  /// Declares the winning option and credits top-3 winner multipliers
  /// (1st: 2x, 2nd: 1.5x, 3rd: 1x) to the wallet when the user won.
  void declareResult(
    String predictionId,
    String winningOptionId, {
    int rankIfWon = 1,
  }) {
    final idx = state.predictions.indexWhere((p) => p.id == predictionId);
    if (idx == -1) return;

    final pred = state.predictions[idx];
    if (pred.status == PredictionStatus.completed) return;

    int rewardPoints = 0;
    int? userRank;
    if (pred.userSelectedOptionId == winningOptionId && rankIfWon >= 1 && rankIfWon <= 3) {
      userRank = rankIfWon;
      final multiplier = rankIfWon == 1
          ? 2.0
          : (rankIfWon == 2 ? 1.5 : 1.0);
      rewardPoints = (pred.entryAmount * multiplier).round();
    }

    final updatedPred = pred.copyWith(
      status: PredictionStatus.completed,
      winningOptionId: winningOptionId,
      userRank: userRank,
      userRewardPoints: rewardPoints,
    );

    final updatedPreds = List<MomentPrediction>.from(state.predictions);
    updatedPreds[idx] = updatedPred;

    final updatedTxs = List<WalletTransaction>.from(state.transactions);
    if (rewardPoints > 0) {
      updatedTxs.insert(
        0,
        WalletTransaction(
          id: 'tx-win-${DateTime.now().millisecondsSinceEpoch}',
          type: 'reward_credit',
          description: 'Won #$userRank in: ${pred.question}',
          pointsDelta: rewardPoints,
          createdAt: DateTime.now(),
        ),
      );
    }

    state = state.copyWith(
      pointsBalance: state.pointsBalance + rewardPoints,
      totalEarnedPoints: state.totalEarnedPoints + rewardPoints,
      predictions: updatedPreds,
      transactions: updatedTxs,
    );
  }

  /// Converts [points] into withdrawable INR at [pointsPerInr].
  String? convertPointsToInr(int points) {
    if (points < pointsPerInr) {
      return 'Minimum $pointsPerInr points required to convert.';
    }
    if (points > state.pointsBalance) {
      return 'Insufficient points balance.';
    }
    final inr = points / pointsPerInr;
    final tx = WalletTransaction(
      id: 'tx-conv-${DateTime.now().millisecondsSinceEpoch}',
      type: 'conversion',
      description: 'Converted $points pts to ₹${inr.toStringAsFixed(0)}',
      pointsDelta: -points,
      inrDelta: inr,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      pointsBalance: state.pointsBalance - points,
      withdrawableInr: state.withdrawableInr + inr,
      transactions: [tx, ...state.transactions],
    );
    return null;
  }

  /// Requests a withdrawal from the withdrawable INR balance.
  String? requestWithdrawal(double amountInr, String method) {
    if (amountInr < minWithdrawalInr) {
      return 'Minimum withdrawal is ₹${minWithdrawalInr.toStringAsFixed(0)}.';
    }
    if (amountInr > state.withdrawableInr) {
      return 'Insufficient withdrawable balance.';
    }
    final req = WithdrawalRequest(
      id: 'wd-${DateTime.now().millisecondsSinceEpoch}',
      amountInr: amountInr,
      method: method,
      status: 'pending',
      createdAt: DateTime.now(),
    );
    final tx = WalletTransaction(
      id: 'tx-wd-${DateTime.now().millisecondsSinceEpoch}',
      type: 'withdrawal',
      description: 'Withdrawal via $method',
      inrDelta: -amountInr,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      withdrawableInr: state.withdrawableInr - amountInr,
      withdrawals: [req, ...state.withdrawals],
      transactions: [tx, ...state.transactions],
    );
    return null;
  }
}
