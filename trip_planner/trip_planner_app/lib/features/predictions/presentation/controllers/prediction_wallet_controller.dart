import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  /// Configurable conversion rate: 1 Point = ₹1 (100 Points = ₹100)
  static const int pointsPerInr = 1;
  static const double minWithdrawalInr = 100.0;
  static const double minUpiTopUpInr = 10.0;

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  PredictionWalletState build() {
    final now = DateTime.now();
    Future.microtask(_loadRemoteWallet);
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

    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase != null && uid != null) {
      supabase
          .from('yatra_wallet_transactions')
          .insert({
            'user_id': uid,
            'tx_type': 'conversion',
            'description': tx.description,
            'points_delta': -points,
            'inr_delta': inr,
          })
          .then((_) {})
          .catchError((Object _) {});
    }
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

    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase != null && uid != null) {
      supabase
          .from('yatra_withdrawal_requests')
          .insert({
            'user_id': uid,
            'amount_inr': amountInr,
            'payout_method': method,
            'status': 'pending',
          })
          .then((_) => supabase.from('yatra_wallet_transactions').insert({
                'user_id': uid,
                'tx_type': 'withdrawal',
                'description': tx.description,
                'points_delta': 0,
                'inr_delta': -amountInr,
              }))
          .catchError((Object _) {});
    }
    return null;
  }

  /// Deducts wallet points for bookings or in-app services (1 pt = ₹1).
  Future<String?> spendPoints({
    required int points,
    required String description,
  }) async {
    if (points <= 0) return 'Invalid points amount.';
    if (points > state.pointsBalance) {
      return 'Insufficient Yatra Wallet points (need $points pts).';
    }

    var newBalance = state.pointsBalance - points;
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase != null && uid != null) {
      try {
        final res = await supabase.rpc<Map<String, dynamic>>(
          'debit_wallet_points',
          params: {
            'p_points': points,
            'p_description': description,
          },
        );
        newBalance = (res['points_balance'] as int?) ?? newBalance;
      } catch (e) {
        return 'Wallet payment failed: $e';
      }
    }

    final tx = WalletTransaction(
      id: 'tx-pay-${DateTime.now().millisecondsSinceEpoch}',
      type: 'payment',
      description: description,
      pointsDelta: -points,
      inrDelta: -points.toDouble(),
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      pointsBalance: newBalance,
      transactions: [tx, ...state.transactions],
    );
    return null;
  }

  Future<void> _loadRemoteWallet() async {
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase == null || uid == null) return;
    try {
      final walletRow = await supabase
          .from('yatra_wallets')
          .select('points_balance, withdrawable_inr, total_earned_points')
          .eq('user_id', uid)
          .maybeSingle();

      final txRows = await supabase
          .from('yatra_wallet_transactions')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .limit(30);

      final txs = (txRows as List).map((raw) {
        final r = Map<String, dynamic>.from(raw as Map);
        return WalletTransaction(
          id: r['id'] as String? ?? '',
          type: r['type'] as String? ?? 'upi_topup',
          description: r['description'] as String? ?? '',
          pointsDelta: (r['points_delta'] as int?) ?? 0,
          inrDelta: (r['inr_delta'] as num?)?.toDouble() ?? 0.0,
          createdAt: DateTime.tryParse(r['created_at'] as String? ?? '') ??
              DateTime.now(),
        );
      }).toList();

      if (walletRow != null) {
        state = state.copyWith(
          pointsBalance: (walletRow['points_balance'] as int?) ?? state.pointsBalance,
          withdrawableInr:
              (walletRow['withdrawable_inr'] as num?)?.toDouble() ??
                  state.withdrawableInr,
          totalEarnedPoints:
              (walletRow['total_earned_points'] as int?) ?? state.totalEarnedPoints,
          transactions: txs.isNotEmpty ? txs : state.transactions,
        );
      } else if (txs.isNotEmpty) {
        state = state.copyWith(transactions: txs);
      }
    } catch (e) {
      debugPrint('PredictionWalletController._loadRemoteWallet error: $e');
    }
  }

  /// Creates a UPI top-up transaction and credits points (1 pt = ₹1).
  /// Returns `null` on success or an error message string.
  Future<String?> topUpWithUpi({
    required double amountInr,
    required String upiVpa,
    required String upiTxnRef,
  }) async {
    if (amountInr < minUpiTopUpInr) {
      return 'Minimum UPI top-up is ₹${minUpiTopUpInr.toStringAsFixed(0)}.';
    }
    final cleanVpa = upiVpa.trim();
    if (!cleanVpa.contains('@') || cleanVpa.length < 5) {
      return 'Enter a valid UPI ID (e.g. name@okicici or name@ybl).';
    }
    final cleanRef = upiTxnRef.trim();
    if (cleanRef.isEmpty) {
      return 'UPI transaction reference is required.';
    }

    var pointsCredited = (amountInr * pointsPerInr).round();
    var newBalance = state.pointsBalance + pointsCredited;

    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase != null && uid != null) {
      try {
        String? orderId;
        try {
          final orderRes = await supabase.functions.invoke(
            'create-razorpay-order',
            body: {
              'booking_id': 'wallet-${DateTime.now().millisecondsSinceEpoch}',
              'amount_inr': amountInr,
            },
          );
          if (orderRes.data is Map) {
            orderId = (orderRes.data as Map)['order_id'] as String?;
          }
        } catch (_) {}

        final rpcRes = await supabase.rpc<Map<String, dynamic>>(
          'credit_wallet_via_upi',
          params: {
            'p_amount_inr': amountInr,
            'p_upi_vpa': cleanVpa,
            'p_upi_txn_ref': cleanRef,
            if (orderId != null) 'p_order_id': orderId,
          },
        );
        pointsCredited = (rpcRes['points_credited'] as int?) ?? pointsCredited;
        newBalance = (rpcRes['points_balance'] as int?) ?? newBalance;
      } catch (e) {
        return 'UPI transaction failed: $e';
      }
    }

    final tx = WalletTransaction(
      id: 'tx-upi-${DateTime.now().millisecondsSinceEpoch}',
      type: 'upi_topup',
      description: 'UPI Top-Up ₹${amountInr.toStringAsFixed(0)} ($cleanVpa)',
      pointsDelta: pointsCredited,
      inrDelta: amountInr,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      pointsBalance: newBalance,
      transactions: [tx, ...state.transactions],
    );
    return null;
  }
}
