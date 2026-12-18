import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/prediction_models.dart';
import '../controllers/prediction_wallet_controller.dart';

/// WhatsApp-poll-inspired Prediction & Reward card integrated into Moments.
class MomentPredictionCard extends ConsumerWidget {
  final MomentPrediction prediction;
  static const String _kWalletPinKey = 'yatra_wallet_pin_v1';

  const MomentPredictionCard({super.key, required this.prediction});

  Future<void> _confirmAndPayOption(
    BuildContext context,
    WidgetRef ref,
    PredictionOption opt,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final existingPin = prefs.getString(_kWalletPinKey);
    if (!context.mounted) return;

    final pinCtrl = TextEditingController();
    var showPinStep = false;
    String? pinError;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              showPinStep
                  ? (existingPin == null
                      ? 'Set 4-Digit Wallet PIN'
                      : 'Enter Wallet PIN')
                  : 'Confirm Prediction Entry',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: AppColors.darkSlate,
              ),
            ),
            content: showPinStep
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        existingPin == null
                            ? 'Create a 4-digit PIN to authorize paying ${prediction.entryAmount} pts.'
                            : 'Enter your 4-digit Wallet PIN to pay ${prediction.entryAmount} pts for "${opt.text}".',
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.subtleGrey,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: pinCtrl,
                        autofocus: true,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: '4-Digit PIN',
                          counterText: '',
                          errorText: pinError,
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                        ),
                      ),
                    ],
                  )
                : Text(
                    'For selecting "${opt.text}", you are going to pay ${prediction.entryAmount} points.\n\nOnce you pay, your selected option will be locked until the poll ends and cannot be changed by anyone.',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.darkSlate,
                      height: 1.4,
                    ),
                  ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              if (!showPinStep)
                ElevatedButton(
                  onPressed: () {
                    setDialogState(() => showPinStep = true);
                  },
                  child: Text('Yes, Pay ${prediction.entryAmount} pts'),
                )
              else
                ElevatedButton(
                  onPressed: () async {
                    final entered = pinCtrl.text.trim();
                    if (entered.length != 4) {
                      setDialogState(
                        () => pinError = 'Enter a valid 4-digit PIN.',
                      );
                      return;
                    }
                    if (existingPin == null) {
                      await prefs.setString(_kWalletPinKey, entered);
                    } else if (entered != existingPin) {
                      setDialogState(
                        () => pinError = 'Incorrect Wallet PIN.',
                      );
                      return;
                    }

                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();

                    final err = ref
                        .read(predictionWalletProvider.notifier)
                        .participate(prediction.id, opt.id);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          err ??
                              'Locked! Paid ${prediction.entryAmount} pts on Option ${opt.label}.',
                        ),
                        backgroundColor: err != null
                            ? AppColors.errorRed
                            : AppColors.satvikGreen,
                      ),
                    );
                  },
                  child: const Text('Verify PIN & Pay'),
                ),
            ],
          );
        },
      ),
    );
    pinCtrl.dispose();
  }

  String _formatRemaining(DateTime closesAt) {
    final diff = closesAt.difference(DateTime.now());
    if (diff.isNegative) return 'Locked';
    if (diff.inHours >= 1) return '${diff.inHours}h ${diff.inMinutes % 60}m left';
    return '${diff.inMinutes}m left';
  }

  Color _statusColor(PredictionStatus status) {
    switch (status) {
      case PredictionStatus.active:
        return AppColors.satvikGreen;
      case PredictionStatus.locked:
      case PredictionStatus.resultPending:
        return AppColors.saffronPrimary;
      case PredictionStatus.resultDeclared:
      case PredictionStatus.completed:
        return AppColors.peacockTeal;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = prediction.effectiveStatus;
    final totalVotes = prediction.totalParticipants;
    final canVote = !prediction.isLocked && !prediction.hasParticipated;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.stoneBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkSlate.withAlpha(16),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.saffronPrimary,
                  child: Text(
                    prediction.creatorName.isNotEmpty
                        ? prediction.creatorName[0].toUpperCase()
                        : 'Y',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prediction.creatorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: AppColors.darkSlate,
                        ),
                      ),
                      Text(
                        (status == PredictionStatus.completed ||
                                status == PredictionStatus.resultDeclared)
                            ? '${prediction.entryAmount} pts entry • $totalVotes joined'
                            : '${prediction.entryAmount} pts entry • Blind Poll',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.subtleGrey,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withAlpha(24),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status.label,
                    style: TextStyle(
                      color: _statusColor(status),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (prediction.mediaUrl != null)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                prediction.mediaUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Container(color: AppColors.templeStoneSurface),
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prediction.question,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkSlate,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),

                // Poll Options
                ...prediction.options.map((opt) {
                  final isSelected = prediction.userSelectedOptionId == opt.id;
                  final isWinner = prediction.winningOptionId == opt.id;
                  final pct = totalVotes > 0 ? (opt.votesCount / totalVotes) : 0.0;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: canVote
                          ? () => _confirmAndPayOption(context, ref, opt)
                          : (prediction.hasParticipated
                              ? () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Your selected option is locked until the poll ends.',
                                      ),
                                      backgroundColor: AppColors.saffronPrimary,
                                    ),
                                  );
                                }
                              : null),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isWinner
                              ? AppColors.satvikGreen.withAlpha(24)
                              : (isSelected
                                  ? AppColors.saffronPrimary.withAlpha(22)
                                  : AppColors.templeStoneSurface),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isWinner
                                ? AppColors.satvikGreen
                                : (isSelected
                                    ? AppColors.saffronPrimary
                                    : AppColors.stoneBorder),
                            width: (isWinner || isSelected) ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: isWinner
                                  ? AppColors.satvikGreen
                                  : (isSelected
                                      ? AppColors.saffronPrimary
                                      : AppColors.stoneBorder),
                              child: Text(
                                opt.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: (isWinner || isSelected)
                                      ? Colors.white
                                      : AppColors.darkSlate,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                opt.text,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkSlate,
                                ),
                              ),
                            ),
                            if (status == PredictionStatus.completed ||
                                status == PredictionStatus.resultDeclared)
                              Text(
                                '${(pct * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.subtleGrey,
                                ),
                              )
                            else if (isSelected)
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_rounded,
                                    size: 13,
                                    color: AppColors.saffronPrimary,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Locked',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.saffronPrimary,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.emoji_events_outlined,
                        size: 15, color: AppColors.saffronPrimary),
                    const SizedBox(width: 4),
                    const Text(
                      'Rewards: 1st 2x • 2nd 1.5x • 3rd 1x',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.subtleGrey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.timer_outlined,
                        size: 14, color: AppColors.subtleGrey),
                    const SizedBox(width: 4),
                    Text(
                      _formatRemaining(prediction.closesAt),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.subtleGrey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                if (prediction.userRewardPoints > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.satvikGreen.withAlpha(24),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '🎉 You won #${prediction.userRank} (+${prediction.userRewardPoints} pts credited to Wallet)',
                      style: const TextStyle(
                        color: AppColors.satvikGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
